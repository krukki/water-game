#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "Submarine/SubLayout.h"
#include "Submarine/SubMotion.h"
#include "Submarine.generated.h"

class UStaticMeshComponent;

/** The player's submarine. It really moves through the world, with people walking around inside. */
UCLASS()
class WATERGAME_API ASubmarine : public AActor
{
	GENERATED_BODY()

public:
	ASubmarine();

	FSubControls Controls;
	FSubMotionParams Params;

	const FSubMotionState& GetMotion() const { return Motion; }
	void ResetMotion(const FVector& Location, float Yaw);
	ESubRoom RoomAtWorld(const FVector& WorldPoint) const;

	virtual void Tick(float DeltaSeconds) override;
	virtual FVector GetVelocity() const override { return Motion.Velocity; }

protected:
	virtual void BeginPlay() override;

private:
	bool HullFits(const FVector& Location, const FRotator& Rotation) const;
	bool SweepHull(const FVector& From, const FVector& To, const FRotator& Rotation, FHitResult& OutHit) const;

	FSubMotionState Motion;
	bool bMotionPlaced = false;

	UPROPERTY()
	TArray<TObjectPtr<UStaticMeshComponent>> Parts;
};
