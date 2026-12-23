# water-game

A fast first-person roguelike shooter in a cyberpunk market of glass and metal capsules on the sea floor, where it is always night, with neon and 8-bit textures. Made with Godot 4.8.

You live in an ocean house. You take your submarine to the market: ten halls with round windows, joined by tunnels, on two floors with a lift. Finish the objective, beat the boss and get out before the glass breaks. The market is built by hand. The objective, enemies, boss and events change. The clock makes the enemies stronger. The halls are dry, apart from a few pools and a drain you can dive through, until the clock runs out and the sea comes in. Rival divers may turn up to help you or rob you.

## Play

Open `game/project.godot` in Godot 4.8 and press F5. To make a Windows program, put `windows_release_x86_64.exe` from Godot's export templates in `builds/templates/` and run `sh game/build.sh`.

| Key | Does |
|---|---|
| W A S D, mouse | Move, look and shoot |
| Right mouse button | Aim |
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
