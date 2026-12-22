#pragma once

#include "CoreMinimal.h"
#include "GameFramework/HUD.h"
#include "GreyBoxHud.generated.h"

/** Plain readouts for trying the submarine. */
UCLASS()
class WATERGAME_API AGreyBoxHud : public AHUD
{
	GENERATED_BODY()

public:
	virtual void DrawHUD() override;

private:
	double SmoothedFrame = 1.0 / 60.0;
};
