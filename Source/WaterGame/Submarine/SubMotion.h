#pragma once

#include "CoreMinimal.h"

/** What the pilot asks for. Each value runs from -1 to 1. */
struct FSubControls
{
	float Throttle = 0.f;
	float Turn = 0.f;
	/** 1 empties the tanks and rises, -1 fills them and sinks. */
	float BallastTarget = 0.f;
};

/** How the submarine handles. Centimetres, seconds and degrees. */
struct FSubMotionParams
{
	float ThrustAccel = 100.f;
	float ForwardDrag = 0.125f;
	float SideDrag = 0.8f;
	float BallastAccel = 40.f;
	float VerticalDrag = 0.2f;
	/** Ballast change per second. */
	float BallastRate = 0.25f;
	float TurnAccel = 3.f;
	float TurnDrag = 0.25f;
	float ReverseFactor = 0.5f;
	float MaxTilt = 15.f;
	/** Nose-up angle at top climb speed. */
	float ClimbPitch = 10.f;
	/** Lean at top turning speed. */
	float TurnRoll = 6.f;
	float TiltResponse = 1.f;
};

struct FSubMotionState
{
	FVector Location = FVector::ZeroVector;
	FRotator Rotation = FRotator::ZeroRotator;
	/** World space. */
	FVector Velocity = FVector::ZeroVector;
	float YawRate = 0.f;
	float Ballast = 0.f;
};

/**
 * Moves the submarine forward in time and returns the time actually simulated.
 * A long freeze is cut short, so the submarine never leaps ahead.
 */
WATERGAME_API float AdvanceSubMotion(FSubMotionState& State, const FSubControls& Controls, const FSubMotionParams& Params, float DeltaSeconds);
