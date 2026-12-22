#include "CoreMinimal.h"
#include "Misc/AutomationTest.h"
#include "Crew/CrewPath.h"
#include "Crew/CrewWalker.h"
#include "Player/PlayerCrewCharacter.h"
#include "Submarine/Submarine.h"
#include "Tests/TestWorld.h"

#if WITH_DEV_AUTOMATION_TESTS

namespace
{
	constexpr EAutomationTestFlags CrewFlags = EAutomationTestFlags::EditorContext | EAutomationTestFlags::EngineFilter;
	const ESubRoom CrewRooms[] = { ESubRoom::Cockpit, ESubRoom::Corridor, ESubRoom::EngineRoom, ESubRoom::Airlock };

	struct FCrewAboard
	{
		FTestWorld Test;
		ASubmarine* Submarine = nullptr;
		ACrewWalker* Walker = nullptr;

		explicit FCrewAboard(ESubRoom Start)
		{
			Submarine = Test.World->SpawnActor<ASubmarine>();
			Submarine->ResetMotion(FVector(0, 0, 5000), 0);
			Walker = Test.World->SpawnActor<ACrewWalker>();
			Walker->Board(Submarine, Start);
			Test.TickOnce();
		}

		FVector Local() const { return Submarine->GetActorTransform().InverseTransformPosition(Walker->GetActorLocation()); }

		double DistanceFrom(ESubRoom Room) const
		{
			return FVector::Dist2D(Local(), SubLayout::CrewPoints().Points[SubLayout::CrewPointIn(Room)]);
		}

		double DistanceFromLinks() const
		{
			const FCrewPath& Path = SubLayout::CrewPoints();
			FVector Spot = Local();
			Spot.Z = 0;
			double Nearest = UE_BIG_NUMBER;
			for (const TPair<int32, int32>& Link : Path.Links)
			{
				Nearest = FMath::Min(Nearest, FMath::PointDistToSegment(Spot, Path.Points[Link.Key], Path.Points[Link.Value]));
			}
			return Nearest;
		}
	};
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FCrewEveryRoomConnects, "WaterGame.Crew.EveryRoomConnects", CrewFlags)
bool FCrewEveryRoomConnects::RunTest(const FString&)
{
	for (ESubRoom From : CrewRooms)
	{
		const int32 Point = SubLayout::CrewPointIn(From);
		TestTrue(TEXT("the point is in its room"), SubLayout::RoomAt(SubLayout::CrewPoints().Points[Point]) == From);
		for (ESubRoom To : CrewRooms)
		{
			const TArray<int32> Route = SubLayout::CrewPoints().FindRoute(Point, SubLayout::CrewPointIn(To));
			TestTrue(TEXT("a route exists"), Route.Num() > 0 && Route[0] == Point && Route.Last() == SubLayout::CrewPointIn(To));
		}
	}
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FCrewShortestRoute, "WaterGame.Crew.ShortestRoute", CrewFlags)
bool FCrewShortestRoute::RunTest(const FString&)
{
	FCrewPath Path;
	Path.Points = { FVector(0, 0, 0), FVector(100, 0, 0), FVector(200, 0, 0), FVector(300, 0, 0) };
	Path.Links = { { 0, 1 }, { 1, 2 }, { 2, 3 }, { 0, 3 } };
	TestTrue(TEXT("takes the direct link"), Path.FindRoute(0, 3) == TArray<int32>({ 0, 3 }));
	TestTrue(TEXT("works backwards"), Path.FindRoute(3, 0) == TArray<int32>({ 3, 0 }));
	TestTrue(TEXT("already there"), Path.FindRoute(2, 2) == TArray<int32>({ 2 }));
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FCrewNoRouteIsEmpty, "WaterGame.Crew.NoRouteIsEmpty", CrewFlags)
bool FCrewNoRouteIsEmpty::RunTest(const FString&)
{
	FCrewPath Path;
	Path.Points = { FVector(0, 0, 0), FVector(100, 0, 0), FVector(200, 0, 0) };
	Path.Links = { { 0, 1 } };
	TestEqual(TEXT("unlinked point"), Path.FindRoute(0, 2).Num(), 0);
	TestEqual(TEXT("point that does not exist"), Path.FindRoute(0, 9).Num(), 0);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FCrewRoutesMissWalls, "WaterGame.Crew.RoutesMissWalls", CrewFlags)
bool FCrewRoutesMissWalls::RunTest(const FString&)
{
	FTestWorld Test;
	Test.World->SpawnActor<ASubmarine>();
	Test.TickOnce();
	const FCrewPath& Path = SubLayout::CrewPoints();
	for (const TPair<int32, int32>& Link : Path.Links)
	{
		FHitResult Hit;
		const FVector Up(0, 0, 90);
		TestFalse(FString::Printf(TEXT("link %d to %d hits a wall"), Link.Key, Link.Value),
			Test.World->SweepSingleByChannel(Hit, Path.Points[Link.Key] + Up, Path.Points[Link.Value] + Up, FQuat::Identity, ECC_Pawn, FCollisionShape::MakeCapsule(34, 88)));
	}
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FCrewArrivesWhileMoving, "WaterGame.Crew.ArrivesWhileMoving", CrewFlags)
bool FCrewArrivesWhileMoving::RunTest(const FString&)
{
	FCrewAboard Aboard(ESubRoom::Corridor);
	const ESubRoom Visits[] = { ESubRoom::Cockpit, ESubRoom::Airlock, ESubRoom::EngineRoom, ESubRoom::Corridor };
	int32 Next = 0;
	Aboard.Walker->GoTo(Visits[0]);
	for (float Time = 0; Time < 60 && Next < 4; Time += 1.f / 60.f)
	{
		Aboard.Submarine->Controls.Throttle = 1;
		Aboard.Submarine->Controls.Turn = Time < 20 ? -1.f : Time < 40 ? 1.f : 0.f;
		Aboard.Submarine->Controls.BallastTarget = Time < 20 ? 1.f : Time < 40 ? -1.f : 0.f;
		Aboard.Test.TickOnce();
		if (Aboard.Walker->HasArrived())
		{
			const double Miss = Aboard.DistanceFrom(Visits[Next]);
			TestTrue(FString::Printf(TEXT("stop %d missed by %.1f cm"), Next, Miss), Miss <= 15);
			if (++Next < 4)
			{
				Aboard.Walker->GoTo(Visits[Next]);
			}
		}
	}
	TestEqual(TEXT("rooms reached"), Next, 4);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FCrewChangesMind, "WaterGame.Crew.ChangesMind", CrewFlags)
bool FCrewChangesMind::RunTest(const FString&)
{
	FCrewAboard Aboard(ESubRoom::Airlock);
	Aboard.Walker->GoTo(ESubRoom::EngineRoom);
	Aboard.Test.Tick(2);
	TestFalse(TEXT("half-way"), Aboard.Walker->HasArrived());
	Aboard.Walker->GoTo(ESubRoom::Cockpit);
	double Furthest = 0;
	for (int32 Index = 0; Index < 15 * 60 && !Aboard.Walker->HasArrived(); ++Index)
	{
		Aboard.Test.TickOnce();
		Furthest = FMath::Max(Furthest, Aboard.DistanceFromLinks());
	}
	TestTrue(TEXT("arrived in the cockpit"), Aboard.Walker->HasArrived() && Aboard.DistanceFrom(ESubRoom::Cockpit) <= 15);
	TestTrue(FString::Printf(TEXT("strayed %.1f cm from the links"), Furthest), Furthest <= 1);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FCrewWaitsForPlayer, "WaterGame.Crew.WaitsForPlayer", CrewFlags)
bool FCrewWaitsForPlayer::RunTest(const FString&)
{
	FCrewAboard Aboard(ESubRoom::EngineRoom);
	APlayerCrewCharacter* Player = Aboard.Test.World->SpawnActor<APlayerCrewCharacter>(FVector(-300, 0, 5092), FRotator::ZeroRotator);
	Aboard.Walker->GoTo(ESubRoom::Corridor);
	Aboard.Test.Tick(5);
	const double Gap = FVector::Dist2D(Aboard.Walker->GetActorLocation(), Player->GetActorLocation()) - 68;
	TestFalse(TEXT("is waiting"), Aboard.Walker->HasArrived());
	TestTrue(FString::Printf(TEXT("left a gap of %.1f cm"), Gap), Gap >= 50 && Gap <= 70);
	Player->Destroy();
	Aboard.Test.Tick(5);
	TestTrue(TEXT("carries on afterwards"), Aboard.Walker->HasArrived());
	return true;
}

#endif
