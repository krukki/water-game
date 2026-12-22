#include "CoreMinimal.h"
#include "Misc/AutomationTest.h"
#include "Camera/CameraComponent.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "Player/PlayerCrewCharacter.h"
#include "Submarine/Submarine.h"
#include "Tests/TestWorld.h"

#if WITH_DEV_AUTOMATION_TESTS

namespace
{
	constexpr EAutomationTestFlags WalkingFlags = EAutomationTestFlags::EditorContext | EAutomationTestFlags::EngineFilter;
	constexpr float CourseSeconds = 60;

	struct FAboard
	{
		FTestWorld Test;
		ASubmarine* Submarine = nullptr;
		APlayerCrewCharacter* Player = nullptr;

		explicit FAboard(const FVector& LocalStart = FVector(50, 0, 92))
		{
			Submarine = Test.World->SpawnActor<ASubmarine>();
			Submarine->ResetMotion(FVector(0, 0, 5000), 0);
			Player = Test.World->SpawnActor<APlayerCrewCharacter>(Submarine->GetActorTransform().TransformPosition(LocalStart), FRotator::ZeroRotator);
			Test.Tick(0.5f);
		}

		FVector Local() const { return Submarine->GetActorTransform().InverseTransformPosition(Player->GetActorLocation()); }
		ESubRoom Room() const { return Submarine->RoomAtWorld(Player->GetActorLocation()); }

		/** 20 s turning left and rising, 20 s turning right and sinking, then straight. */
		void SteerCourse(float Time)
		{
			Submarine->Controls.Throttle = 1;
			Submarine->Controls.Turn = Time < 20 ? -1.f : Time < 40 ? 1.f : 0.f;
			Submarine->Controls.BallastTarget = Time < 20 ? 1.f : Time < 40 ? -1.f : 0.f;
		}

		void WalkTowards(const FVector& LocalTarget)
		{
			FVector Direction = LocalTarget - Local();
			Direction.Z = 0;
			const FVector World = Submarine->GetActorQuat().RotateVector(Direction.GetSafeNormal());
			const FVector Mine = Player->GetActorQuat().UnrotateVector(World);
			Player->MoveInput(FVector2D(Mine.Y, Mine.X));
		}
	};
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FWalkingStandingStaysPut, "WaterGame.Walking.StandingStaysPut", WalkingFlags)
bool FWalkingStandingStaysPut::RunTest(const FString&)
{
	FAboard Aboard;
	const FVector Start = Aboard.Local();
	double Worst = 0;
	for (float Time = 0; Time < CourseSeconds; Time += 1.f / 60.f)
	{
		Aboard.SteerCourse(Time);
		Aboard.Test.TickOnce();
		Worst = FMath::Max(Worst, FVector::Dist(Aboard.Local(), Start));
	}
	AddInfo(FString::Printf(TEXT("worst drift %.3f cm, end drift %.3f cm"), Worst, FVector::Dist(Aboard.Local(), Start)));
	TestTrue(FString::Printf(TEXT("drifted %.2f cm, at most 2"), Worst), Worst <= 2);
	TestTrue(TEXT("the submarine really moved"), Aboard.Submarine->GetActorLocation().Size() > 6000);
	TestTrue(TEXT("knows which submarine it is on"), Aboard.Player->FindSubmarineUnderfoot() == Aboard.Submarine);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FWalkingWalkTheRooms, "WaterGame.Walking.WalkTheRooms", WalkingFlags)
bool FWalkingWalkTheRooms::RunTest(const FString&)
{
	FAboard Aboard(FVector(650, 0, 92));
	const FVector Route[] = { FVector(50, 0, 0), FVector(50, 250, 0), FVector(50, 0, 0), FVector(-600, 0, 0), FVector(50, 0, 0), FVector(650, 0, 0) };
	TSet<ESubRoom> Visited;
	int32 Next = 0;
	int32 Arrivals = 0;
	bool bAlwaysInside = true;
	for (float Time = 0; Time < CourseSeconds; Time += 1.f / 60.f)
	{
		Aboard.SteerCourse(Time);
		Aboard.WalkTowards(Route[Next]);
		Aboard.Test.TickOnce();
		if (FVector::Dist2D(Aboard.Local(), Route[Next]) < 15)
		{
			Next = (Next + 1) % UE_ARRAY_COUNT(Route);
			++Arrivals;
		}
		Visited.Add(Aboard.Room());
		bAlwaysInside &= Aboard.Room() != ESubRoom::None;
	}
	TestTrue(TEXT("never outside"), bAlwaysInside);
	TestTrue(FString::Printf(TEXT("all rooms visited, %d stops made"), Arrivals), Visited.Num() == 4 && Arrivals >= 6);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FWalkingJumpLandsInPlace, "WaterGame.Walking.JumpLandsInPlace", WalkingFlags)
bool FWalkingJumpLandsInPlace::RunTest(const FString&)
{
	FAboard Aboard(FVector(-600, 100, 92));
	Aboard.Submarine->Controls.Throttle = 1;
	Aboard.Submarine->Controls.Turn = 1;
	Aboard.Test.Tick(40);
	const FVector TakeOff = Aboard.Local();
	Aboard.Player->Jump();
	Aboard.Test.Tick(0.2f);
	TestTrue(TEXT("left the floor"), Aboard.Player->GetCharacterMovement()->IsFalling());
	TestTrue(TEXT("still knows its submarine"), Aboard.Player->FindSubmarineUnderfoot() == Aboard.Submarine);
	Aboard.Player->StopJumping();
	Aboard.Test.Tick(1.5f);
	TestTrue(TEXT("landed"), Aboard.Player->GetCharacterMovement()->IsMovingOnGround());
	const double Miss = FVector::Dist(Aboard.Local(), TakeOff);
	TestTrue(FString::Printf(TEXT("landed %.2f cm away, at most 15"), Miss), Miss <= 15);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FWalkingCrashKeepsPlayerInside, "WaterGame.Walking.CrashKeepsPlayerInside", WalkingFlags)
bool FWalkingCrashKeepsPlayerInside::RunTest(const FString&)
{
	FAboard Aboard(FVector(650, 0, 92));
	Aboard.Submarine->Controls.Throttle = 1;
	Aboard.Test.Tick(40);
	const double Speed = Aboard.Submarine->GetMotion().Velocity.Size();
	const FVector Bow = Aboard.Submarine->GetActorLocation() + FVector(1500, 0, 0);
	Aboard.Test.AddRock(FBox(Bow + FVector(0, -2000, -2000), Bow + FVector(1000, 2000, 2000)));
	bool bAlwaysInside = true;
	for (int32 Index = 0; Index < 180; ++Index)
	{
		Aboard.WalkTowards(FVector(2000, 0, 0));
		Aboard.Test.TickOnce();
		bAlwaysInside &= Aboard.Room() == ESubRoom::Cockpit;
	}
	TestTrue(TEXT("was at speed before the crash"), Speed > 750);
	TestTrue(TEXT("the crash stopped it"), Aboard.Submarine->GetMotion().Velocity.Size() < 5);
	TestTrue(TEXT("stayed in the cockpit"), bAlwaysInside);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FWalkingLookTurnsWithSubmarine, "WaterGame.Walking.LookTurnsWithSubmarine", WalkingFlags)
bool FWalkingLookTurnsWithSubmarine::RunTest(const FString&)
{
	FAboard Aboard;
	const UCameraComponent* Camera = Aboard.Player->FindComponentByClass<UCameraComponent>();
	Aboard.Player->LookInput(FVector2D(30, 0));
	Aboard.Test.TickOnce();
	const double Before = Camera->GetComponentRotation().Yaw;
	TestNearlyEqual(TEXT("mouse turns the view"), Before, 30.0, 0.5);
	Aboard.Submarine->Controls.Turn = 1;
	double Turned = 0;
	double LastYaw = Aboard.Submarine->GetActorRotation().Yaw;
	for (int32 Index = 0; Index < 60 * 60 && Turned < 90; ++Index)
	{
		Aboard.Test.TickOnce();
		const double Yaw = Aboard.Submarine->GetActorRotation().Yaw;
		Turned += FRotator::NormalizeAxis(Yaw - LastYaw);
		LastYaw = Yaw;
	}
	const double ViewTurned = FRotator::NormalizeAxis(Camera->GetComponentRotation().Yaw - Before);
	TestTrue(FString::Printf(TEXT("submarine turned %.2f, view turned %.2f"), Turned, ViewTurned), FMath::Abs(ViewTurned - Turned) <= 1);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FWalkingFreezeKeepsPlayerInside, "WaterGame.Walking.FreezeKeepsPlayerInside", WalkingFlags)
bool FWalkingFreezeKeepsPlayerInside::RunTest(const FString&)
{
	FAboard Aboard(FVector(-840, 0, 92));
	Aboard.Submarine->Controls.Throttle = 1;
	Aboard.Submarine->Controls.Turn = 1;
	Aboard.Test.Tick(40);
	const FVector Before = Aboard.Local();
	Aboard.Test.TickOnce(1.f);
	TestTrue(TEXT("same room"), Aboard.Room() == ESubRoom::EngineRoom);
	Aboard.Test.Tick(0.5f);
	TestTrue(TEXT("same spot"), FVector::Dist(Aboard.Local(), Before) <= 2);
	return true;
}

#endif
