#include "Game/GreyBoxTour.h"
#include "Camera/CameraActor.h"
#include "Engine/World.h"
#include "GameFramework/PlayerController.h"
#include "InputKeyEventArgs.h"
#include "Kismet/KismetSystemLibrary.h"
#include "Misc/FileHelper.h"
#include "Misc/Paths.h"
#include "Player/PlayerCrewCharacter.h"
#include "Submarine/Submarine.h"
#include "UnrealClient.h"

namespace
{
	/** Loading hitches at the start are not the game's normal speed. */
	constexpr float MeasureFrom = 10;
}

AGreyBoxTour::AGreyBoxTour()
{
	PrimaryActorTick.bCanEverTick = true;
}

void AGreyBoxTour::BeginPlay()
{
	Super::BeginPlay();
	auto Player = [this] { return Cast<APlayerCrewCharacter>(GetWorld()->GetFirstPlayerController()->GetPawn()); };
	auto Submarine = [Player] { return Player() ? Player()->FindSubmarineUnderfoot() : nullptr; };
	auto Room = [Player, Submarine] { return Submarine() ? Submarine()->RoomAtWorld(Player()->GetActorLocation()) : ESubRoom::None; };

	Steps = {
		{ 6, [=, this] { Check(TEXT("starts in the corridor"), Room() == ESubRoom::Corridor); Picture(TEXT("1-corridor")); } },
		{ 7, [this] { Press(EKeys::W, true); } },
		{ 9.2f, [=, this] { Press(EKeys::W, false); Check(TEXT("W walks to the cockpit"), Room() == ESubRoom::Cockpit); } },
		{ 9.5f, [this] { Press(EKeys::E, true); } },
		{ 9.6f, [this] { Press(EKeys::E, false); } },
		{ 10, [=, this] { Check(TEXT("E sits down"), Player()->IsSeated()); Picture(TEXT("2-cockpit")); Press(EKeys::W, true); } },
		{ 12.5f, [=, this] { Press(EKeys::W, false); Check(TEXT("W opens the throttle"), Submarine()->Controls.Throttle > 0.99f); } },
		{ 16, [this] { Press(EKeys::D, true); } },
		{ 20, [=, this] { Check(TEXT("D turns right"), Submarine()->GetMotion().YawRate > 3); Picture(TEXT("3-turning")); Press(EKeys::D, false); } },
		{ 21, [=, this] { Check(TEXT("letting go of D centres the turn"), Submarine()->Controls.Turn == 0.f); Press(EKeys::SpaceBar, true); } },
		{ 23, [=, this] { Press(EKeys::SpaceBar, false); Check(TEXT("Space raises the ballast lever"), Submarine()->Controls.BallastTarget > 0.9f); ShowFromOutside(true); } },
		{ 23.6f, [this] { Picture(TEXT("4-outside")); } },
		{ 24.2f, [this] { ShowFromOutside(false); Press(EKeys::E, true); } },
		{ 24.3f, [this] { Press(EKeys::E, false); } },
		{ 24.8f, [=, this] { Check(TEXT("E stands up"), !Player()->IsSeated()); Press(EKeys::S, true); } },
		{ 28, [=, this] { Press(EKeys::S, false); Check(TEXT("walks back while moving"), Submarine()->GetMotion().Velocity.Size() > 500 && Room() != ESubRoom::Cockpit && Room() != ESubRoom::None); Picture(TEXT("5-walking-while-moving")); } },
		{ 30, [this] { Finish(); } }
	};
}

void AGreyBoxTour::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	Clock += DeltaSeconds;
	if (Clock > MeasureFrom)
	{
		Frames.Add(DeltaSeconds);
	}
	if (OutsideCamera)
	{
		if (const APlayerCrewCharacter* Player = Cast<APlayerCrewCharacter>(GetWorld()->GetFirstPlayerController()->GetPawn()))
		{
			const FTransform Hull = Player->FindSubmarineUnderfoot()->GetActorTransform();
			const FVector Eye = Hull.TransformPosition(FVector(1700, 1100, 500));
			OutsideCamera->SetActorLocationAndRotation(Eye, (Hull.TransformPosition(FVector(300, 0, 100)) - Eye).Rotation());
		}
	}
	while (NextStep < Steps.Num() && Clock >= Steps[NextStep].At)
	{
		Steps[NextStep++].Do();
	}
}

void AGreyBoxTour::Press(const FKey& Key, bool bDown)
{
	APlayerController* Player = GetWorld()->GetFirstPlayerController();
	Player->InputKey(FInputKeyEventArgs(nullptr, FInputDeviceId::CreateFromInternalId(0), Key, bDown ? IE_Pressed : IE_Released,
		bDown ? 1.f : 0.f, false, FPlatformTime::Cycles64()));
}

void AGreyBoxTour::Picture(const TCHAR* Name)
{
	FScreenshotRequest::RequestScreenshot(FPaths::ProjectSavedDir() / TEXT("Tour") / FString(Name) + TEXT(".png"), true, false);
}

void AGreyBoxTour::Check(const TCHAR* What, bool bPassed)
{
	Report.Add(FString::Printf(TEXT("%s  %s"), bPassed ? TEXT("ok  ") : TEXT("FAIL"), What));
}

void AGreyBoxTour::ShowFromOutside(bool bOutside)
{
	APlayerController* Player = GetWorld()->GetFirstPlayerController();
	if (bOutside)
	{
		OutsideCamera = GetWorld()->SpawnActor<ACameraActor>();
		Player->SetViewTarget(OutsideCamera);
	}
	else
	{
		Player->SetViewTarget(Player->GetPawn());
		OutsideCamera->Destroy();
		OutsideCamera = nullptr;
	}
}

void AGreyBoxTour::Finish()
{
	Frames.Sort();
	double Total = 0;
	for (float Frame : Frames)
	{
		Total += Frame;
	}
	const float Slow = Frames.Num() ? Frames[FMath::Min(Frames.Num() - 1, FMath::FloorToInt(Frames.Num() * 0.99f))] : 1.f;
	Report.Add(FString::Printf(TEXT("average %.0f frames/s, slowest 1%% below %.0f, over %d frames"), Frames.Num() / FMath::Max(Total, 0.001), 1 / Slow, Frames.Num()));
	FFileHelper::SaveStringArrayToFile(Report, *(FPaths::ProjectSavedDir() / TEXT("Tour/report.txt")));
	UKismetSystemLibrary::QuitGame(this, GetWorld()->GetFirstPlayerController(), EQuitPreference::Quit, false);
}
