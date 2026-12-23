# Water Game

**Sunken cities. Bad chips. One submarine.**

A fast first-person roguelike shooter in a neon market of glass and metal on the sea floor, where it is always night. Made with Godot 4.8.

![The Warden and other enemies in a neon hall, seen through the diving helmet](docs/pictures/warden.jpg)

You live in an ocean house. You take your submarine to the market, finish the objective, beat the boss in its arena, and get out before the glass breaks and the sea comes in. You have twelve minutes, and every one of them makes the enemies stronger.

| | |
|---|---|
| ![The ocean house, with the submarine in its pool](docs/pictures/house.jpg) | ![The submarine on its way to the market](docs/pictures/ride.jpg) |
| ![The boss Anchor in a hall of the market](docs/pictures/anchor.jpg) | ![A gunfight on a metal grate](docs/pictures/shooting.jpg) |

## What is in it

- **A market that is never the same.** It is put together from 30 kinds of hall and 27 kinds of tunnel, turned and mirrored, with stairs, wells, lifts and an aquarium.
- **Three jobs.** Blow the reactor, steal the data or hunt the boss. On the way you can crack a vault, defuse a bomb, free a prisoner or cut the alarm.
- **Cameras and a real alarm.** A camera that sees you for too long rings the alarm, and so do vaults and goals. Then groups of enemies come. Sneak past a camera, shoot it, or take it over so that it marks enemies for you. The alarm post stops it all.
- **Bosses with powers worth stealing.** The Warden, Mother Static, Anchor and Kingfisher each fight in their own way, and you can take what they do home with you.
- **Guns, hacks and chips.** You carry two guns, and a third slot can be bought at home. The Desert Eagle, the AK-47 and the shotgun lie in gun chests. Possess your enemies, place turrets, and put chips together into a build. There is no limit to the chips.
- **Other divers.** Invaders without a name may break into your Dive, to help you or to rob you. Make a deal or fight them for it.
- **Nights that go wrong.** Power cuts, toxic leaks, gang wars, and something huge that rams the capsules.
- **A home that grows.** Hire a crew, open new rooms, keep sea creatures, and put your own diver together at the mirror.

You look out of a diving helmet. Hits crack the glass and healing mends it. The halls are dry, apart from the pools and wells you can dive in, until the clock runs out. The helmet closes by itself when you go under water, and opens again when you come up.

## Play

Open `game/project.godot` in Godot 4.8 and press F5. To make a Windows program, put `windows_release_x86_64.exe` from Godot's export templates in `builds/templates/` and run `sh game/build.sh`.

| Key | Does |
|---|---|
| W A S D, mouse | Move, look and shoot |
| Right mouse button | Aim |
| Ctrl | Crouch, at once |
| Space, Shift | Jump, slide (the dash augmentation turns the slide into a dash) |
| R, 1 2 3, wheel | Reload, change gun |
| E | Open, take, talk. Hold it for longer jobs, and to pick someone up |
| Q | Possess the enemy you aim at |
| F, G | Place a turret, use a boss power |
| C, X | Crew ability, crew follow or hold |
| Tab, Esc | See your chips, pause |

## Change the people

The five divers in `PEOPLE` in `game/core/data.gd` are stand-ins. Change their names, lines, colours and tempers there.

## Check it

| Command | Checks |
|---|---|
| `sh game/check.sh` | Every rule, the house, and an automatic player that finishes whole Breaches |
| `godot --path game -- --hands` | Every screen and key, with real key presses |
| `godot --path game -- --tour 7 calm` | Takes pictures and measures the frame rate |
| `godot --path game res://tests/story.tscn -- chest crate alarm camera` | Pictures of what happens when you use things |

- [Design](docs/superpowers/specs/2026-12-22-water-game-roguelike-design.md)
- [Plan](docs/superpowers/plans/2026-12-22-roguelike-first-playable.md)

All models, textures, letters and sounds are original and made by the scripts in `tools/`. The models need Blender 5.2, the rest needs Python. An earlier story-game version, made with Unreal Engine, is kept on the `design/first-playable` and `feature/grey-box-submarine` branches.
