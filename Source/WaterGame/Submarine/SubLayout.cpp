#include "Submarine/SubLayout.h"
#include "Crew/CrewPath.h"

namespace
{
	constexpr double Ceiling = 240;
	constexpr double DoorHeight = 200;
	constexpr double DoorHalfWidth = 60;
	constexpr double WindowHalfWidth = 150;
	constexpr double WindowBottom = 70;
	constexpr double WindowTop = 210;
	constexpr double HalfWall = 5;
	constexpr double HullGap = 30;

	const ESubRoom Rooms[] = { ESubRoom::Cockpit, ESubRoom::Corridor, ESubRoom::EngineRoom, ESubRoom::Airlock };

	struct FOpening
	{
		double From = 0;
		double To = 0;
		double Bottom = 0;
		double Top = 0;
	};

	/** A wall across the submarine at one X, or along it at one Y. An opening leaves a hole. */
	void AddWall(TArray<FBox>& Parts, bool bAcross, double At, double From, double To, const FOpening* Opening = nullptr)
	{
		auto Add = [&](double Start, double End, double Bottom, double Top)
		{
			if (End - Start < 1 || Top - Bottom < 1)
			{
				return;
			}
			Parts.Add(bAcross
				? FBox(FVector(At - HalfWall, Start, Bottom), FVector(At + HalfWall, End, Top))
				: FBox(FVector(Start, At - HalfWall, Bottom), FVector(End, At + HalfWall, Top)));
		};
		if (!Opening)
		{
			Add(From, To, 0, Ceiling);
			return;
		}
		Add(From, Opening->From, 0, Ceiling);
		Add(Opening->To, To, 0, Ceiling);
		Add(Opening->From, Opening->To, 0, Opening->Bottom);
		Add(Opening->From, Opening->To, Opening->Top, Ceiling);
	}

	FOpening DoorAt(double Centre)
	{
		return { Centre - DoorHalfWidth, Centre + DoorHalfWidth, 0, DoorHeight };
	}
}

FBox SubLayout::RoomBounds(ESubRoom Room)
{
	switch (Room)
	{
	case ESubRoom::EngineRoom: return FBox(FVector(-900, -200, 0), FVector(-300, 200, Ceiling));
	case ESubRoom::Corridor: return FBox(FVector(-300, -100, 0), FVector(400, 100, Ceiling));
	case ESubRoom::Airlock: return FBox(FVector(-100, 100, 0), FVector(200, 400, Ceiling));
	case ESubRoom::Cockpit: return FBox(FVector(400, -200, 0), FVector(900, 200, Ceiling));
	default: return FBox(ForceInit);
	}
}

ESubRoom SubLayout::RoomAt(const FVector& LocalPoint)
{
	for (ESubRoom Room : Rooms)
	{
		if (RoomBounds(Room).IsInsideOrOn(LocalPoint))
		{
			return Room;
		}
	}
	return ESubRoom::None;
}

FVector SubLayout::SeatPoint()
{
	return FVector(780, 0, 0);
}

TArray<FBox> SubLayout::SolidParts()
{
	TArray<FBox> Parts;
	for (ESubRoom Room : Rooms)
	{
		const FBox Bounds = RoomBounds(Room);
		Parts.Add(FBox(FVector(Bounds.Min.X, Bounds.Min.Y, -10), FVector(Bounds.Max.X, Bounds.Max.Y, 0)));
		Parts.Add(FBox(FVector(Bounds.Min.X, Bounds.Min.Y, Ceiling), FVector(Bounds.Max.X, Bounds.Max.Y, Ceiling + 10)));
	}

	const FOpening CentreDoor = DoorAt(0);
	const FOpening AirlockDoor = DoorAt(RoomBounds(ESubRoom::Airlock).GetCenter().X);
	const FOpening Window = { -WindowHalfWidth, WindowHalfWidth, WindowBottom, WindowTop };

	// Engine room
	AddWall(Parts, true, -900, -200, 200);
	AddWall(Parts, false, -200, -900, -300);
	AddWall(Parts, false, 200, -900, -300);
	AddWall(Parts, true, -300, -200, 200, &CentreDoor);
	// Corridor
	AddWall(Parts, false, -100, -300, 400);
	AddWall(Parts, false, 100, -300, 400, &AirlockDoor);
	// Airlock
	AddWall(Parts, true, -100, 100, 400);
	AddWall(Parts, true, 200, 100, 400);
	AddWall(Parts, false, 400, -100, 200);
	// Cockpit
	AddWall(Parts, true, 400, -200, 200, &CentreDoor);
	AddWall(Parts, false, -200, 400, 900);
	AddWall(Parts, false, 200, 400, 900);
	AddWall(Parts, true, 900, -200, 200, &Window);
	return Parts;
}

FBox SubLayout::WindowPane()
{
	return FBox(FVector(900 - HalfWall, -WindowHalfWidth, WindowBottom), FVector(900 + HalfWall, WindowHalfWidth, WindowTop));
}

TArray<FBox> SubLayout::HullParts()
{
	return {
		FBox(FVector(-900 - HullGap, -200 - HullGap, -HullGap), FVector(900 + HullGap, 200 + HullGap, Ceiling + HullGap)),
		FBox(FVector(-100 - HullGap, 200 + HullGap, -HullGap), FVector(200 + HullGap, 400 + HullGap, Ceiling + HullGap))
	};
}

const FCrewPath& SubLayout::CrewPoints()
{
	static const FCrewPath Path = []
	{
		FCrewPath New;
		New.Points = {
			FVector(-600, 0, 0),   // Engine room
			FVector(50, 0, 0),     // Corridor
			FVector(50, 250, 0),   // Airlock
			FVector(460, 0, 0),    // Just inside the cockpit door
			FVector(520, -120, 0)  // Cockpit, out of the pilot's way
		};
		New.Links = { { 0, 1 }, { 1, 2 }, { 1, 3 }, { 3, 4 } };
		return New;
	}();
	return Path;
}

int32 SubLayout::CrewPointIn(ESubRoom Room)
{
	switch (Room)
	{
	case ESubRoom::EngineRoom: return 0;
	case ESubRoom::Airlock: return 2;
	case ESubRoom::Cockpit: return 4;
	default: return 1;
	}
}
