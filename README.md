# water-game

A fast first-person roguelike shooter in a cyberpunk market of glass and metal capsules on the sea floor, where it is always night, with neon and 8-bit textures. Made with Godot 4.8.

You live in an ocean house. You take your submarine to the market, which is different every time: halls and tunnels are drawn from 30 kinds of hall and 27 kinds of tunnel, turned and mirrored, with stairs, wells, lifts and an aquarium. Finish the objective, beat the boss in its arena and get out before the glass breaks. The objective, enemies, boss and events change too. The clock makes the enemies stronger. The halls are dry, apart from the pools and wells you can dive in, until the clock runs out and the sea comes in. Invaders without a name may break into your Dive, to help you or to rob you. The crew you hire at home are other people.

You carry two guns. The Desert Eagle, the AK-47 and the shotgun lie in gun chests, and a third slot can be bought at home. You put your own diver together at the mirror.

## Play

Open `game/project.godot` in Godot 4.8 and press F5. To make a Windows program, put `windows_release_x86_64.exe` from Godot's export templates in `builds/templates/` and run `sh game/build.sh`.

| Key | Does |
|---|---|
| W A S D, mouse | Move, look and shoot |
| Right mouse button | Aim |
| Ctrl | Crouch, at once |
| Space, Shift | Jump, slide (the dash augmentation turns the slide into a dash) |
| R, 1 2 3, wheel | Reload, change gun |
| E | Use, talk, pick someone up |
| Q | Possess the enemy you aim at |
| F, G | Place a turret, use a boss power |
| C, X | Crew ability, crew follow or hold |
| Tab, Esc | See your chips, pause |

You look out of a diving helmet. Hits crack the glass and healing mends it. The helmet closes by itself when you go under water, and opens again when you come up.

## Change the people

The five divers in `PEOPLE` in `game/core/data.gd` are stand-ins. Change their names, lines, colours and tempers there.

## Check it

| Command | Checks |
|---|---|
| `sh game/check.sh` | Every rule, the house, and an automatic player that finishes whole Breaches |
| `godot --path game -- --hands` | Every screen and key, with real key presses |
| `godot --path game -- --tour 7 calm` | Takes pictures and measures the frame rate |

- [Design](docs/superpowers/specs/2026-12-22-water-game-roguelike-design.md)
- [Plan](docs/superpowers/plans/2026-12-22-roguelike-first-playable.md)

All models, textures, letters and sounds are original and made by the scripts in `tools/`. The models need Blender 5.2, the rest needs Python. An earlier story-game version, made with Unreal Engine, is kept on the `design/first-playable` and `feature/grey-box-submarine` branches.
