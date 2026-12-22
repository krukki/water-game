#include "Game/GreyBoxGameMode.h"
#include "Components/DirectionalLightComponent.h"
#include "Components/ExponentialHeightFogComponent.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Components/PostProcessComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Crew/CrewWalker.h"
#include "Engine/StaticMesh.h"
#include "Engine/StaticMeshActor.h"
#include "Engine/World.h"
#include "Game/GreyBoxHud.h"
#include "Game/GreyBoxTour.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Misc/CommandLine.h"
#include "Misc/Parse.h"
#include "Player/PlayerCrewCharacter.h"
#include "Submarine/Submarine.h"

namespace
{
	constexpr double SeaFloor = -6000;
	constexpr double HalfOcean = 25000;
	constexpr double PostSpacing = 1000;
	/** Post tops stay below the submarine's starting depth, so they never pass through a room. */
	constexpr double HighestPost = -500;
	const FLinearColor RockColour(0.05f, 0.06f, 0.06f);
	const FLinearColor WaterColour(0.004f, 0.018f, 0.014f);

	/** Open water around the starting point and straight ahead of it. */
	bool KeepClear(const FVector2D& Spot)
	{
		return Spot.X > -6000 && Spot.X < 15000 && FMath::Abs(Spot.Y) < 3500;
	}

	AActor* SpawnHolder(UWorld* World)
	{
		AActor* Holder = World->SpawnActor<AActor>();
		USceneComponent* Root = NewObject<USceneComponent>(Holder, TEXT("Root"));
		Holder->SetRootComponent(Root);
		Root->RegisterComponent();
		return Holder;
	}

	template <typename T>
	T* AddTo(AActor* Holder)
	{
		T* Component = NewObject<T>(Holder);
		Component->SetupAttachment(Holder->GetRootComponent());
		return Component;
	}
}

AGreyBoxGameMode::AGreyBoxGameMode()
{
	PrimaryActorTick.bCanEverTick = true;
	DefaultPawnClass = APlayerCrewCharacter::StaticClass();
	HUDClass = AGreyBoxHud::StaticClass();
}

void AGreyBoxGameMode::StartPlay()
{
	BuildOcean();
	Super::StartPlay();
	if (FParse::Param(FCommandLine::Get(), TEXT("GreyBoxTour")))
	{
		GetWorld()->SpawnActor<AGreyBoxTour>();
	}
}

APawn* AGreyBoxGameMode::SpawnDefaultPawnFor_Implementation(AController* NewPlayer, AActor* StartSpot)
{
	BuildOcean();
	return SpawnDefaultPawnAtTransform(NewPlayer, PlayerStart());
}

FTransform AGreyBoxGameMode::PlayerStart() const
{
	const FVector Corridor = SubLayout::RoomBounds(ESubRoom::Corridor).GetCenter();
	return FTransform(FVector(Corridor.X, Corridor.Y, 92)) * Submarine->GetActorTransform();
}

void AGreyBoxGameMode::BuildOcean()
{
	if (Submarine)
	{
		return;
	}
	AddWater();
	AddBlock(FBox(FVector(-HalfOcean * 2, -HalfOcean * 2, SeaFloor - 100), FVector(HalfOcean * 2, HalfOcean * 2, SeaFloor)), RockColour);
	AddRocks();
	AddPosts();

	Submarine = GetWorld()->SpawnActor<ASubmarine>();
	Submarine->ResetMotion(FVector::ZeroVector, 0);
	Walker = GetWorld()->SpawnActor<ACrewWalker>();
	Walker->Board(Submarine, ESubRoom::EngineRoom);
}

void AGreyBoxGameMode::AddWater()
{
	AActor* Water = SpawnHolder(GetWorld());

	UExponentialHeightFogComponent* Fog = AddTo<UExponentialHeightFogComponent>(Water);
	Fog->RegisterComponent();
	Fog->SetFogDensity(1.4f);
	Fog->SetFogHeightFalloff(0.0001f);
	Fog->SetFogInscatteringColor(WaterColour);
	Fog->SetVolumetricFog(true);
	Fog->SetVolumetricFogDistance(4000);
	Fog->SetVolumetricFogAlbedo(FColor(90, 150, 130));
	Fog->SetVolumetricFogExtinctionScale(0.25f);

	UDirectionalLightComponent* Surface = AddTo<UDirectionalLightComponent>(Water);
	Surface->SetMobility(EComponentMobility::Movable);
	Surface->SetRelativeRotation(FRotator(-75, 30, 0));
	Surface->SetIntensity(0.4f);
	Surface->SetLightColor(FLinearColor(0.25f, 0.8f, 0.65f));
	Surface->RegisterComponent();

	// A fixed exposure keeps the dark dark, instead of the camera brightening it.
	UPostProcessComponent* View = AddTo<UPostProcessComponent>(Water);
	View->bUnbound = true;
	View->Settings.bOverride_AutoExposureMinBrightness = true;
	View->Settings.bOverride_AutoExposureMaxBrightness = true;
	View->Settings.AutoExposureMinBrightness = 0.f;
	View->Settings.AutoExposureMaxBrightness = 0.f;
	View->Settings.bOverride_MotionBlurAmount = true;
	View->Settings.MotionBlurAmount = 0.f;
	View->RegisterComponent();
}

void AGreyBoxGameMode::AddBlock(const FBox& Bounds, const FLinearColor& Colour)
{
	AStaticMeshActor* Block = GetWorld()->SpawnActor<AStaticMeshActor>();
	Block->SetMobility(EComponentMobility::Movable);
	UStaticMeshComponent* Mesh = Block->GetStaticMeshComponent();
	Mesh->SetStaticMesh(LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Cube.Cube")));
	Mesh->SetCollisionProfileName(TEXT("BlockAll"));
	Mesh->CreateAndSetMaterialInstanceDynamic(0)->SetVectorParameterValue(TEXT("Color"), Colour);
	Block->SetActorTransform(FTransform(FQuat::Identity, Bounds.GetCenter(), Bounds.GetSize() / 100.0));
}

void AGreyBoxGameMode::AddRocks()
{
	FRandomStream Random(7);
	for (int32 Index = 0; Index < 60; ++Index)
	{
		const FVector2D Spot(Random.FRandRange(-HalfOcean, HalfOcean), Random.FRandRange(-HalfOcean, HalfOcean));
		const double Half = Random.FRandRange(400, 1000);
		const double Top = Random.FRandRange(-2000, 2500);
		if (!KeepClear(Spot))
		{
			AddBlock(FBox(FVector(Spot.X - Half, Spot.Y - Half, SeaFloor), FVector(Spot.X + Half, Spot.Y + Half, Top)), RockColour);
		}
	}
	// One straight ahead, for trying a crash.
	AddBlock(FBox(FVector(18000, -1500, SeaFloor), FVector(20000, 1500, 2500)), RockColour);
}

void AGreyBoxGameMode::AddPosts()
{
	AActor* Holder = SpawnHolder(GetWorld());
	UInstancedStaticMeshComponent* Posts = AddTo<UInstancedStaticMeshComponent>(Holder);
	Posts->SetStaticMesh(LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Cylinder.Cylinder")));
	Posts->SetCollisionProfileName(TEXT("BlockAll"));
	Posts->RegisterComponent();
	Posts->CreateAndSetMaterialInstanceDynamic(0)->SetVectorParameterValue(TEXT("Color"), FLinearColor(0.5f, 0.3f, 0.08f));

	FRandomStream Random(11);
	TArray<FTransform> Places;
	for (double X = -HalfOcean; X <= HalfOcean; X += PostSpacing)
	{
		for (double Y = -HalfOcean; Y <= HalfOcean; Y += PostSpacing)
		{
			const double Height = HighestPost - Random.FRandRange(0, 300) - SeaFloor;
			Places.Add(FTransform(FQuat::Identity, FVector(X, Y, SeaFloor + Height / 2), FVector(0.25, 0.25, Height / 100)));
		}
	}
	Posts->AddInstances(Places, false, true);
}

void AGreyBoxGameMode::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	if (!Walker || !Walker->HasArrived())
	{
		return;
	}
	WalkerRest -= DeltaSeconds;
	if (WalkerRest <= 0)
	{
		const ESubRoom Rooms[] = { ESubRoom::Cockpit, ESubRoom::Corridor, ESubRoom::EngineRoom, ESubRoom::Airlock };
		Walker->GoTo(Rooms[FMath::RandRange(0, 3)]);
		WalkerRest = FMath::FRandRange(2.f, 5.f);
	}
}
