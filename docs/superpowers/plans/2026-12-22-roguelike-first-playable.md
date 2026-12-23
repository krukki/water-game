# Roguelike first playable: plan

**Goal:** a complete loop from the ocean house to the market and back.
**Spec:** `docs/superpowers/specs/2026-12-22-water-game-roguelike-design.md`
**Tools:** Godot 4.8, GDScript. No add-ons. Models come from Blender scripts, textures and sounds from Python scripts, all in `tools/`.

| Folder in `game/` | Responsible for |
|---|---|
| `core/` | Data, saving, clock, bargaining, and the numbers a build gives |
| `city/` | The market, paths, reachability, and how it is drawn |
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

## Rebuild after the owner played it

Section 16 of the design says what was asked for.

- [x] 8. The market, with floors and an elevator
- [x] 9. New figures, bosses and main character
- [x] 10. Four guns, health display and faster pace
- [x] 11. New sounds and music
- [x] 12. Ocean house, chair, Breach board, sea and daylight
- [x] 13. Outlines, readable text, every check again, and a new Windows build

## Our own look

Section 17 of the design says what was asked for.

- [x] 14. Night, neon that lights the street, and enemies with a light of their own
- [x] 15. 8-bit textures
- [x] 16. The helmet display
- [x] 17. The house, title and ride at night, menus in the new style, every check again, and a new Windows build

## Capsules on the sea floor

Section 18 of the design says what was asked for.

- [x] 18. The market in ten halls of glass and metal, on two floors, with round windows and no sphere
- [x] 19. A dry helmet that closes by itself under water, and pools and a drain to dive in
- [x] 20. The visor, the chair and the windows of the submarine
- [x] 21. A dry house with round windows
- [x] 22. Sounds of water instead of birds
- [x] 23. Every picture looked at, every check again, and a new Windows build

## A market that is never the same

Section 19 of the design says what was asked for.

- [x] 24. Crouching, two gun slots with a third for sale, and goals that fly from a list to their places
- [x] 25. Dramatic deaths
- [x] 26. Invaders without a name, apart from the crew you hire
- [x] 27. Your own diver: a new model, and a mirror to change it
- [x] 28. A large card with a spinning chip for whatever you pick up
- [x] 29. Gun chests, with three guns
- [x] 30. Halls and tunnels that a number puts together, with five places for every chest
- [x] 31. Halls without windows, wells, lifts, an aquarium, arenas, and better stairs
- [x] 32. Every hall and tunnel looked at, every check again, and a new Windows build

## Look at these closely

- Dying, quitting or finishing at the same moment as the timer ends
- Taking a chip with all slots full
- A rival, crew member or boss falling while something still refers to them
- A damaged or older save file
- Water covering an objective, chip or ally
