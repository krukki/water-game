#include "Game/GreyBoxHud.h"
#include "Engine/Canvas.h"
#include "Engine/Engine.h"
#include "Misc/App.h"
#include "Player/PlayerCrewCharacter.h"
#include "Submarine/Submarine.h"

namespace
{
	/** How deep the starting point is, in metres. */
	constexpr double StartDepth = 200;
}

void AGreyBoxHud::DrawHUD()
{
	Super::DrawHUD();
	const APlayerCrewCharacter* Player = Cast<APlayerCrewCharacter>(GetOwningPawn());
	const ASubmarine* Submarine = Player ? Player->FindSubmarineUnderfoot() : nullptr;
	if (!Canvas || !Submarine)
	{
		return;
	}
	SmoothedFrame = FMath::Lerp(SmoothedFrame, FApp::GetDeltaTime(), 0.05);

	const FSubMotionState& Motion = Submarine->GetMotion();
	const FSubControls& Levers = Submarine->Controls;
	const FString Lines[] = {
		FString::Printf(TEXT("Speed      %.1f m/s"), Motion.Velocity.Size() / 100),
		FString::Printf(TEXT("Depth      %.0f m"), StartDepth - Motion.Location.Z / 100),
		FString::Printf(TEXT("Throttle   %+.0f%%"), Levers.Throttle * 100),
		FString::Printf(TEXT("Ballast    %+.0f%%"), Levers.BallastTarget * 100),
		FString::Printf(TEXT("Frames/s   %.0f"), 1.0 / FMath::Max(SmoothedFrame, 0.0001))
	};
	const float Scale = FMath::Max(1.f, Canvas->SizeY / 720.f);
	float Y = 24 * Scale;
	for (const FString& Line : Lines)
	{
		DrawText(Line, FLinearColor(0.6f, 0.9f, 0.8f), 24 * Scale, Y, GEngine->GetSmallFont(), Scale);
		Y += 18 * Scale;
	}

	const FString Help = Player->IsSeated()
		? TEXT("W/S throttle   A/D turn   Space/Ctrl rise and sink   X stop engine   E stand up   Esc quit")
		: TEXT("WASD walk   Space jump   E sit at the pilot seat (front of the submarine)   Esc quit");
	DrawText(Help, FLinearColor(0.6f, 0.7f, 0.7f), 24 * Scale, Canvas->SizeY - 36 * Scale, GEngine->GetSmallFont(), Scale);
}
