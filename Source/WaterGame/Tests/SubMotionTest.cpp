#include "CoreMinimal.h"
#include "Misc/AutomationTest.h"
#include "Submarine/SubMotion.h"

#if WITH_DEV_AUTOMATION_TESTS

namespace
{
	constexpr EAutomationTestFlags SubMotionFlags = EAutomationTestFlags::EditorContext | EAutomationTestFlags::EngineFilter;

	FSubControls Levers(float Throttle, float Turn = 0.f, float Ballast = 0.f)
	{
		FSubControls Controls;
		Controls.Throttle = Throttle;
		Controls.Turn = Turn;
		Controls.BallastTarget = Ballast;
		return Controls;
	}

	FSubMotionState CruisingAt(float Speed)
	{
		FSubMotionState State;
		State.Velocity = FVector(Speed, 0, 0);
		return State;
	}

	void Run(FSubMotionState& State, const FSubControls& Controls, float Seconds, int32 StepsPerSecond = 60, const FSubMotionParams& Params = FSubMotionParams())
	{
		const int32 Steps = FMath::RoundToInt(Seconds * StepsPerSecond);
		for (int32 Index = 0; Index < Steps; ++Index)
		{
			AdvanceSubMotion(State, Controls, Params, 1.f / StepsPerSecond);
		}
	}

	FVector LocalVelocity(const FSubMotionState& State)
	{
		return FRotator(0, State.Rotation.Yaw, 0).UnrotateVector(State.Velocity);
	}
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FSubMotionStartsSlowly, "WaterGame.SubMotion.StartsSlowly", SubMotionFlags)
bool FSubMotionStartsSlowly::RunTest(const FString&)
{
	FSubMotionState State;
	Run(State, Levers(1), 1);
	TestTrue(FString::Printf(TEXT("speed %.1f is 80 to 100"), State.Velocity.X), State.Velocity.X >= 80 && State.Velocity.X <= 100);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FSubMotionReachesTopSpeed, "WaterGame.SubMotion.ReachesTopSpeed", SubMotionFlags)
bool FSubMotionReachesTopSpeed::RunTest(const FString&)
{
	FSubMotionState State;
	Run(State, Levers(1), 60);
	TestNearlyEqual(TEXT("top speed"), State.Velocity.X, 800.0, 2.0);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FSubMotionKeepsDrifting, "WaterGame.SubMotion.KeepsDrifting", SubMotionFlags)
bool FSubMotionKeepsDrifting::RunTest(const FString&)
{
	FSubMotionState State = CruisingAt(800);
	Run(State, Levers(0), 4);
	TestTrue(FString::Printf(TEXT("speed %.1f is 460 to 510"), State.Velocity.X), State.Velocity.X >= 460 && State.Velocity.X <= 510);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FSubMotionReverseIsWeaker, "WaterGame.SubMotion.ReverseIsWeaker", SubMotionFlags)
bool FSubMotionReverseIsWeaker::RunTest(const FString&)
{
	FSubMotionState State;
	Run(State, Levers(-1), 60);
	TestNearlyEqual(TEXT("reverse speed"), State.Velocity.X, -400.0, 2.0);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FSubMotionTurningSlides, "WaterGame.SubMotion.TurningSlides", SubMotionFlags)
bool FSubMotionTurningSlides::RunTest(const FString&)
{
	FSubMotionState State = CruisingAt(800);
	Run(State, Levers(1, 1), 3);
	const double Sideways = LocalVelocity(State).Y;
	TestTrue(FString::Printf(TEXT("turning right slides left, speed %.1f"), Sideways), Sideways < -20);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FSubMotionBallastTakesTime, "WaterGame.SubMotion.BallastTakesTime", SubMotionFlags)
bool FSubMotionBallastTakesTime::RunTest(const FString&)
{
	FSubMotionState State;
	Run(State, Levers(0, 0, 1), 1);
	TestNearlyEqual(TEXT("ballast"), State.Ballast, 0.25f, 0.02f);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FSubMotionBallastRises, "WaterGame.SubMotion.BallastRises", SubMotionFlags)
bool FSubMotionBallastRises::RunTest(const FString&)
{
	FSubMotionState State;
	Run(State, Levers(0, 0, 1), 60);
	TestNearlyEqual(TEXT("climb speed"), State.Velocity.Z, 200.0, 2.0);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FSubMotionTiltIsLimited, "WaterGame.SubMotion.TiltIsLimited", SubMotionFlags)
bool FSubMotionTiltIsLimited::RunTest(const FString&)
{
	FSubMotionParams Params;
	Params.ClimbPitch = 90;
	Params.TurnRoll = 90;
	FSubMotionState State;
	double Worst = 0;
	for (int32 Index = 0; Index < 60 * 60; ++Index)
	{
		AdvanceSubMotion(State, Levers(1, 1, 1), Params, 1.f / 60.f);
		Worst = FMath::Max3(Worst, FMath::Abs(State.Rotation.Pitch), FMath::Abs(State.Rotation.Roll));
	}
	TestTrue(FString::Printf(TEXT("worst tilt %.2f stays within 15"), Worst), Worst <= 15.001);
	TestTrue(TEXT("it does tilt"), Worst > 10);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FSubMotionSameAtAnyFrameRate, "WaterGame.SubMotion.SameAtAnyFrameRate", SubMotionFlags)
bool FSubMotionSameAtAnyFrameRate::RunTest(const FString&)
{
	FSubMotionState At30, At60, At144;
	Run(At30, Levers(1, 1), 20, 30);
	Run(At60, Levers(1, 1), 20, 60);
	Run(At144, Levers(1, 1), 20, 144);
	TestTrue(TEXT("30 matches 60"), FVector::Dist(At30.Location, At60.Location) < 25);
	TestTrue(TEXT("144 matches 60"), FVector::Dist(At144.Location, At60.Location) < 25);
	TestTrue(TEXT("it moved"), At60.Location.Size() > 1000);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FSubMotionFreezeDoesNotJump, "WaterGame.SubMotion.FreezeDoesNotJump", SubMotionFlags)
bool FSubMotionFreezeDoesNotJump::RunTest(const FString&)
{
	FSubMotionState State = CruisingAt(800);
	const float Simulated = AdvanceSubMotion(State, Levers(1), FSubMotionParams(), 5.f);
	TestTrue(TEXT("simulates at most 0.1 s"), Simulated > 0.f && Simulated <= 0.1001f);
	TestTrue(FString::Printf(TEXT("moved %.1f, at most 81"), State.Location.X), State.Location.X > 0 && State.Location.X <= 81);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FSubMotionBadControlsAreClamped, "WaterGame.SubMotion.BadControlsAreClamped", SubMotionFlags)
bool FSubMotionBadControlsAreClamped::RunTest(const FString&)
{
	FSubMotionState State;
	Run(State, Levers(5), 60);
	TestNearlyEqual(TEXT("top speed"), State.Velocity.X, 800.0, 2.0);
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FSubMotionZeroTimeChangesNothing, "WaterGame.SubMotion.ZeroTimeChangesNothing", SubMotionFlags)
bool FSubMotionZeroTimeChangesNothing::RunTest(const FString&)
{
	FSubMotionState State = CruisingAt(300);
	const float Simulated = AdvanceSubMotion(State, Levers(1, 1, 1), FSubMotionParams(), 0.f);
	TestEqual(TEXT("time simulated"), Simulated, 0.f);
	TestEqual(TEXT("velocity"), State.Velocity, FVector(300, 0, 0));
	TestEqual(TEXT("location"), State.Location, FVector::ZeroVector);
	TestEqual(TEXT("ballast"), State.Ballast, 0.f);
	return true;
}

#endif
