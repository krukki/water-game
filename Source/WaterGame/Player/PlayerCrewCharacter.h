#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "PlayerCrewCharacter.generated.h"

class ASubmarine;
class UCameraComponent;
class UCrewMovementComponent;

/** The player, seen in first person. */
UCLASS()
class WATERGAME_API APlayerCrewCharacter : public ACharacter
{
	GENERATED_BODY()

public:
	explicit APlayerCrewCharacter(const FObjectInitializer& ObjectInitializer);

	/** X is right and Y is forward, each from -1 to 1. */
	void MoveInput(const FVector2D& Axis);

	/** Degrees. X turns right and Y looks up. */
	void LookInput(const FVector2D& Axis);

	/** The submarine the player is inside, even in mid-jump. */
	ASubmarine* FindSubmarineUnderfoot() const;

	/** Which way the body faces: with the submarine's floor, turned by the mouse. */
	FQuat GetBodyRotation() const;

	/** Points the camera. Runs after the player has moved. */
	void UpdateView();

private:
	UCrewMovementComponent* GetCrewMovement() const;

	UPROPERTY()
	TObjectPtr<UCameraComponent> Camera;

	/** Measured inside the submarine, so the view turns when the submarine does. */
	double LookYaw = 0;
	double LookPitch = 0;
};
