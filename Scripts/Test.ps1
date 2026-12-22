# Runs automated tests without opening a window. Finding too few tests counts as a failure.
param(
	[string]$Filter = 'WaterGame',
	[int]$Expected = 1,
	[string]$Engine = "$env:USERPROFILE\Epic Games\UE_5.9"
)
$Root = Split-Path $PSScriptRoot
$Name = $Filter -replace '[^\w.]', '_'
$Report = "$Root\Saved\TestReport\$Name"
if (Test-Path "$Report\index.json") { Remove-Item "$Report\index.json" }
& "$Engine\Engine\Binaries\Win64\UnrealEditor-Cmd.exe" "$Root\WaterGame.uproject" "-ExecCmds=Automation RunTests $Filter;Quit" -unattended -nullrhi -nosplash -nosound -nopause "-ReportExportPath=$Report" "-abslog=$Root\Saved\Logs\Test-$Name.log" | Out-Null
if (-not (Test-Path "$Report\index.json")) { Write-Output "FAIL: no test report. See Saved\Logs\Test-$Name.log"; exit 1 }
$Result = Get-Content "$Report\index.json" -Raw | ConvertFrom-Json
foreach ($Test in $Result.tests) {
	if ($Test.state -ne 'Success') {
		Write-Output "$($Test.state): $($Test.fullTestPath)"
		$Test.entries | Where-Object { $_.event.type -eq 'Error' } | ForEach-Object { Write-Output "    $($_.event.message)" }
	}
}
$Passed = $Result.succeeded + $Result.succeededWithWarnings
Write-Output "$Filter`: $Passed passed, $($Result.failed) failed, $Expected expected"
if ($Result.failed -gt 0 -or $Passed -lt $Expected) { exit 1 }
exit 0
