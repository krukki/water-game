#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "Submarine/SubLayout.h"
#include "CrewWalker.generated.h"

class ASubmarine;
class UCapsuleComponent;
class UStaticMeshComponent;

/** A stand-in crew member who walks between rooms on fixed points. */
UCLASS()
class WATERGAME_API ACrewWalker : public AActor
{
	GENERATED_BODY()

public:
	ACrewWalker();

	void Board(ASubmarine* InSubmarine, ESubRoom StartRoom);

	/** Can be called at any time, even half-way to another room. False if there is no way there. */
	bool GoTo(ESubRoom Room);
	bool HasArrived() const { return Route.Num() == 0; }

	virtual void Tick(float DeltaSeconds) override;

private:
	bool PlayerIsInTheWay(const FVector& LocalDirection) const;
	void PlaceAt(const FVector& LocalFeet);

	TWeakObjectPtr<ASubmarine> Submarine;
	/** Measured inside the submarine, on the floor. */
	FVector Feet = FVector::ZeroVector;
	/** Points still to reach, nearest first. */
	TArray<int32> Route;
	/** The point last left or reached. */
	int32 LastPoint = 0;

	UPROPERTY()
	TObjectPtr<UCapsuleComponent> Body;
	UPROPERTY()
	TObjectPtr<UStaticMeshComponent> Shape;
};
