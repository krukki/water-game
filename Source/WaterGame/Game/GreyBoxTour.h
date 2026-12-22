#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "GreyBoxTour.generated.h"

/**
 * Plays the test ocean by pressing real keys, takes pictures, measures the frame rate and quits.
 * Start the game with -GreyBoxTour. Results go to Saved/Tour.
 */
UCLASS()
class WATERGAME_API AGreyBoxTour : public AActor
{
	GENERATED_BODY()

public:
	AGreyBoxTour();
	virtual void Tick(float DeltaSeconds) override;

protected:
	virtual void BeginPlay() override;

private:
	void Press(const FKey& Key, bool bDown);
	void Picture(const TCHAR* Name);
	void Check(const TCHAR* What, bool bPassed);
	void ShowFromOutside(bool bOutside);
	void Finish();

	struct FStep
	{
		float At;
		TFunction<void()> Do;
	};
	TArray<FStep> Steps;
	int32 NextStep = 0;
	float Clock = 0;
	TArray<float> Frames;
	TArray<FString> Report;

	UPROPERTY()
	TObjectPtr<AActor> OutsideCamera;
};
