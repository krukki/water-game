#include "Submarine/Submarine.h"
#include "Components/SceneComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "Engine/World.h"
#include "UObject/ConstructorHelpers.h"

namespace
{
	/** Space left between the hull and whatever it hit. */
	constexpr double RestingGap = 1;

	const FCollisionObjectQueryParams& SolidWorld()
	{
		static const FCollisionObjectQueryParams Params(ECC_TO_BITFIELD(ECC_WorldStatic) | ECC_TO_BITFIELD(ECC_WorldDynamic));
		return Params;
	}
}

ASubmarine::ASubmarine()
{
	PrimaryActorTick.bCanEverTick = true;
	PrimaryActorTick.TickGroup = TG_PrePhysics;

	RootComponent = CreateDefaultSubobject<USceneComponent>(TEXT("Root"));
	RootComponent->SetMobility(EComponentMobility::Movable);

	static ConstructorHelpers::FObjectFinder<UStaticMesh> Cube(TEXT("/Engine/BasicShapes/Cube.Cube"));

	auto AddPart = [this](const FBox& Box, const FString& Name)
	{
		UStaticMeshComponent* Part = CreateDefaultSubobject<UStaticMeshComponent>(*Name);
		Part->SetupAttachment(RootComponent);
		Part->SetStaticMesh(Cube.Object);
		Part->SetRelativeLocation(Box.GetCenter());
		Part->SetRelativeScale3D(Box.GetSize() / 100.0);
		// Keeps people in. The hull sweep below deals with the outside world.
		Part->SetCollisionEnabled(ECollisionEnabled::QueryOnly);
		Part->SetCollisionObjectType(ECC_WorldDynamic);
		Part->SetCollisionResponseToAllChannels(ECR_Ignore);
		Part->SetCollisionResponseToChannel(ECC_Pawn, ECR_Block);
		Parts.Add(Part);
		return Part;
	};

	int32 Index = 0;
	for (const FBox& Box : SubLayout::SolidParts())
	{
		AddPart(Box, FString::Printf(TEXT("Part%d"), Index++));
	}
	AddPart(SubLayout::WindowPane(), TEXT("WindowPane"))->SetVisibility(false);
}

void ASubmarine::BeginPlay()
{
	Super::BeginPlay();
	if (!bMotionPlaced)
	{
		ResetMotion(GetActorLocation(), GetActorRotation().Yaw);
	}
}

void ASubmarine::ResetMotion(const FVector& Location, float Yaw)
{
	bMotionPlaced = true;
	Motion = FSubMotionState();
	Motion.Location = Location;
	Motion.Rotation = FRotator(0, Yaw, 0);
	SetActorLocationAndRotation(Motion.Location, Motion.Rotation, false, nullptr, ETeleportType::TeleportPhysics);
}

ESubRoom ASubmarine::RoomAtWorld(const FVector& WorldPoint) const
{
	return SubLayout::RoomAt(GetActorTransform().InverseTransformPosition(WorldPoint));
}

void ASubmarine::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);

	const FSubMotionState Before = Motion;
	if (AdvanceSubMotion(Motion, Controls, Params, DeltaSeconds) <= 0.f)
	{
		return;
	}

	// Turning into rock: keep the old angle and lose the turn.
	if (!HullFits(Before.Location, Motion.Rotation) && HullFits(Before.Location, Before.Rotation))
	{
		Motion.Rotation = Before.Rotation;
		Motion.YawRate = 0.f;
	}

	FHitResult Hit;
	if (SweepHull(Before.Location, Motion.Location, Motion.Rotation, Hit))
	{
		if (Hit.bStartPenetrating)
		{
			Motion.Location = Before.Location + Hit.Normal * (Hit.PenetrationDepth + RestingGap);
		}
		else
		{
			const FVector Path = Motion.Location - Before.Location;
			const double Travel = FMath::Max(0.0, Hit.Time * Path.Size() - RestingGap);
			Motion.Location = Before.Location + Path.GetSafeNormal() * Travel;
		}
		const double Into = FVector::DotProduct(Motion.Velocity, Hit.Normal);
		if (Into < 0)
		{
			Motion.Velocity -= Hit.Normal * Into;
		}
	}

	SetActorLocationAndRotation(Motion.Location, Motion.Rotation);
}

bool ASubmarine::HullFits(const FVector& Location, const FRotator& Rotation) const
{
	const FCollisionQueryParams Query(SCENE_QUERY_STAT(HullFits), false, this);
	for (const FBox& Part : SubLayout::HullParts())
	{
		if (GetWorld()->OverlapAnyTestByObjectType(Location + Rotation.RotateVector(Part.GetCenter()), Rotation.Quaternion(),
			SolidWorld(), FCollisionShape::MakeBox(Part.GetExtent()), Query))
		{
			return false;
		}
	}
	return true;
}

bool ASubmarine::SweepHull(const FVector& From, const FVector& To, const FRotator& Rotation, FHitResult& OutHit) const
{
	const FCollisionQueryParams Query(SCENE_QUERY_STAT(SweepHull), false, this);
	bool bHit = false;
	for (const FBox& Part : SubLayout::HullParts())
	{
		const FVector Offset = Rotation.RotateVector(Part.GetCenter());
		FHitResult Hit;
		if (GetWorld()->SweepSingleByObjectType(Hit, From + Offset, To + Offset, Rotation.Quaternion(),
			SolidWorld(), FCollisionShape::MakeBox(Part.GetExtent()), Query) && (!bHit || Hit.Time < OutHit.Time))
		{
			OutHit = Hit;
			bHit = true;
		}
	}
	return bHit;
}
