#include "CoreMinimal.h"
#include "Misc/AutomationTest.h"
#include "Player/PlayerCrewCharacter.h"
#include "Submarine/Submarine.h"
#include "Tests/TestWorld.h"

#if WITH_DEV_AUTOMATION_TESTS

namespace
{
	constexpr EAutomationTestFlags PilotingFlags = EAutomationTestFlags::EditorContext | EAutomationTestFlags::EngineFilter;

	struct FBridge
	{
		FTestWorld Test;
		ASubmarine* Submarine = nullptr;
		APlayerCrewCharacter* Player = nullptr;

		explicit FBridge(double StartX = 700)
		{
			Submarine = Test.World->SpawnActor<ASubmarine>();
			Submarine->ResetMotion(FVector(0, 0, 5000), 0);
			Player = Test.World->SpawnActor<APlayerCrewCharacter>(FVector(StartX, 0, 5092), FRotator::ZeroRotator);
			Test.Tick(0.5f);
		}

		FVector Local() const { return Submarine->GetActorTransform().InverseTransformPosition(Player->GetActorLocation()); }

		void Pilot(float ThrottleChange, float Turn, float BallastChange, float Seconds)
		{
			for (float Time = 0; Time < Seconds - 0.001f; Time += 1.f / 60.f)
			{
				Player->PilotInput(ThrottleChange, Turn, BallastChange);
				Test.TickOnce();
			}
			Player->PilotInput(0, Turn, 0);
		}
	};
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FPilotingSitNeedsReach, "WaterGame.Piloting.SitNeedsReach", PilotingFlags)
bool FPilotingSitNeedsReach::RunTest(const FString&)
{
	FBridge Far(-600);
	TestFalse(TEXT("cannot sit from the engine room"), Far.Player->TryUse());
	TestFalse(TEXT("still standing"), Far.Player->IsSeated());
	FBridge Near(640);
	TestTrue(TEXT("can sit from 140 cm"), Near.Player->TryUse());
	TestTrue(TEXT("seated"), Near.Player->IsSeated());
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FPilotingSeatedPlayerDoesNotWalk, "WaterGame.Piloting.SeatedPlayerDoesNotWalk", PilotingFlags)
bool FPilotingSeatedPlayerDoesNotWalk::RunTest(const FString&)
{
	FBridge Bridge;
	Bridge.Player->TryUse();
	Bridge.Submarine->Controls.Throttle = 1;
	for (int32 Index = 0; Index < 60; ++Index)
	{
		Bridge.Player->MoveInput(FVector2D(0, 1));
		Bridge.Test.TickOnce();
	}
	TestTrue(TEXT("still at the seat"), FVector::Dist2D(Bridge.Local(), SubLayout::SeatPoint()) <= 1);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FPilotingLeverStaysWhenLeaving, "WaterGame.Piloting.LeverStaysWhenLeaving", PilotingFlags)
bool FPilotingLeverStaysWhenLeaving::RunTest(const FString&)
{
	FBridge Bridge;
	Bridge.Player->TryUse();
	Bridge.Pilot(1, 0, 0, 1);
	TestNearlyEqual(TEXT("one second moves the lever half-way"), Bridge.Submarine->Controls.Throttle, 0.5f, 0.02f);
	TestTrue(TEXT("stands up"), Bridge.Player->TryUse());
	TestFalse(TEXT("no longer seated"), Bridge.Player->IsSeated());
	Bridge.Test.Tick(5);
	TestNearlyEqual(TEXT("lever unchanged"), Bridge.Submarine->Controls.Throttle, 0.5f, 0.02f);
	TestTrue(TEXT("still moving"), Bridge.Submarine->GetMotion().Velocity.X > 100);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FPilotingTurnStopsWhenLeaving, "WaterGame.Piloting.TurnStopsWhenLeaving", PilotingFlags)
bool FPilotingTurnStopsWhenLeaving::RunTest(const FString&)
{
	FBridge Bridge;
	Bridge.Player->TryUse();
	Bridge.Pilot(0, 1, 0, 0.5f);
	TestEqual(TEXT("turning"), Bridge.Submarine->Controls.Turn, 1.f);
	Bridge.Player->TryUse();
	Bridge.Test.Tick(0.1f);
	TestEqual(TEXT("not turning"), Bridge.Submarine->Controls.Turn, 0.f);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FPilotingHeldKeyDoesNotStick, "WaterGame.Piloting.HeldKeyDoesNotStick", PilotingFlags)
bool FPilotingHeldKeyDoesNotStick::RunTest(const FString&)
{
	FBridge Bridge;
	for (int32 Index = 0; Index < 5; ++Index)
	{
		Bridge.Player->MoveInput(FVector2D(0, 1));
		Bridge.Test.TickOnce();
	}
	Bridge.Player->MoveInput(FVector2D(0, 1));
	Bridge.Player->TryUse();
	Bridge.Test.Tick(0.5f);
	Bridge.Player->TryUse();
	const FVector Stood = Bridge.Local();
	Bridge.Test.Tick(1);
	TestTrue(TEXT("does not walk off"), FVector::Dist2D(Bridge.Local(), Stood) <= 1);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FPilotingLosingFocusClearsInput, "WaterGame.Piloting.LosingFocusClearsInput", PilotingFlags)
bool FPilotingLosingFocusClearsInput::RunTest(const FString&)
{
	FBridge Bridge;
	Bridge.Player->TryUse();
	Bridge.Pilot(1, 1, 1, 1);
	Bridge.Player->PilotInput(1, 1, 1);
	Bridge.Player->ReleaseAllInput();
	TestEqual(TEXT("turn is released"), Bridge.Submarine->Controls.Turn, 0.f);
	const float Throttle = Bridge.Submarine->Controls.Throttle;
	Bridge.Test.Tick(1);
	TestNearlyEqual(TEXT("throttle was half"), Throttle, 0.5f, 0.02f);
	TestEqual(TEXT("throttle unchanged"), Bridge.Submarine->Controls.Throttle, Throttle);
	TestNearlyEqual(TEXT("ballast lever stays"), Bridge.Submarine->Controls.BallastTarget, 0.5f, 0.02f);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FPilotingStandUpInsideRoom, "WaterGame.Piloting.StandUpInsideRoom", PilotingFlags)
bool FPilotingStandUpInsideRoom::RunTest(const FString&)
{
	FBridge Bridge;
	Bridge.Submarine->Controls.Throttle = 1;
	Bridge.Submarine->Controls.Turn = 1;
	Bridge.Player->TryUse();
	Bridge.Test.Tick(10);
	Bridge.Player->TryUse();
	Bridge.Test.Tick(1);
	TestTrue(TEXT("in the cockpit"), Bridge.Submarine->RoomAtWorld(Bridge.Player->GetActorLocation()) == ESubRoom::Cockpit);
	const FVector Before = Bridge.Local();
	for (int32 Index = 0; Index < 30; ++Index)
	{
		Bridge.Player->MoveInput(FVector2D(1, 0));
		Bridge.Test.TickOnce();
	}
	TestTrue(TEXT("can walk again"), FVector::Dist2D(Bridge.Local(), Before) > 50);
	return true;
}

#endif
