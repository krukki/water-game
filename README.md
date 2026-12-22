# water-game

An underwater cyberpunk submarine game, made with Unreal Engine 5.9.

- [Design](docs/superpowers/specs/2026-12-22-water-game-design.md)
- [Build plans](docs/superpowers/plans)

## Working on it

You need Unreal Engine 5.9, and Visual Studio with the "Game development with C++" workload and the MSVC 14.44 or 14.50 tools.

Compile:

```powershell
powershell -ExecutionPolicy Bypass -File Scripts\Build.ps1
```

Run the tests, saying how many should pass:

```powershell
powershell -ExecutionPolicy Bypass -File Scripts\Test.ps1 -Filter WaterGame.Smoke -Expected 1
```

Both scripts look for Unreal in `Epic Games\UE_5.9` in your user folder. If yours is somewhere else, add `-Engine "D:\Path\UE_5.9"`.
