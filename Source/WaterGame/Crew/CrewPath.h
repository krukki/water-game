#pragma once

#include "CoreMinimal.h"

/** Fixed walking points and the straight links between them. */
struct WATERGAME_API FCrewPath
{
	/** On the floor, measured inside the submarine. */
	TArray<FVector> Points;
	/** Each link works in both directions. */
	TArray<TPair<int32, int32>> Links;

	/** Shortest way, including both ends. Empty if there is none. */
	TArray<int32> FindRoute(int32 From, int32 To) const;

	double RouteLength(const TArray<int32>& Route) const;
};
