#include "CoreMinimal.h"
#include "Misc/AutomationTest.h"
#include "Crew/CrewWalker.h"
#include "EngineUtils.h"
#include "Game/GreyBoxGameMode.h"
#include "Submarine/Submarine.h"
#include "Tests/TestWorld.h"

#if WITH_DEV_AUTOMATION_TESTS

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FGreyBoxOceanIsReady, "WaterGame.GreyBox.OceanIsReady",
	EAutomationTestFlags::EditorContext | EAutomationTestFlags::EngineFilter)

bool FGreyBoxOceanIsReady::RunTest(const FString&)
{
	FTestWorld Test;
	AGreyBoxGameMode* Mode = Test.World->SpawnActor<AGreyBoxGameMode>();
	Mode->BuildOcean();
	Mode->BuildOcean();

	int32 Submarines = 0;
	for (TActorIterator<ASubmarine> It(Test.World); It; ++It)
	{
		++Submarines;
	}
	int32 Walkers = 0;
	for (TActorIterator<ACrewWalker> It(Test.World); It; ++It)
	{
		++Walkers;
	}
	TestEqual(TEXT("one submarine, even when built twice"), Submarines, 1);
	TestEqual(TEXT("one crew member"), Walkers, 1);

	ASubmarine* Submarine = Mode->GetSubmarine();
	TestTrue(TEXT("the player starts in the corridor"), Submarine->RoomAtWorld(Mode->PlayerStart().GetLocation()) == ESubRoom::Corridor);

	FHitResult Floor;
	TestTrue(TEXT("there is a sea floor"), Test.World->LineTraceSingleByObjectType(Floor, FVector(-300, -300, -5500), FVector(-300, -300, -7000), ECC_WorldStatic));
	TestNearlyEqual(TEXT("it is 60 m down"), Floor.Location.Z, -6000.0, 1.0);

	Submarine->Controls.Throttle = 1;
	Test.Tick(8);
	TestTrue(TEXT("there is room to set off"), Submarine->GetMotion().Velocity.Size() > 450);
	return true;
}

#endif
