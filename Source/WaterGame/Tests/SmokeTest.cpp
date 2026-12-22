#include "CoreMinimal.h"
#include "Misc/AutomationTest.h"
#include "Modules/ModuleManager.h"

#if WITH_DEV_AUTOMATION_TESTS

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FSmokeModuleLoads, "WaterGame.Smoke.ModuleLoads",
	EAutomationTestFlags::EditorContext | EAutomationTestFlags::EngineFilter)

bool FSmokeModuleLoads::RunTest(const FString& Parameters)
{
	return TestTrue(TEXT("module loaded"), FModuleManager::Get().IsModuleLoaded(TEXT("WaterGame")));
}

#endif
