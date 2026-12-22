#include "Submarine/SubMotion.h"

namespace
{
	constexpr float LongestFrame = 0.1f;
	constexpr float LongestStep = 1.f / 120.f;

	/** Exact speed after pushing against drag for a while, so step size barely matters. */
	double PushAgainstDrag(double Speed, double Accel, double Drag, double Seconds)
	{
		if (Drag <= UE_SMALL_NUMBER)
		{
			return Speed + Accel * Seconds;
		}
		const double Settled = Accel / Drag;
		return Settled + (Speed - Settled) * FMath::Exp(-Drag * Seconds);
	}

	double SafeRatio(double Value, double Top)
	{
		return Top > UE_SMALL_NUMBER ? Value / Top : 0.0;
	}
}

float AdvanceSubMotion(FSubMotionState& State, const FSubControls& Controls, const FSubMotionParams& Params, float DeltaSeconds)
{
	const float Time = FMath::Clamp(DeltaSeconds, 0.f, LongestFrame);
	if (Time <= 0.f)
	{
		return 0.f;
	}

	const float Throttle = FMath::Clamp(Controls.Throttle, -1.f, 1.f);
	const float Turn = FMath::Clamp(Controls.Turn, -1.f, 1.f);
	const float BallastTarget = FMath::Clamp(Controls.BallastTarget, -1.f, 1.f);
	const double Thrust = Params.ThrustAccel * Throttle * (Throttle < 0.f ? Params.ReverseFactor : 1.f);
	const double TopClimb = SafeRatio(Params.BallastAccel, Params.VerticalDrag);
	const double TopTurn = SafeRatio(Params.TurnAccel, Params.TurnDrag);

	const int32 Steps = FMath::Max(1, FMath::CeilToInt(Time / LongestStep));
	const double Step = double(Time) / Steps;
	for (int32 Index = 0; Index < Steps; ++Index)
	{
		State.Ballast = FMath::FInterpConstantTo(State.Ballast, BallastTarget, Step, Params.BallastRate);

		State.YawRate = PushAgainstDrag(State.YawRate, Params.TurnAccel * Turn, Params.TurnDrag, Step);
		State.Rotation.Yaw = FRotator::NormalizeAxis(State.Rotation.Yaw + State.YawRate * Step);

		// Drag acts along the hull, not along the direction of travel, so turning makes it slide.
		const FRotator Heading(0, State.Rotation.Yaw, 0);
		const FVector Before = State.Velocity;
		FVector Local = Heading.UnrotateVector(State.Velocity);
		Local.X = PushAgainstDrag(Local.X, Thrust, Params.ForwardDrag, Step);
		Local.Y = PushAgainstDrag(Local.Y, 0.0, Params.SideDrag, Step);
		Local.Z = PushAgainstDrag(Local.Z, Params.BallastAccel * State.Ballast, Params.VerticalDrag, Step);
		State.Velocity = Heading.RotateVector(Local);
		State.Location += (Before + State.Velocity) * 0.5 * Step;

		const double Pitch = FMath::Clamp(Params.ClimbPitch * SafeRatio(State.Velocity.Z, TopClimb), -Params.MaxTilt, Params.MaxTilt);
		const double Roll = FMath::Clamp(Params.TurnRoll * SafeRatio(State.YawRate, TopTurn), -Params.MaxTilt, Params.MaxTilt);
		State.Rotation.Pitch = PushAgainstDrag(State.Rotation.Pitch, Pitch * Params.TiltResponse, Params.TiltResponse, Step);
		State.Rotation.Roll = PushAgainstDrag(State.Rotation.Roll, Roll * Params.TiltResponse, Params.TiltResponse, Step);
	}
	return Time;
}
