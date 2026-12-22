# Compiles, then runs tests only if that worked.
param([string]$Filter = 'WaterGame', [int]$Expected = 1, [string]$Engine = "$env:USERPROFILE\Epic Games\UE_5.9")
$Build = & "$PSScriptRoot\Build.ps1" -Engine $Engine
if ($LASTEXITCODE -ne 0) {
	$Build | Select-String -Pattern 'error|warning C|Unable to build|Result:' | Select-Object -First 25 | ForEach-Object { Write-Output $_.Line }
	exit 1
}
Write-Output 'Compiled.'
& "$PSScriptRoot\Test.ps1" -Filter $Filter -Expected $Expected -Engine $Engine
exit $LASTEXITCODE
