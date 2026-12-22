#include "CoreMinimal.h"
#include "Misc/AutomationTest.h"
#include "Submarine/SubLayout.h"
#include "Submarine/Submarine.h"
#include "Tests/TestWorld.h"

#if WITH_DEV_AUTOMATION_TESTS

namespace
{
	constexpr EAutomationTestFlags SubmarineFlags = EAutomationTestFlags::EditorContext | EAutomationTestFlags::EngineFilter;
	const ESubRoom AllRooms[] = { ESubRoom::Cockpit, ESubRoom::Corridor, ESubRoom::EngineRoom, ESubRoom::Airlock };

	/** Where the middle of a standing person would be. */
	FVector StandingIn(ESubRoom Room)
	{
		const FVector Centre = SubLayout::RoomBounds(Room).GetCenter();
		return FVector(Centre.X, Centre.Y, 90);
	}

	bool PersonIsBlocked(UWorld* World, const FVector& From, const FVector& To)
	{
		FHitResult Hit;
		return World->SweepSingleByChannel(Hit, From, To, FQuat::Identity, ECC_Pawn, FCollisionShape::MakeCapsule(34, 88));
	}
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FSubmarineRoomsAreFound, "WaterGame.Submarine.RoomsAreFound", SubmarineFlags)
bool FSubmarineRoomsAreFound::RunTest(const FString&)
{
	for (ESubRoom Room : AllRooms)
	{
		TestTrue(TEXT("room centre is in the room"), SubLayout::RoomAt(SubLayout::RoomBounds(Room).GetCenter()) == Room);
	}
	TestTrue(TEXT("above the hull is no room"), SubLayout::RoomAt(FVector(0, 0, 500)) == ESubRoom::None);
	TestTrue(TEXT("the seat is in the cockpit"), SubLayout::RoomAt(SubLayout::SeatPoint()) == ESubRoom::Cockpit);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FSubmarineDoorwaysAreOpen, "WaterGame.Submarine.DoorwaysAreOpen", SubmarineFlags)
bool FSubmarineDoorwaysAreOpen::RunTest(const FString&)
{
	FTestWorld Test;
	Test.World->SpawnActor<ASubmarine>();
	Test.TickOnce();
	for (ESubRoom Room : { ESubRoom::Cockpit, ESubRoom::EngineRoom, ESubRoom::Airlock })
	{
		TestFalse(FString::Printf(TEXT("doorway to room %d is blocked"), int32(Room)), PersonIsBlocked(Test.World, StandingIn(ESubRoom::Corridor), StandingIn(Room)));
	}
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FSubmarineNoWayOut, "WaterGame.Submarine.NoWayOut", SubmarineFlags)
bool FSubmarineNoWayOut::RunTest(const FString&)
{
	FTestWorld Test;
	Test.World->SpawnActor<ASubmarine>();
	Test.TickOnce();
	for (ESubRoom Room : AllRooms)
	{
		for (int32 Index = 0; Index < 16; ++Index)
		{
			const FVector Direction = FRotator(0, Index * 22.5, 0).Vector();
			TestTrue(FString::Printf(TEXT("room %d is closed at %.1f degrees"), int32(Room), Index * 22.5),
				PersonIsBlocked(Test.World, StandingIn(Room), StandingIn(Room) + Direction * 3000));
		}
	}
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FSubmarineActorFollowsMotion, "WaterGame.Submarine.ActorFollowsMotion", SubmarineFlags)
bool FSubmarineActorFollowsMotion::RunTest(const FString&)
{
	FTestWorld Test;
	ASubmarine* Submarine = Test.World->SpawnActor<ASubmarine>();
	Submarine->ResetMotion(FVector(100, 200, 300), 30);
	Submarine->Controls.Throttle = 1;
	Test.Tick(5);
	TestTrue(TEXT("it moved"), FVector::Dist(Submarine->GetActorLocation(), FVector(100, 200, 300)) > 500);
	TestTrue(TEXT("location"), Submarine->GetActorLocation().Equals(Submarine->GetMotion().Location, 0.1));
	TestTrue(TEXT("rotation"), Submarine->GetActorRotation().Equals(Submarine->GetMotion().Rotation, 0.1));
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FSubmarineStopsAtRock, "WaterGame.Submarine.StopsAtRock", SubmarineFlags)
bool FSubmarineStopsAtRock::RunTest(const FString&)
{
	FTestWorld Test;
	ASubmarine* Submarine = Test.World->SpawnActor<ASubmarine>();
	const double Bow = SubLayout::RoomBounds(ESubRoom::Cockpit).Max.X;
	const double RockFace = Bow + 1500;
	Test.AddRock(FBox(FVector(RockFace, -2000, -2000), FVector(RockFace + 1000, 2000, 2000)));
	Submarine->Controls.Throttle = 1;
	double Furthest = 0;
	for (int32 Index = 0; Index < 20 * 60; ++Index)
	{
		Test.TickOnce();
		Furthest = FMath::Max(Furthest, Submarine->GetActorLocation().X + Bow);
	}
	TestTrue(FString::Printf(TEXT("bow reached %.1f, rock is at %.1f"), Furthest, RockFace), Furthest <= RockFace);
	TestTrue(TEXT("it got close"), Furthest > RockFace - 100);
	TestTrue(FString::Printf(TEXT("speed at the end %.1f"), Submarine->GetMotion().Velocity.Size()), Submarine->GetMotion().Velocity.Size() < 5);
	return true;
}

#endif
