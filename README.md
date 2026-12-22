# water-game

A first-person roguelike shooter in sunken cyberpunk cities, with a 3D pixel art look. Made with Godot 4.8.

You live in an ocean house. You take your submarine to a flooded city, finish the objective, beat its boss and get out before the dome breaks. The city is different every time. The clock makes the enemies stronger and the water higher, and rival divers may turn up to help you or rob you.

## Play

Open `game/project.godot` in Godot 4.8 and press F5. To make a Windows program, put `windows_release_x86_64.exe` from Godot's export templates in `builds/templates/` and run `sh game/build.sh`.

| Key | Does |
|---|---|
| W A S D, mouse | Move, look and shoot |
| Space, Shift | Jump, dash (dash needs an augmentation) |
| R, 1 2 3, wheel | Reload, change gun |
| E | Use, talk, pick someone up |
| Q | Possess the enemy you aim at |
| F, G | Place a turret, use a boss power |
| C, X | Crew ability, crew follow or hold |
| Tab, Esc | See your chips, pause |

## Change the people

The five divers in `PEOPLE` in `game/core/data.gd` are stand-ins. Change their names, lines, colours and tempers there.

## Check it

| Command | Checks |
|---|---|
| `sh game/check.sh` | Every rule, and an automatic player that finishes three whole Breaches |
| `godot --path game -- --hands` | Every screen and key, with real key presses |
| `godot --path game -- --tour 7 calm` | Takes pictures and measures the frame rate |

- [Design](docs/superpowers/specs/2026-12-22-water-game-roguelike-design.md)
- [Plan](docs/superpowers/plans/2026-12-22-roguelike-first-playable.md)

All models, textures, letters and sounds are made by the code in this repository. An earlier story-game version, made with Unreal Engine, is kept on the `design/first-playable` and `feature/grey-box-submarine` branches.
