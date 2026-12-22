# Roguelike first playable: plan

**Goal:** a complete loop from the ocean house to a random city and back.
**Spec:** `docs/superpowers/specs/2026-12-22-water-game-roguelike-design.md`
**Tools:** Godot 4.8, GDScript. No add-ons. Models, textures and sounds are made by code.

| Folder in `game/` | Responsible for |
|---|---|
| `core/` | Data, saving, clock, bargaining, and the numbers a build gives |
| `city/` | Layout from a number, paths, reachability, and how it is drawn |
| `run/` | Player, enemies, bosses, helpers, rivals, crew, objectives |
| `house/` | The ocean house and its stations |
| `ui/` | Mission display and menus |
| `tests/` | Rule tests and whole-mission tests, without a window |

## Rules

- Walkers move on the city's own height map instead of physics, so that 50 are cheap
- Only `run/player.gd` reads the keyboard and mouse
- Tests run with sound off
- Each step ends with all tests passing, a commit and a push to `feature/roguelike`

## Steps

- [x] 1. City, water, clock, builds, bargaining and saving, without a picture. 500 maps pass every map rule
- [x] 2. Player, guns, enemies and groups
- [x] 3. Objectives, bosses, escape, chips, turret, drone, hacks, possession, fusion, deals and events
- [x] 4. Rival divers, Hot Breaches and crew
- [x] 5. Ocean house, augmentations, skins, aquarium, ghost and daily dive
- [x] 6. Look, sound and balance, checked with pictures and measured frame rate
- [x] 7. An automatic player finishes whole missions, then the Windows build is made and started

## Look at these closely

- Dying, quitting or finishing at the same moment as the timer ends
- Taking a chip with all slots full
- A rival, crew member or boss falling while something still refers to them
- A damaged or older save file
- Water covering an objective, chip or ally
