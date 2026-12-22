#include "Player/PlayerCrewCharacter.h"
#include "Camera/CameraComponent.h"
#include "Components/CapsuleComponent.h"
#include "Engine/LocalPlayer.h"
#include "EnhancedInputComponent.h"
#include "EnhancedInputSubsystems.h"
#include "EnhancedPlayerInput.h"
#include "Framework/Application/SlateApplication.h"
#include "GameFramework/PlayerController.h"
#include "InputAction.h"
#include "InputMappingContext.h"
#include "InputModifiers.h"
#include "Kismet/KismetSystemLibrary.h"
#include "Player/CrewMovementComponent.h"
#include "Submarine/Submarine.h"

namespace
{
	constexpr double HighestLook = 85;
	/** How much of the submarine's tilt the view shows. Less is easier on the stomach. */
	constexpr double ViewLean = 0.5;
	constexpr double MouseDegrees = 1.75;
	constexpr double StandingEyes = 70;
	constexpr double SeatedEyes = 30;
	constexpr double SeatReach = 150;
	/** How far a lever moves in one second. */
	constexpr float LeverSpeed = 0.5f;
	/** Feet to capsule centre, with a little room above the floor. */
	constexpr double BodyCentre = 90.5;
	const FVector BehindSeat(-90, 0, 0);
}

APlayerCrewCharacter::APlayerCrewCharacter(const FObjectInitializer& ObjectInitializer)
	: Super(ObjectInitializer.SetDefaultSubobjectClass<UCrewMovementComponent>(ACharacter::CharacterMovementComponentName))
{
	PrimaryActorTick.bCanEverTick = true;
	GetCapsuleComponent()->InitCapsuleSize(34, 88);
	bUseControllerRotationYaw = false;

	Camera = CreateDefaultSubobject<UCameraComponent>(TEXT("Camera"));
	Camera->SetupAttachment(GetCapsuleComponent());
	Camera->SetRelativeLocation(FVector(0, 0, StandingEyes));
	Camera->SetFieldOfView(90);
}

UCrewMovementComponent* APlayerCrewCharacter::GetCrewMovement() const
{
	return CastChecked<UCrewMovementComponent>(GetCharacterMovement());
}

void APlayerCrewCharacter::MoveInput(const FVector2D& Axis)
{
	if (bSeated)
	{
		return;
	}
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

bool APlayerCrewCharacter::TryUse()
{
	const ASubmarine* Submarine = FindSubmarineUnderfoot();
	if (!Submarine)
	{
		return false;
	}
	if (bSeated)
	{
		ReleaseAllInput();
		bSeated = false;
		MoveInsideSubmarine(SubLayout::SeatPoint() + BehindSeat);
		GetCharacterMovement()->SetMovementMode(MOVE_Walking);
	}
	else
	{
		const FVector Local = Submarine->GetActorTransform().InverseTransformPosition(GetActorLocation());
		if (FVector::Dist2D(Local, SubLayout::SeatPoint()) > SeatReach)
		{
			return false;
		}
		ReleaseAllInput();
		bSeated = true;
		GetCharacterMovement()->StopMovementImmediately();
		GetCharacterMovement()->DisableMovement();
		MoveInsideSubmarine(SubLayout::SeatPoint());
		LookYaw = 0;
		LookPitch = 0;
	}
	Camera->SetRelativeLocation(FVector(0, 0, bSeated ? SeatedEyes : StandingEyes));
	ShowInputForPosture();
	return true;
}

void APlayerCrewCharacter::MoveInsideSubmarine(const FVector& LocalFeet)
{
	// Catch up with the submarine first, or its last step would be added to the new place.
	GetCrewMovement()->CarryWithSubmarine();
	const FTransform Inside = FindSubmarineUnderfoot()->GetActorTransform();
	SetActorLocation(Inside.TransformPosition(LocalFeet + FVector(0, 0, BodyCentre)), false, nullptr, ETeleportType::TeleportPhysics);
}

void APlayerCrewCharacter::PilotInput(float ThrottleChange, float Turn, float BallastChange)
{
	HeldThrottle = FMath::Clamp(ThrottleChange, -1.f, 1.f);
	HeldTurn = FMath::Clamp(Turn, -1.f, 1.f);
	HeldBallast = FMath::Clamp(BallastChange, -1.f, 1.f);
}

void APlayerCrewCharacter::StopThrottle()
{
	ASubmarine* Submarine = FindSubmarineUnderfoot();
	if (bSeated && Submarine)
	{
		Submarine->Controls.Throttle = 0.f;
	}
}

void APlayerCrewCharacter::ReleaseAllInput()
{
	PilotInput(0, 0, 0);
	ConsumeMovementInputVector();
	StopJumping();
	ASubmarine* Submarine = FindSubmarineUnderfoot();
	if (bSeated && Submarine)
	{
		Submarine->Controls.Turn = 0.f;
	}
}

void APlayerCrewCharacter::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	ReadHeldKeys();

	ASubmarine* Submarine = FindSubmarineUnderfoot();
	if (bSeated && Submarine)
	{
		FSubControls& Levers = Submarine->Controls;
		Levers.Throttle = FMath::Clamp(Levers.Throttle + HeldThrottle * LeverSpeed * DeltaSeconds, -1.f, 1.f);
		Levers.BallastTarget = FMath::Clamp(Levers.BallastTarget + HeldBallast * LeverSpeed * DeltaSeconds, -1.f, 1.f);
		Levers.Turn = HeldTurn;
	}
}

void APlayerCrewCharacter::BeginPlay()
{
	Super::BeginPlay();
	if (FSlateApplication::IsInitialized())
	{
		FocusHandle = FSlateApplication::Get().OnApplicationActivationStateChanged().AddWeakLambda(this, [this](const bool bActive)
		{
			if (!bActive)
			{
				ReleaseAllInput();
			}
		});
	}
}

void APlayerCrewCharacter::EndPlay(const EEndPlayReason::Type EndPlayReason)
{
	if (FSlateApplication::IsInitialized())
	{
		FSlateApplication::Get().OnApplicationActivationStateChanged().Remove(FocusHandle);
	}
	Super::EndPlay(EndPlayReason);
}

void APlayerCrewCharacter::CreateInput()
{
	if (OnFootKeys)
	{
		return;
	}
	auto NewAction = [this](const TCHAR* Name, EInputActionValueType Type)
	{
		UInputAction* Action = NewObject<UInputAction>(this, Name);
		Action->ValueType = Type;
		return Action;
	};
	ForwardAction = NewAction(TEXT("Forward"), EInputActionValueType::Axis1D);
	RightAction = NewAction(TEXT("Right"), EInputActionValueType::Axis1D);
	UpAction = NewAction(TEXT("Up"), EInputActionValueType::Axis1D);
	LookAction = NewAction(TEXT("Look"), EInputActionValueType::Axis2D);
	JumpAction = NewAction(TEXT("Jump"), EInputActionValueType::Boolean);
	UseAction = NewAction(TEXT("Use"), EInputActionValueType::Boolean);
	StopAction = NewAction(TEXT("Stop"), EInputActionValueType::Boolean);
	QuitAction = NewAction(TEXT("Quit"), EInputActionValueType::Boolean);

	OnFootKeys = NewObject<UInputMappingContext>(this, TEXT("OnFootKeys"));
	SeatedKeys = NewObject<UInputMappingContext>(this, TEXT("SeatedKeys"));
	auto MapPair = [](UInputMappingContext* Keys, UInputAction* Action, FKey Plus, FKey Minus)
	{
		Keys->MapKey(Action, Plus);
		Keys->MapKey(Action, Minus).Modifiers.Add(NewObject<UInputModifierNegate>(Keys));
	};
	for (UInputMappingContext* Keys : { OnFootKeys.Get(), SeatedKeys.Get() })
	{
		MapPair(Keys, ForwardAction, EKeys::W, EKeys::S);
		MapPair(Keys, RightAction, EKeys::D, EKeys::A);
		Keys->MapKey(LookAction, EKeys::Mouse2D);
		Keys->MapKey(UseAction, EKeys::E);
		Keys->MapKey(QuitAction, EKeys::Escape);
	}
	OnFootKeys->MapKey(JumpAction, EKeys::SpaceBar);
	MapPair(SeatedKeys, UpAction, EKeys::SpaceBar, EKeys::LeftControl);
	SeatedKeys->MapKey(StopAction, EKeys::X);
}

void APlayerCrewCharacter::SetupPlayerInputComponent(UInputComponent* PlayerInputComponent)
{
	Super::SetupPlayerInputComponent(PlayerInputComponent);
	CreateInput();
	if (UEnhancedInputComponent* Input = Cast<UEnhancedInputComponent>(PlayerInputComponent))
	{
		Input->BindActionValueLambda(UseAction, ETriggerEvent::Started, [this](const FInputActionValue&) { TryUse(); });
		Input->BindActionValueLambda(StopAction, ETriggerEvent::Started, [this](const FInputActionValue&) { StopThrottle(); });
		Input->BindActionValueLambda(QuitAction, ETriggerEvent::Started, [this](const FInputActionValue&)
		{
			UKismetSystemLibrary::QuitGame(this, Cast<APlayerController>(GetController()), EQuitPreference::Quit, false);
		});
		Input->BindActionValueLambda(JumpAction, ETriggerEvent::Started, [this](const FInputActionValue&) { Jump(); });
		Input->BindActionValueLambda(JumpAction, ETriggerEvent::Completed, [this](const FInputActionValue&) { StopJumping(); });
	}
}

void APlayerCrewCharacter::PawnClientRestart()
{
	Super::PawnClientRestart();
	if (APlayerController* Player = Cast<APlayerController>(GetController()))
	{
		Player->SetInputMode(FInputModeGameOnly());
		Player->SetShowMouseCursor(false);
	}
	ShowInputForPosture();
}

void APlayerCrewCharacter::ShowInputForPosture()
{
	const APlayerController* Player = Cast<APlayerController>(GetController());
	const ULocalPlayer* Local = Player ? Player->GetLocalPlayer() : nullptr;
	UEnhancedInputLocalPlayerSubsystem* Input = Local ? Local->GetSubsystem<UEnhancedInputLocalPlayerSubsystem>() : nullptr;
	if (!Input)
	{
		return;
	}
	CreateInput();
	Input->ClearAllMappings();
	Input->AddMappingContext(bSeated ? SeatedKeys : OnFootKeys, 0);
}

void APlayerCrewCharacter::ReadHeldKeys()
{
	// Asking what is held now, instead of waiting for key-up messages, means no key can get stuck.
	const APlayerController* Player = Cast<APlayerController>(GetController());
	const UEnhancedPlayerInput* Keys = Player ? Cast<UEnhancedPlayerInput>(Player->PlayerInput) : nullptr;
	if (!Keys || !ForwardAction)
	{
		return;
	}
	const float Forward = Keys->GetActionValue(ForwardAction).Get<float>();
	const float Right = Keys->GetActionValue(RightAction).Get<float>();
	LookInput(Keys->GetActionValue(LookAction).Get<FVector2D>() * MouseDegrees);
	if (bSeated)
	{
		PilotInput(Forward, Right, Keys->GetActionValue(UpAction).Get<float>());
	}
	else
	{
		MoveInput(FVector2D(Right, Forward).GetClampedToMaxSize(1));
	}
}
