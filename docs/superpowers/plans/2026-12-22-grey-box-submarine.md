# Grey-Box Submarine Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A plain grey submarine that you can walk around inside while it moves, and pilot from a seat, so the owner can judge whether it feels right before any art exists.

**Architecture:** Submarine motion is a plain C++ simulation with no engine objects, so it can be tested exactly. An actor runs it and carries the rooms; the player walks on that actor as a moving floor. Crew move along fixed points in the submarine's own space. Everything, including the test level and controls, is created in code, so this plan adds no binary files.

**Tech Stack:** Unreal Engine 5.9, C++, Enhanced Input, Unreal Automation Tests, Git LFS (set up here, used later).

**Spec:** `docs/superpowers/specs/2026-12-22-water-game-design.md`

## Where this fits

The spec is too large for one plan. Each plan below ends with something playable, and each is written after the owner has played the one before.

| Plan | Spec build steps |
|---|---|
| **1. Grey-box submarine (this one)** | 1, 2 |
| 2. Water, leaks, pump and engineer | 3, 4 |
| 3. Raiders, guns, boarding, Mission 1 | 5, 6, 7 |
| 4. City, hiring, gear shop, money | 8 |
| 5. Enemy submarine, hacker, Mission 2 | 9 |
| 6. Joining it together, art, sound, performance | 10, 11 |

## Global Constraints

- Unreal Engine 5.9, kept fixed. Installed at `C:\Users\Administrador\Epic Games\UE_5.9` (called `$UE` below)
- Repository root: `C:\Users\Administrador\water-game` (called `$ROOT` below). Work on branch `feature/grey-box-submarine`, created from `design/first-playable`
- C++ for systems. Units are centimetres, seconds and degrees
- Tilt never exceeds 15 degrees in pitch or roll
- 60 frames per second at 1080p on a Radeon RX 7600 and Ryzen 5 5500
- The repository is public: no store-bought assets, passwords, keys or personal details. Commit as `krukki` with the GitHub no-reply address already set in this clone
- Sound stays silent in this plan

**Build command:**

```powershell
& "$UE\Engine\Build\BatchFiles\Build.bat" WaterGameEditor Win64 Development "-Project=$ROOT\WaterGame.uproject" -WaitMutex
```

Passes when it ends with `Result: Succeeded`.

**Test command** (replace `<Filter>`):

```powershell
& "$UE\Engine\Binaries\Win64\UnrealEditor-Cmd.exe" "$ROOT\WaterGame.uproject" -ExecCmds="Automation RunTests <Filter>;Quit" -unattended -nullrhi -nosplash -nosound -log "-ReportExportPath=$ROOT\Saved\TestReport"
```

Passes when `Saved\TestReport\index.json` shows `"failed": 0` and `"succeeded"` equals the number of tests expected. Zero tests found counts as a failure.

## Review Focus

1. **The game freezes for a second** (loading, alt-tab): the submarine must not jump forward or throw the player out. Pinned in Task 2.
2. **The player leaves the seat while the throttle is up:** the lever stays where it was and the submarine keeps going. Pinned in Task 5.
3. **The submarine hits rock while the player is walking:** it stops, and the player stays inside. Pinned in Task 4.
4. **The player jumps while the submarine is moving or turning:** they land in the same room, not against the back wall. Pinned in Task 4.
5. **The player gets into the seat with a movement key held, or alt-tabs with one held:** no input stays stuck. Pinned in Task 5.

## File Structure

| File | Responsibility |
|---|---|
| `WaterGame.uproject`, `Config/*.ini`, `Source/*.Target.cs` | Project setup |
| `Source/WaterGame/Submarine/SubMotion.h/.cpp` | Motion simulation only |
| `Source/WaterGame/Submarine/SubLayout.h/.cpp` | Room sizes, positions and crew points |
| `Source/WaterGame/Submarine/Submarine.h/.cpp` | The actor: rooms, collision, runs the motion |
| `Source/WaterGame/Player/PlayerCrewCharacter.h/.cpp` | Walking, looking, using the seat, input |
| `Source/WaterGame/Crew/CrewPath.h/.cpp` | Finding a route between points |
| `Source/WaterGame/Crew/CrewWalker.h/.cpp` | Test crew member who walks the points |
| `Source/WaterGame/Game/GreyBoxGameMode.h/.cpp` | Builds the test ocean and starts the game |
| `Source/WaterGame/Tests/*.cpp`, `Tests/TestWorld.h` | Automated tests |

---

### Task 1: Project that builds and runs a test

**Files:**
- Create: `WaterGame.uproject`, `.gitignore`, `.gitattributes`, `Config/DefaultEngine.ini`, `Config/DefaultGame.ini`, `Config/DefaultInput.ini`, `Source/WaterGame.Target.cs`, `Source/WaterGameEditor.Target.cs`, `Source/WaterGame/WaterGame.Build.cs`, `Source/WaterGame/WaterGame.h/.cpp`
- Test: `Source/WaterGame/Tests/SmokeTest.cpp`
- Modify: `README.md`

**Interfaces:**
- Produces: module `WaterGame` with public dependencies `Core`, `CoreUObject`, `Engine`, `InputCore`, `EnhancedInput`; include paths relative to `Source/WaterGame`

- [ ] **Step 1: Confirm the engine and compiler**

Read `$UE\Engine\Build\Build.version` and `$UE\Engine\Config\Windows\Windows_SDK.json`. Expected: version 5.9. Installed on this PC: MSVC `14.44` (compiler 19.44.35229, accepted) and `14.51` (refused by 5.9), Windows SDK `10.0.22621.0` and `10.0.26100.0`. Use whichever installed pair the JSON file accepts. Reports of Visual Studio 2026 problems exist, so if the default choice fails to compile engine headers, pin MSVC `14.44.35207` through `WindowsPlatform.CompilerVersion` in both target files.

- [ ] **Step 2: Create the project files**

Enable only the `EnhancedInput` plugin. `.gitignore` covers `Binaries/`, `Intermediate/`, `Saved/`, `DerivedDataCache/`, `.vs/`, `*.sln`, `*.slnx` and `LocalAssets/`. `.gitattributes` has `* text=auto` and sends `*.uasset`, `*.umap`, `*.png`, `*.wav`, `*.fbx` to Git LFS. Default map: `/Engine/Maps/Entry`.

- [ ] **Step 3: Write a smoke test**

`WaterGame.Smoke.ModuleLoads`: `TestTrue(TEXT("module loaded"), FModuleManager::Get().IsModuleLoaded(TEXT("WaterGame")));`

- [ ] **Step 4: Build, then run the filter `WaterGame.Smoke`**

Expected: build succeeds, 1 test succeeds.

- [ ] **Step 5: Prove a failing test is reported**

Change the module name in the test to `Nope`, rebuild and run. Expected: 1 failed. Change it back and confirm it passes again.

- [ ] **Step 6: Write the build and test commands into `README.md`, then commit**

`git commit -m "Set up the Unreal project with automated tests"`

---

### Task 2: Submarine motion

**Files:**
- Create: `Source/WaterGame/Submarine/SubMotion.h/.cpp`
- Test: `Source/WaterGame/Tests/SubMotionTest.cpp`

**Interfaces:**
- Produces:

```cpp
struct FSubControls { float Throttle = 0; float Turn = 0; float BallastTarget = 0; }; // each -1..1; +1 ballast rises

struct FSubMotionParams
{
    float ThrustAccel = 100.f;     // cm/s2
    float ForwardDrag = 0.125f;    // 1/s, so top speed is 800 cm/s
    float SideDrag = 0.8f;         // 1/s
    float BallastAccel = 40.f;     // cm/s2 at full ballast
    float VerticalDrag = 0.2f;     // 1/s, so top climb is 200 cm/s
    float BallastRate = 0.25f;     // ballast change per second
    float TurnAccel = 3.f;         // deg/s2
    float TurnDrag = 0.25f;        // 1/s, so top turn is 12 deg/s
    float ReverseFactor = 0.5f;
    float MaxTilt = 15.f;          // degrees
    float ClimbPitch = 10.f;       // degrees at top climb
    float TurnRoll = 6.f;          // degrees at top turn
    float TiltResponse = 1.f;      // 1/s
};

struct FSubMotionState
{
    FVector Location = FVector::ZeroVector;
    FRotator Rotation = FRotator::ZeroRotator;
    FVector Velocity = FVector::ZeroVector; // world space
    float YawRate = 0;
    float Ballast = 0;
};

// Returns the time actually simulated.
float AdvanceSubMotion(FSubMotionState& State, const FSubControls& Controls, const FSubMotionParams& Params, float DeltaSeconds);
```

- [ ] **Step 1: Write the failing tests** (`WaterGame.SubMotion.*`)

| Test | Set-up | Assertion |
|---|---|---|
| `StartsSlowly` | full throttle, 1 s | forward speed between 80 and 100 |
| `ReachesTopSpeed` | full throttle, 60 s | speed within 2 of 800 |
| `KeepsDrifting` | from 800, no throttle, 4 s | speed between 460 and 510 |
| `ReverseIsWeaker` | throttle -1, 60 s | speed within 2 of -400 |
| `TurningSlides` | at 800, full turn, 3 s | sideways speed above 20 |
| `BallastTakesTime` | ballast target 1, 1 s | `Ballast` within 0.02 of 0.25 |
| `BallastRises` | ballast target 1, 60 s | vertical speed within 2 of 200 |
| `TiltIsLimited` | all controls at 1, `ClimbPitch` and `TurnRoll` both 90, 60 s | pitch and roll never beyond 15 |
| `SameAtAnyFrameRate` | 20 s of full throttle and turn at 30, 60 and 144 steps per second | final locations within 25 cm |
| `FreezeDoesNotJump` | at 800, one call of 5 s | returns at most 0.1, moves at most 81 cm |
| `BadControlsAreClamped` | throttle 5, 60 s | speed within 2 of 800 |
| `ZeroTimeChangesNothing` | one call of 0 s | returns 0, state unchanged |

- [ ] **Step 2: Build.** Expected: fails because `SubMotion.h` does not exist.

- [ ] **Step 3: Implement `AdvanceSubMotion`**

Clamp the time to 0.1 s and the controls to -1..1. Divide the time into equal steps no longer than 1/120 s. In each step, work out drag in the submarine's yaw-only frame (forward, side, up) so turning makes it slide, then add thrust and ballast. Pitch and roll follow climb speed and turn rate; they are for feel and do not steer.

- [ ] **Step 4: Build and run `WaterGame.SubMotion`.** Expected: 12 succeed.

- [ ] **Step 5: Commit** `git commit -m "Add heavy submarine motion"`

---

### Task 3: Submarine you can stand in

**Files:**
- Create: `Source/WaterGame/Submarine/SubLayout.h/.cpp`, `Source/WaterGame/Submarine/Submarine.h/.cpp`, `Source/WaterGame/Tests/TestWorld.h`
- Test: `Source/WaterGame/Tests/SubmarineTest.cpp`

**Interfaces:**
- Consumes: Task 2 types
- Produces:

```cpp
enum class ESubRoom : uint8 { None, Cockpit, Corridor, EngineRoom, Airlock };

namespace SubLayout
{
    FBox RoomBounds(ESubRoom Room);               // submarine space
    ESubRoom RoomAt(const FVector& LocalPoint);   // None when outside every room
    FVector SeatPoint();                          // (780, 0, 0)
}

class ASubmarine : public AActor
{
public:
    FSubControls Controls;
    const FSubMotionState& GetMotion() const;
    void ResetMotion(const FVector& Location, float Yaw);
    ESubRoom RoomAtWorld(const FVector& WorldPoint) const;
};

// Tests/TestWorld.h: a temporary game world. Destroyed with the object.
class FTestWorld { public: UWorld* World; void Tick(float Seconds, float Step = 1.f / 60.f); };
```

**Room sizes** (submarine space, floor at Z 0, ceiling at Z 240, +X is forward):

| Room | X | Y |
|---|---|---|
| Engine room | -900 to -300 | -200 to 200 |
| Corridor | -300 to 400 | -100 to 100 |
| Airlock | -100 to 200 | 100 to 400 |
| Cockpit | 400 to 900 | -200 to 200 |

Doorways are 120 wide and 200 high, centred on the room they lead to (the airlock door is at X 50). The cockpit's front wall has a window opening 300 wide and 140 high, with its bottom edge at Z 70. An invisible block fills the opening so nobody can leave through it.

- [ ] **Step 1: Write the failing tests** (`WaterGame.Submarine.*`)

| Test | Assertion |
|---|---|
| `RoomsAreFound` | the centre of every room returns that room; `(0, 0, 500)` returns `None` |
| `DoorwaysAreOpen` | a capsule of radius 34 and half-height 88 sweeps from the corridor centre to each other room's centre without a hit |
| `NoWayOut` | the same capsule, swept from each room's centre in 16 flat directions for 3000 cm, always hits something |
| `ActorFollowsMotion` | full throttle for 5 s: actor transform equals `GetMotion()` within 0.1 |
| `StopsAtRock` | a block 1500 cm ahead, full throttle for 20 s: the hull never enters the block, and speed ends below 5 |

- [ ] **Step 2: Build.** Expected: fails because `Submarine.h` does not exist.

- [ ] **Step 3: Implement the layout and the actor**

Rooms are made from the engine's basic cube. The root is a hull box that blocks world objects and ignores pawns; walls and floors block pawns and ignore the world. The actor ticks before character movement and moves with a sweep. On a hit, it removes the speed going into the surface and copies the real location back into the motion state.

- [ ] **Step 4: Build and run `WaterGame.Submarine`.** Expected: 5 succeed.

- [ ] **Step 5: Commit** `git commit -m "Add grey-box submarine with four rooms"`

---

### Task 4: Walk inside while it moves

**Files:**
- Create: `Source/WaterGame/Player/PlayerCrewCharacter.h/.cpp`
- Test: `Source/WaterGame/Tests/WalkingTest.cpp`

**Interfaces:**
- Consumes: `ASubmarine`, `SubLayout`, `FTestWorld`
- Produces:

```cpp
class APlayerCrewCharacter : public ACharacter
{
public:
    void MoveInput(const FVector2D& Axis);  // X right, Y forward
    void LookInput(const FVector2D& Axis);
    ASubmarine* FindSubmarineUnderfoot() const;
};
```

Walk speed is 400 cm/s and jump speed is 350 cm/s. The capsule has radius 34 and half-height 88. The camera sits 70 above the capsule centre, with a 90 degree field of view.

- [ ] **Step 1: Write the failing tests** (`WaterGame.Walking.*`)

"The course" is 60 s of full throttle: 20 s turning fully left while rising, 20 s turning fully right while sinking, 20 s straight. Positions are measured in the submarine's space.

| Test | Assertion |
|---|---|
| `StandingStaysPut` | standing in the corridor for the course: ends within 2 cm of the start |
| `WalkTheRooms` | walking cockpit, corridor, airlock, corridor, engine room during the course: every room is visited, and the player is never in `None` |
| `JumpLandsInPlace` | jumping at top speed during a full turn: lands within 15 cm of the take-off point |
| `CrashKeepsPlayerInside` | walking forward as the submarine hits rock at top speed: room is never `None` |
| `LookTurnsWithSubmarine` | the submarine turns 90 degrees: the view turns 90 degrees, within 1 |
| `FreezeKeepsPlayerInside` | one 1-second tick at top speed: same room before and after |

- [ ] **Step 2: Build.** Expected: fails because `PlayerCrewCharacter.h` does not exist.

- [ ] **Step 3: Implement the character**

Use Unreal's own moving-floor support in `UCharacterMovementComponent`, and keep the submarine's speed when jumping. Work in the submarine's space while airborne if the built-in support misses the 15 cm limit. The character stays upright; only the camera leans, by half of the submarine's tilt.

- [ ] **Step 4: Build and run `WaterGame.Walking`.** Expected: 6 succeed.

If the limits cannot be met after a genuine attempt, do not loosen them. Record the measured numbers and go to the decision in Task 7.

- [ ] **Step 5: Commit** `git commit -m "Walk inside the moving submarine"`

---

### Task 5: Pilot from the seat

**Files:**
- Modify: `Source/WaterGame/Player/PlayerCrewCharacter.h/.cpp`
- Test: `Source/WaterGame/Tests/PilotingTest.cpp`

**Interfaces:**
- Consumes: `ASubmarine::Controls`, `SubLayout::SeatPoint()`
- Produces on `APlayerCrewCharacter`:

```cpp
bool TryUse();                  // sits down or stands up; false if nothing is in reach
bool IsSeated() const;
void PilotInput(float ThrottleChange, float Turn, float BallastChange);
void ReleaseAllInput();
```

**Controls:** mouse looks. On foot, WASD walks, Space jumps and E uses. In the seat, W and S move the throttle lever, A and D turn, Space and Left Ctrl raise and lower the ballast target, X sets the throttle to zero, and E stands up. The levers move at 0.5 per second and stay where they are left. Turning returns to zero when released.

- [ ] **Step 1: Write the failing tests** (`WaterGame.Piloting.*`)

| Test | Assertion |
|---|---|
| `SitNeedsReach` | `TryUse()` is false from the engine room, and true within 150 cm of the seat |
| `SeatedPlayerDoesNotWalk` | seated, `MoveInput` forward for 1 s: stays within 1 cm of the seat |
| `LeverStaysWhenLeaving` | throttle at 0.5, stand up, 5 s: throttle is still 0.5 and the submarine is moving |
| `TurnStopsWhenLeaving` | full turn, then stand up: `Controls.Turn` is 0 |
| `HeldKeyDoesNotStick` | walking forward, sit, release the key, stand up: does not move in 1 s |
| `LosingFocusClearsInput` | full turn, then `ReleaseAllInput()`: `Turn` is 0 and the throttle is unchanged |
| `StandUpInsideRoom` | after standing up, the room is `Cockpit` |

- [ ] **Step 2: Build.** Expected: fails because `TryUse` does not exist.

- [ ] **Step 3: Implement the seat and input**

Create the Enhanced Input actions and two mapping contexts (on foot, seated) in code. Call `ReleaseAllInput()` when the game window loses focus.

- [ ] **Step 4: Build and run `WaterGame.Piloting`.** Expected: 7 succeed.

- [ ] **Step 5: Commit** `git commit -m "Pilot the submarine from the cockpit seat"`

---

### Task 6: Crew member who walks fixed points

**Files:**
- Create: `Source/WaterGame/Crew/CrewPath.h/.cpp`, `Source/WaterGame/Crew/CrewWalker.h/.cpp`
- Modify: `Source/WaterGame/Submarine/SubLayout.h/.cpp`
- Test: `Source/WaterGame/Tests/CrewTest.cpp`

**Interfaces:**
- Consumes: `ASubmarine`, `SubLayout`
- Produces:

```cpp
struct FCrewPath
{
    TArray<FVector> Points;             // submarine space
    TArray<TPair<int32, int32>> Links;  // both directions
    TArray<int32> FindRoute(int32 From, int32 To) const; // includes both ends; empty if there is none
};
namespace SubLayout { const FCrewPath& CrewPoints(); int32 CrewPointIn(ESubRoom Room); }

class ACrewWalker : public AActor
{
public:
    void Board(ASubmarine* Submarine, ESubRoom StartRoom);
    bool GoTo(ESubRoom Room);
    bool HasArrived() const;
};
```

- [ ] **Step 1: Write the failing tests** (`WaterGame.Crew.*`)

| Test | Assertion |
|---|---|
| `EveryRoomConnects` | a route exists between every pair of rooms |
| `ShortestRoute` | with points 0-1-2-3 linked in a row plus a 0-3 link, 0 to 3 returns `[0, 3]` |
| `NoRouteIsEmpty` | an unlinked point returns an empty array |
| `RoutesMissWalls` | the player-sized capsule sweeps along every link without a hit |
| `ArrivesWhileMoving` | during Task 4's course, visits all four rooms, ending within 15 cm of each point |
| `ChangesMind` | `GoTo(EngineRoom)`, then `GoTo(Cockpit)` half-way: arrives in the cockpit without leaving the links |

- [ ] **Step 2: Build.** Expected: fails because `CrewPath.h` does not exist.

- [ ] **Step 3: Implement the route finding and the walker**

The walker is attached to the submarine and moves in its space at 250 cm/s, so the submarine's motion cannot push it off course. It is a grey capsule for now. It waits if the player is within 60 cm ahead of it.

- [ ] **Step 4: Build and run `WaterGame.Crew`.** Expected: 6 succeed.

- [ ] **Step 5: Commit** `git commit -m "Add crew movement along fixed points"`

---

### Task 7: Play it and decide

**Files:**
- Create: `Source/WaterGame/Game/GreyBoxGameMode.h/.cpp`, `docs/decisions/2026-12-walking-inside-submarine.md`
- Modify: `Config/DefaultEngine.ini`, `README.md`

**Interfaces:**
- Consumes: everything above
- Produces: `AGreyBoxGameMode`, the default game mode

- [ ] **Step 1: Build the test ocean in code**

Dark green-black fog with about 25 m of visibility. A sea floor 60 m down. A 500 m square with rock blocks and thin posts every 10 m, so that movement can be judged. One lamp in each room, and two headlights on the hull. The player starts in the corridor, and the crew walker visits random rooms. Small text shows speed, depth, throttle, ballast and frame rate. Escape closes the game.

- [ ] **Step 2: Run every test with the filter `WaterGame`**

Expected: 37 succeed (1 + 12 + 5 + 6 + 7 + 6).

- [ ] **Step 3: Launch and check it by eye**

```powershell
& "$UE\Engine\Binaries\Win64\UnrealEditor.exe" "$ROOT\WaterGame.uproject" -game -windowed -ResX=1920 -ResY=1080 -nosound
```

Pilot for two minutes, leave the seat while moving, walk through every room, jump, and hit a rock. Expected: no shaking, no falling out, and at least 60 frames per second. Take screenshots of the cockpit, the corridor and the view outside.

- [ ] **Step 4: The owner plays it**

Ask three things: does the submarine feel heavy, does walking feel solid while it moves, and does anything make you feel sick?

- [ ] **Step 5: Record the decision**

Keep approach A (the submarine really moves) if every Walking and Crew test passes and the owner says walking feels solid. Otherwise, choose approach B (still interior, faked outside view), and plan 2 begins with that change. Write the choice, the measured numbers and the owner's words in the decision file.

- [ ] **Step 6: Commit** `git commit -m "Add playable grey-box ocean and record the movement decision"`
