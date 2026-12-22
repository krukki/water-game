#pragma once

#include "CoreMinimal.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "CrewMovementComponent.generated.h"

class ASubmarine;

/**
 * Walking inside a submarine that is itself moving. Before each step the person is carried
 * exactly as far as the submarine went, so walking and jumping work as if it stood still.
 */
UCLASS()
class WATERGAME_API UCrewMovementComponent : public UCharacterMovementComponent
{
	GENERATED_BODY()

public:
	UCrewMovementComponent();

	/** The submarine this person is inside, or null. */
	ASubmarine* GetSubmarine() const { return Submarine.Get(); }

	/** Moves the person along with the submarine if it moved since the last call. */
	void CarryWithSubmarine();

	virtual void TickComponent(float DeltaTime, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction) override;
	virtual void UpdateBasedMovement(float DeltaSeconds) override;

private:
	void FindSubmarine();

	TWeakObjectPtr<ASubmarine> Submarine;
	FTransform CarriedTo = FTransform::Identity;
};
