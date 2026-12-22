#pragma once

#include "CoreMinimal.h"

struct FCrewPath;

enum class ESubRoom : uint8 { None, Cockpit, Corridor, EngineRoom, Airlock };

/** Where everything is inside the submarine. The floor is at Z 0 and +X is forward. */
namespace SubLayout
{
	WATERGAME_API FBox RoomBounds(ESubRoom Room);

	/** None when the point is outside every room. */
	WATERGAME_API ESubRoom RoomAt(const FVector& LocalPoint);

	WATERGAME_API FVector SeatPoint();

	/** Floors, ceilings and walls. */
	WATERGAME_API TArray<FBox> SolidParts();

	/** Fills the window opening, so nobody climbs out. */
	WATERGAME_API FBox WindowPane();

	/** The outside shape, used for hitting rock. */
	WATERGAME_API TArray<FBox> HullParts();

	/** Where crew members can walk. */
	WATERGAME_API const FCrewPath& CrewPoints();

	/** The point where a crew member stands in a room. */
	WATERGAME_API int32 CrewPointIn(ESubRoom Room);
}
