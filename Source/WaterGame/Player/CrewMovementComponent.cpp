#include "Player/CrewMovementComponent.h"
#include "Components/PrimitiveComponent.h"
#include "EngineUtils.h"
#include "GameFramework/Character.h"
#include "Player/PlayerCrewCharacter.h"
#include "Submarine/Submarine.h"

UCrewMovementComponent::UCrewMovementComponent()
{
	MaxWalkSpeed = 400.f;
	JumpZVelocity = 350.f;
	AirControl = 0.2f;
	bRunPhysicsWithNoController = true;
	// The submarine's speed is added by carrying, so a jump must not add it again.
	bImpartBaseVelocityX = false;
	bImpartBaseVelocityY = false;
	bImpartBaseVelocityZ = false;
	bImpartBaseAngularVelocity = false;
}

void UCrewMovementComponent::TickComponent(float DeltaTime, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction)
{
	FindSubmarine();
	CarryWithSubmarine();
	Super::TickComponent(DeltaTime, TickType, ThisTickFunction);
	if (APlayerCrewCharacter* Person = Cast<APlayerCrewCharacter>(CharacterOwner))
	{
		Person->UpdateView();
	}
}

void UCrewMovementComponent::UpdateBasedMovement(float DeltaSeconds)
{
	const UPrimitiveComponent* Floor = GetMovementBase();
	if (Floor && Floor->GetOwner() == Submarine.Get() && Submarine.IsValid())
	{
		SaveBaseLocation();
		return;
	}
	Super::UpdateBasedMovement(DeltaSeconds);
}

void UCrewMovementComponent::FindSubmarine()
{
	if (!UpdatedComponent || Submarine.IsValid())
	{
		return;
	}
	for (TActorIterator<ASubmarine> It(GetWorld()); It; ++It)
	{
		if (It->RoomAtWorld(UpdatedComponent->GetComponentLocation()) != ESubRoom::None)
		{
			Submarine = *It;
			CarriedTo = It->GetActorTransform();
			AddTickPrerequisiteActor(*It);
			return;
		}
	}
}

void UCrewMovementComponent::CarryWithSubmarine()
{
	const APlayerCrewCharacter* Person = Cast<APlayerCrewCharacter>(CharacterOwner);
	if (!UpdatedComponent || !Submarine.IsValid() || !Person)
	{
		return;
	}
	const FTransform Now = Submarine->GetActorTransform();
	const FVector Location = Now.TransformPosition(CarriedTo.InverseTransformPosition(UpdatedComponent->GetComponentLocation()));
	Velocity = Now.TransformVectorNoScale(CarriedTo.InverseTransformVectorNoScale(Velocity));
	CarriedTo = Now;

	// The floor stays "down" when the submarine tilts.
	SetGravityDirection(-Now.GetUnitAxis(EAxis::Z));
	UpdatedComponent->SetWorldLocationAndRotation(Location, Person->GetBodyRotation(), false, nullptr, ETeleportType::TeleportPhysics);
}
