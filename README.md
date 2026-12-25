# Water Game

**Sunken cities. Bad chips. One submarine.**

A fast first-person roguelike shooter in a neon market of glass and metal on the sea floor, where it is always night. Made with Godot 4.8.

![The Warden and other enemies in a neon hall, seen through the diving helmet](docs/pictures/warden.jpg)

You live in an ocean house. You take your submarine to the market, finish the objective, beat the boss in its arena, and get out before the glass breaks and the sea comes in. You have twelve minutes, and every one of them makes the enemies stronger. Then you choose: go home rich, or dive deeper with everything you carry.

| | |
|---|---|
| ![The ocean house, with the submarine in its pool](docs/pictures/house.jpg) | ![The submarine on its way to the market](docs/pictures/ride.jpg) |
| ![The boss Anchor in a hall of the market](docs/pictures/anchor.jpg) | ![A gunfight in the food court](docs/pictures/shooting.jpg) |
| ![The black market and its seller](docs/pictures/market.jpg) | ![A Welder, a Mine Crab and a Scrapper at a food stall](docs/pictures/enemies.jpg) |

## What is in it

- **A market that is never the same.** It is put together from 36 kinds of hall and 34 kinds of tunnel, turned and mirrored, with stairs, wells, lifts and an aquarium.
- **Four jobs.** Blow the reactor, steal the data, hunt the boss, or carry a glowing core home while everyone sees you. On the way you can crack a vault, defuse a bomb, free a prisoner or cut the alarm.
- **Cameras and a real alarm.** A camera that sees you for too long rings the alarm, and so do vaults and goals. Then groups of enemies come. Sneak past a camera, shoot it, or take it over so that it marks enemies for you. The alarm post stops it all. Ring it three times, and a hunter comes only for you.
- **Deeper dives.** Below each market waits another one: more salvage, more danger, and from the third on two bosses. There is no last one.
- **Black chips.** Two chips that belong together wake up a third, much stronger one: lightning between your puddles, bullets that look for heads, time that slows down.
- **A black market.** A shady seller opens a booth for a while and takes the salvage you carry.
- **Bosses with powers worth stealing.** The Warden, Mother Static, Anchor and Kingfisher each fight in their own way. At half their health they change, and so does the arena. You can take what they do home with you.
- **Guns, hacks and chips.** You carry two guns, and a third slot can be bought at home. The Desert Eagle, the AK-47, the shotgun, the harpoon and the grenade launcher lie in gun chests. Any two can become one of 15 fusions. Possess your enemies, place turrets, and put chips together into a build. There is no limit to the chips.
- **Other divers.** Invaders without a name may break into your Dive, to help you or to rob you. Make a deal or fight them for it.
- **Nights that go wrong.** Power cuts, toxic leaks, gang wars, and something huge that rams the capsules.
- **A home that grows.** Hire a crew, open new rooms, keep sea creatures, put barrels, sights and colours on your guns, and put your own diver together at the mirror.
- **Neon that lives.** Wet floors mirror the lights, adverts move on the hulls, steam rises from the grates, and now and then a tube fails. A vending machine sells you a can for a little salvage, if it does not keep your money.
- **English and Portuguese.** Choose in the settings.
- **Made to run on weak computers too.** The video settings have the resolution, gamma, brightness, four qualities and a limit for the frames per second. The automatic quality fits your computer, and turns itself down when the game runs slowly.

You look out of a diving helmet. Your health is a round fishbowl, and there is no number: each hit cracks its glass, the water runs out, and healing mends it. Closed chests shine in gold, so you see them from afar. The halls are dry, apart from the pools and wells you can dive in, until the clock runs out. The helmet closes by itself when you go under water, and opens again when you come up.

## Play

**[Download WaterGame.exe](https://github.com/krukki/water-game/releases/latest/download/WaterGame.exe)** for 64-bit Windows and start it. There is nothing to install. If it runs slowly, choose *Settings*, *Video*, *Quality: Lowest*. Windows may warn you, because the game is not signed: choose *More info*, then *Run anyway*.

To run it from the source, open `game/project.godot` in Godot 4.8 and press F5. To make a Windows program, put `windows_release_x86_64.exe` from Godot's export templates in `builds/templates/` and run `sh game/build.sh`.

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
| Tab, M, Esc | See your chips, open the map, pause |

## Change the people

The five divers in `PEOPLE` in `game/core/data.gd` are stand-ins. Change their names, lines, colours and tempers there.

## Check it

| Command | Checks |
|---|---|
| `sh game/check.sh` | Every rule, the house, and an automatic player that finishes whole Breaches |
| `godot --path game -- --hands` | Every screen and key, with real key presses. Needs a window |
| `godot --path game -- --tour 7 calm` | Takes pictures and measures the frame rate |
| `godot --path game res://tests/weight.tscn -- high lowest` | Measures how heavy each quality is |
| `godot --path game res://tests/story.tscn -- chest market second screens` | Pictures of things, fights and menus |

- [Design](docs/superpowers/specs/2026-12-22-water-game-roguelike-design.md)
- [Plan](docs/superpowers/plans/2026-12-22-roguelike-first-playable.md)
- [What came next](docs/superpowers/specs/2026-12-23-next-features.md)

All models, textures, letters and sounds are original and made by the scripts in `tools/`. The models need Blender 5.2, the rest needs Python. An earlier story-game version, made with Unreal Engine, is kept on the `design/first-playable` and `feature/grey-box-submarine` branches.
