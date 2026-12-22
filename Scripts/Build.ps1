# Compiles the game for the Unreal editor.
param([string]$Engine = "$env:USERPROFILE\Epic Games\UE_5.9")
$Root = Split-Path $PSScriptRoot
& "$Engine\Engine\Build\BatchFiles\Build.bat" WaterGameEditor Win64 Development "-Project=$Root\WaterGame.uproject" -WaitMutex
exit $LASTEXITCODE
