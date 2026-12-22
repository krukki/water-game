#pragma once

#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "GreyBoxGameMode.generated.h"

class ACrewWalker;
class ASubmarine;

/** Builds a plain test ocean, so the submarine can be tried before any art exists. */
UCLASS()
class WATERGAME_API AGreyBoxGameMode : public AGameModeBase
{
	GENERATED_BODY()

public:
	AGreyBoxGameMode();

	/** Safe to call more than once. */
	void BuildOcean();
	ASubmarine* GetSubmarine() const { return Submarine; }
	FTransform PlayerStart() const;

	virtual void StartPlay() override;
	virtual void Tick(float DeltaSeconds) override;
	virtual APawn* SpawnDefaultPawnFor_Implementation(AController* NewPlayer, AActor* StartSpot) override;

private:
	void AddBlock(const FBox& Bounds, const FLinearColor& Colour);
	void AddRocks();
	void AddPosts();
	void AddWater();

	UPROPERTY()
	TObjectPtr<ASubmarine> Submarine;
	UPROPERTY()
	TObjectPtr<ACrewWalker> Walker;

	float WalkerRest = 0;
};
