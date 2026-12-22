#include "Player/PlayerCrewCharacter.h"
#include "Camera/CameraComponent.h"
#include "Components/CapsuleComponent.h"
#include "Player/CrewMovementComponent.h"
#include "Submarine/Submarine.h"

namespace
{
	constexpr double HighestLook = 85;
	/** How much of the submarine's tilt the view shows. Less is easier on the stomach. */
	constexpr double ViewLean = 0.5;
}

APlayerCrewCharacter::APlayerCrewCharacter(const FObjectInitializer& ObjectInitializer)
	: Super(ObjectInitializer.SetDefaultSubobjectClass<UCrewMovementComponent>(ACharacter::CharacterMovementComponentName))
{
	GetCapsuleComponent()->InitCapsuleSize(34, 88);
	bUseControllerRotationYaw = false;

	Camera = CreateDefaultSubobject<UCameraComponent>(TEXT("Camera"));
	Camera->SetupAttachment(GetCapsuleComponent());
	Camera->SetRelativeLocation(FVector(0, 0, 70));
	Camera->SetFieldOfView(90);
}

UCrewMovementComponent* APlayerCrewCharacter::GetCrewMovement() const
{
	return CastChecked<UCrewMovementComponent>(GetCharacterMovement());
}

void APlayerCrewCharacter::MoveInput(const FVector2D& Axis)
{
	AddMovementInput(GetActorForwardVector(), Axis.Y);
	AddMovementInput(GetActorRightVector(), Axis.X);
}

void APlayerCrewCharacter::LookInput(const FVector2D& Axis)
{
	LookYaw = FRotator::NormalizeAxis(LookYaw + Axis.X);
	LookPitch = FMath::Clamp(LookPitch + Axis.Y, -HighestLook, HighestLook);
}

ASubmarine* APlayerCrewCharacter::FindSubmarineUnderfoot() const
{
	return GetCrewMovement()->GetSubmarine();
}

FQuat APlayerCrewCharacter::GetBodyRotation() const
{
	const FQuat Look = FRotator(0, LookYaw, 0).Quaternion();
	const ASubmarine* Submarine = FindSubmarineUnderfoot();
	return Submarine ? Submarine->GetActorQuat() * Look : Look;
}

void APlayerCrewCharacter::UpdateView()
{
	FQuat Floor = FQuat::Identity;
	if (const ASubmarine* Submarine = FindSubmarineUnderfoot())
	{
		const FQuat Level = FRotator(0, Submarine->GetActorRotation().Yaw, 0).Quaternion();
		Floor = FQuat::Slerp(Level, Submarine->GetActorQuat(), ViewLean);
	}
	Camera->SetWorldRotation(Floor * FRotator(LookPitch, LookYaw, 0).Quaternion());
}
