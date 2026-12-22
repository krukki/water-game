#include "Crew/CrewWalker.h"
#include "Components/CapsuleComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Crew/CrewPath.h"
#include "Engine/StaticMesh.h"
#include "EngineUtils.h"
#include "Player/PlayerCrewCharacter.h"
#include "Submarine/Submarine.h"
#include "UObject/ConstructorHelpers.h"

namespace
{
	constexpr double WalkSpeed = 250;
	constexpr double Radius = 34;
	constexpr double HalfHeight = 88;
	/** Room left between the walker and the player. */
	constexpr double PoliteGap = 60;
}

ACrewWalker::ACrewWalker()
{
	PrimaryActorTick.bCanEverTick = true;
	PrimaryActorTick.TickGroup = TG_PrePhysics;

	Body = CreateDefaultSubobject<UCapsuleComponent>(TEXT("Body"));
	Body->InitCapsuleSize(Radius, HalfHeight);
	Body->SetCollisionEnabled(ECollisionEnabled::QueryOnly);
	Body->SetCollisionObjectType(ECC_Pawn);
	Body->SetCollisionResponseToAllChannels(ECR_Ignore);
	Body->SetCollisionResponseToChannel(ECC_Pawn, ECR_Block);
	Body->CanCharacterStepUpOn = ECB_No;
	RootComponent = Body;

	static ConstructorHelpers::FObjectFinder<UStaticMesh> Cylinder(TEXT("/Engine/BasicShapes/Cylinder.Cylinder"));
	Shape = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Shape"));
	Shape->SetupAttachment(Body);
	Shape->SetStaticMesh(Cylinder.Object);
	Shape->SetRelativeScale3D(FVector(Radius, Radius, HalfHeight) * 2 / 100);
	Shape->SetCollisionEnabled(ECollisionEnabled::NoCollision);
}

void ACrewWalker::Board(ASubmarine* InSubmarine, ESubRoom StartRoom)
{
	Submarine = InSubmarine;
	Route.Reset();
	LastPoint = SubLayout::CrewPointIn(StartRoom);
	AttachToActor(InSubmarine, FAttachmentTransformRules::KeepWorldTransform);
	SetActorRelativeRotation(FRotator::ZeroRotator);
	PlaceAt(SubLayout::CrewPoints().Points[LastPoint]);
}

void ACrewWalker::PlaceAt(const FVector& LocalFeet)
{
	Feet = LocalFeet;
	SetActorRelativeLocation(Feet + FVector(0, 0, HalfHeight));
}

bool ACrewWalker::GoTo(ESubRoom Room)
{
	const FCrewPath& Path = SubLayout::CrewPoints();
	const int32 Goal = SubLayout::CrewPointIn(Room);

	TArray<int32> Best = Path.FindRoute(LastPoint, Goal);
	if (Best.Num() == 0)
	{
		return false;
	}
	// Between two points, either carry on or turn back, whichever is shorter.
	if (Route.Num() > 0)
	{
		const TArray<int32> Onward = Path.FindRoute(Route[0], Goal);
		const double Back = FVector::Dist(Feet, Path.Points[LastPoint]) + Path.RouteLength(Best);
		const double Forward = FVector::Dist(Feet, Path.Points[Route[0]]) + Path.RouteLength(Onward);
		if (Onward.Num() > 0 && Forward < Back)
		{
			Best = Onward;
		}
		else
		{
			// Turning back: the link behind now starts at the point we were heading for.
			LastPoint = Route[0];
		}
	}
	Route = MoveTemp(Best);
	return true;
}

bool ACrewWalker::PlayerIsInTheWay(const FVector& LocalDirection) const
{
	for (TActorIterator<APlayerCrewCharacter> It(GetWorld()); It; ++It)
	{
		FVector Offset = Submarine->GetActorTransform().InverseTransformPosition(It->GetActorLocation()) - Feet;
		Offset.Z = 0;
		const double Ahead = FVector::DotProduct(Offset, LocalDirection);
		const double Aside = (Offset - LocalDirection * Ahead).Size();
		if (Ahead > 0 && Aside < Radius * 2 && Offset.Size() < Radius * 2 + PoliteGap)
		{
			return true;
		}
	}
	return false;
}

void ACrewWalker::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	if (!Submarine.IsValid())
	{
		return;
	}

	double Left = WalkSpeed * DeltaSeconds;
	while (Route.Num() > 0 && Left > 0)
	{
		const FVector Target = SubLayout::CrewPoints().Points[Route[0]];
		const FVector Offset = Target - Feet;
		const double Distance = Offset.Size();
		const FVector Direction = Offset.GetSafeNormal();
		if (Distance > UE_KINDA_SMALL_NUMBER && PlayerIsInTheWay(Direction))
		{
			return;
		}
		if (Distance <= Left)
		{
			PlaceAt(Target);
			LastPoint = Route[0];
			Route.RemoveAt(0);
			Left -= Distance;
		}
		else
		{
			PlaceAt(Feet + Direction * Left);
			Left = 0;
		}
	}
}
