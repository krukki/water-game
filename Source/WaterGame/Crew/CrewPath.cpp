#include "Crew/CrewPath.h"

namespace
{
	/** Makes the route with fewer stops win when two are the same length. */
	constexpr double StopCost = 1;
}

TArray<int32> FCrewPath::FindRoute(int32 From, int32 To) const
{
	TArray<int32> Route;
	if (!Points.IsValidIndex(From) || !Points.IsValidIndex(To))
	{
		return Route;
	}

	TArray<double> Cost;
	Cost.Init(UE_BIG_NUMBER, Points.Num());
	TArray<int32> CameFrom;
	CameFrom.Init(INDEX_NONE, Points.Num());
	TArray<bool> Done;
	Done.Init(false, Points.Num());
	Cost[From] = 0;

	while (true)
	{
		int32 Here = INDEX_NONE;
		for (int32 Index = 0; Index < Points.Num(); ++Index)
		{
			if (!Done[Index] && Cost[Index] < UE_BIG_NUMBER && (Here == INDEX_NONE || Cost[Index] < Cost[Here]))
			{
				Here = Index;
			}
		}
		if (Here == INDEX_NONE)
		{
			return Route;
		}
		if (Here == To)
		{
			break;
		}
		Done[Here] = true;
		for (const TPair<int32, int32>& Link : Links)
		{
			const int32 There = Link.Key == Here ? Link.Value : Link.Value == Here ? Link.Key : INDEX_NONE;
			if (There == INDEX_NONE || !Points.IsValidIndex(There))
			{
				continue;
			}
			const double Total = Cost[Here] + FVector::Dist(Points[Here], Points[There]) + StopCost;
			if (Total < Cost[There])
			{
				Cost[There] = Total;
				CameFrom[There] = Here;
			}
		}
	}

	for (int32 Index = To; Index != INDEX_NONE; Index = CameFrom[Index])
	{
		Route.Insert(Index, 0);
	}
	return Route;
}

double FCrewPath::RouteLength(const TArray<int32>& Route) const
{
	double Length = 0;
	for (int32 Index = 1; Index < Route.Num(); ++Index)
	{
		Length += FVector::Dist(Points[Route[Index - 1]], Points[Route[Index]]);
	}
	return Length;
}
