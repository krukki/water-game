#pragma once

#include "CoreMinimal.h"
#include "Engine/Engine.h"
#include "Engine/StaticMeshActor.h"
#include "Engine/StaticMesh.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/World.h"
#include "GameFramework/WorldSettings.h"

/** A temporary game world for tests. It disappears with this object. */
class FTestWorld
{
public:
	UWorld* World = nullptr;

	FTestWorld()
	{
		World = UWorld::CreateWorld(EWorldType::Game, false, TEXT("WaterGameTestWorld"));
		FWorldContext& Context = GEngine->CreateNewWorldContext(EWorldType::Game);
		Context.SetCurrentWorld(World);
		World->InitializeActorsForPlay(FURL());
		World->GetWorldSettings()->NotifyBeginPlay();
	}

	~FTestWorld()
	{
		World->EndPlay(EEndPlayReason::Quit);
		GEngine->DestroyWorldContext(World);
		World->DestroyWorld(false);
	}

	FTestWorld(const FTestWorld&) = delete;
	FTestWorld& operator=(const FTestWorld&) = delete;

	void Tick(float Seconds, float Step = 1.f / 60.f)
	{
		const int32 Steps = FMath::Max(1, FMath::RoundToInt(Seconds / Step));
		for (int32 Index = 0; Index < Steps; ++Index)
		{
			TickOnce(Step);
		}
	}

	void TickOnce(float Step = 1.f / 60.f)
	{
		++GFrameCounter;
		World->Tick(LEVELTICK_All, Step);
	}

	/** A solid block that never moves, like a rock. */
	AStaticMeshActor* AddRock(const FBox& Bounds)
	{
		AStaticMeshActor* Rock = World->SpawnActor<AStaticMeshActor>();
		// A fixed actor refuses changes once the game is running, so make it movable first.
		Rock->SetMobility(EComponentMobility::Movable);
		Rock->GetStaticMeshComponent()->SetStaticMesh(LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Cube.Cube")));
		Rock->GetStaticMeshComponent()->SetCollisionProfileName(TEXT("BlockAll"));
		Rock->SetActorTransform(FTransform(FQuat::Identity, Bounds.GetCenter(), Bounds.GetSize() / 100.0));
		return Rock;
	}
};
