#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "PlayerCrewCharacter.generated.h"

class ASubmarine;
class UCameraComponent;
class UCrewMovementComponent;
class UInputAction;
class UInputMappingContext;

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

	/** Sits in the pilot seat, or stands up. False if nothing is in reach. */
	bool TryUse();
	bool IsSeated() const { return bSeated; }

	/** Which levers are being pushed, each from -1 to 1. Held until the next call. */
	void PilotInput(float ThrottleChange, float Turn, float BallastChange);
	void StopThrottle();

	/** Lets go of everything, as when the window loses focus. Levers stay where they are. */
	void ReleaseAllInput();

	/** The submarine the player is inside, even in mid-jump. */
	ASubmarine* FindSubmarineUnderfoot() const;

	/** Which way the body faces: with the submarine's floor, turned by the mouse. */
	FQuat GetBodyRotation() const;

	/** Points the camera. Runs after the player has moved. */
	void UpdateView();

	virtual void Tick(float DeltaSeconds) override;
	virtual void PawnClientRestart() override;
	virtual void SetupPlayerInputComponent(UInputComponent* PlayerInputComponent) override;

protected:
	virtual void BeginPlay() override;
	virtual void EndPlay(const EEndPlayReason::Type EndPlayReason) override;

private:
	void CreateInput();
	void ShowInputForPosture();
	void ReadHeldKeys();
	void MoveInsideSubmarine(const FVector& LocalFeet);
	UCrewMovementComponent* GetCrewMovement() const;

	UPROPERTY()
	TObjectPtr<UCameraComponent> Camera;

	/** Measured inside the submarine, so the view turns when the submarine does. */
	double LookYaw = 0;
	double LookPitch = 0;

	bool bSeated = false;
	float HeldThrottle = 0;
	float HeldTurn = 0;
	float HeldBallast = 0;
	FDelegateHandle FocusHandle;

	UPROPERTY()
	TObjectPtr<UInputMappingContext> OnFootKeys;
	UPROPERTY()
	TObjectPtr<UInputMappingContext> SeatedKeys;
	UPROPERTY()
	TObjectPtr<UInputAction> ForwardAction;
	UPROPERTY()
	TObjectPtr<UInputAction> RightAction;
	UPROPERTY()
	TObjectPtr<UInputAction> UpAction;
	UPROPERTY()
	TObjectPtr<UInputAction> LookAction;
	UPROPERTY()
	TObjectPtr<UInputAction> JumpAction;
	UPROPERTY()
	TObjectPtr<UInputAction> UseAction;
	UPROPERTY()
	TObjectPtr<UInputAction> StopAction;
	UPROPERTY()
	TObjectPtr<UInputAction> QuitAction;
};
