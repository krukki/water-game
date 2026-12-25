# Water Game: roguelike design

Status: approved. Section 14 holds the additions the owner made afterwards. Section 16 holds the rebuild they asked for after playing the first version. The later section wins where two differ.

This replaces the story game in `2026-12-22-water-game-design.md`, which stays on the `design/first-playable` branch. Its unfinished Unreal code is on `feature/grey-box-submarine`.

Items marked **(proposal)** were suggested by Claude and have not been individually chosen. Everything else was asked for or picked by the game's owner.

## 1. What it is

A first-person roguelike shooter in sunken cyberpunk cities, with a 3D pixel art look.

You live in an ocean house. You take your submarine to a randomly generated map, do an objective, and get out. Chips you find there make you stronger until the mission ends. Augmentations you install at home are yours forever.

**What should make it special (proposal):** the city is flooding while you are in it. Rising water changes the map, the fights and how long you dare to stay.

## 2. Goals and limits

**Asked for**

- A roguelike, not a story game
- First person, with guns
- Underwater cyberpunk world and enemies, in a 3D pixel art style. Megabonk is a reference, not a template
- A random map with structures, every time
- One main objective and extra objectives
- Upgrades found during a mission, which are not cards
- Permanent augmentations at home, with hacker, engineer and gun abilities
- An ocean house as the base
- A submarine you arrive in, with skins and no upgrades
- Fights that mix aiming yourself with things that attack on their own

**Not planned (proposal):** a written story, driving the submarine, online play in the first version, phones, consoles, and anything bought with real money.

**It has failed if (proposal):**

- two runs in a row feel the same
- standing still behind a turret is the best way to play
- you cannot tell what killed you through the pixels, darkness and effects
- going home feels like a menu instead of a place

## 3. A run

1. **Ocean house.** Install augmentations, pick a gun, choose a mission.
2. **Submarine.** Climb in at the pool. A short ride hides the loading, and the submarine docks at the dome.
3. **Explore.** Fight, find chips, and decide which extra objectives are worth it.
4. **Main objective.** It can be done at any time. The longer you wait, the stronger you and the enemies both get.
5. **Escape.** Finishing it triggers a full alarm and speeds up the water. Get back to the submarine.
6. **Home.** Bring back salvage and spend it.

A run takes about 12 to 18 minutes **(proposal)**.

**Dying** ends the run. You lose your chips and half of the salvage you were carrying. Everything at home is safe **(proposal)**.

## 4. The map (proposal)

A map is a city district under a cracked glass dome. The ocean and its neon glow are visible above.

It is made from a grid of blocks with streets between them. Each block gets a structure: tower, laboratory, market, pump station, apartments or a collapsed ruin. Structures are put together from hand-made pieces, and about half of them can be entered. Bridges, pipes and stairs join the upper levels.

Rules that every map must meet:

- The submarine dock, the main objective and every extra objective can be reached on foot
- The main objective is at least half the map away from the dock. When it has several parts, this applies to the furthest one
- There is always a way back to the dock at the highest water level
- The same map number always makes the same map, so that problems can be repeated and fixed

### Rising water

The dome is failing. Water starts at ankle height in the lowest streets and rises in steps, with a warning before each one.

- Deep water slows people down
- Low areas and their loot are lost over time, and fights move upwards
- Electricity spreads through water and hits everyone standing in it, including you
- Water never covers the way out, but it leaves fewer routes to it

## 5. Objectives (proposal)

**Main objective, one per run**

| Objective | What you do |
|---|---|
| **Blow the reactor** | Plant a charge, hold the room while it arms, then run |
| **Steal the data** | Hack three terminals in different structures while enemies try to stop you |
| **Kill the Warden** | Find and defeat a boss |

**Extra objectives, two or three per run**

| Objective | Reward | Risk |
|---|---|---|
| **Crack a vault** | Choice of strong chips | The noise calls a large group |
| **Free a prisoner** | They fight beside you | They must survive to the dock for the full reward |
| **Defuse a bomb** | Lots of salvage | It destroys the block if you fail |
| **Cut the alarm** | Nothing can ring it any more, and the cameras go dark (section 22) | Guarded by an elite |

## 6. Fighting

You aim and fire yourself. Turrets, drones and hacks work on their own.

**Guns (details are proposals)**

- Headshots matter, and each gun has a recoil pattern that you can learn
- Standing still is more accurate, but moving is still good enough to fight with. This is looser than Counter-Strike, because a crowd punishes standing still
- You carry two guns. You choose one at home, and find others in the city
- Pistol, submachine gun and shotgun to begin with

**Automatic help (proposal)**

- **Turret:** place it, and it shoots by itself until it is destroyed or runs out
- **Drone:** follows you and attacks what you attack
- **Hack:** jumps to the best target whenever it is ready. *Shock* damages and stuns. *Blind* makes an enemy miss. *Turncoat* makes one fight for you for a while

**Enemies (proposal)**

| Enemy | Behaviour |
|---|---|
| **Scrapper** | Runs at you with blades, in groups |
| **Gunner** | Keeps its distance and takes cover |
| **Skimmer** | Flying machine that ignores water and is weak to hacks |
| **Enforcer** | Slow elite with a front shield. Always drops a chip |
| **Warden** | Boss that uses the water and electricity against you |

Usual groups are 5 to 15 enemies. Large fights have 20 to 50 at once.

## 7. Chips: upgrades during a mission

Black-market chips were suggested as the alternative to cards. The owner was told they would be used unless another option was preferred.

- Pulled from elites, terminals and vaults, and slotted into your arm
- There is no limit, and two of the same chip add up (section 22), also Leaky Pipes, Live Wire and Contagion. Some pairs wake up a black chip (section 23)
- They are overclocked, so they burn out when the mission ends
- Picking one up shows it on your arm in the world, without stopping the game **(proposal)**

Chips are designed to combine. A first set **(proposal)**:

| Chip | Effect |
|---|---|
| Chain Shock | Shock jumps to two more enemies |
| Leaky Pipes | Enemies you kill leave a puddle |
| Live Wire | Your bullets shock enemies standing in water |
| Hollow Point | Headshots do much more damage |
| Hair Trigger | Fire faster, with more recoil |
| Ricochet | Missed bullets bounce once |
| Swarm Link | One more drone |
| Overwatch | Turrets fire faster at whatever you just shot |
| Scrap Feed | Kills repair your turret |
| Backdoor | Hacked enemies take more damage |
| Contagion | A hack spreads when its target dies |
| Adrenal Pump | Move faster for a few seconds after a kill |

For example, *Chain Shock*, *Leaky Pipes* and *Live Wire* together turn a crowd into a power line.

## 8. The ocean house

A small house on the edge of a deep trench: large windows, warm light inside, dark water outside. The submarine floats in a pool in the middle of the floor. The rest is a proposal.

It begins half-flooded and broken. Spending salvage pumps out and repairs rooms.

| Room | What it is for |
|---|---|
| **Submarine pool** | Choose a mission, change the skin, launch |
| **Augmentation chair** | Install permanent augmentations |
| **Gun range** | Choose your starting gun and try guns out |
| **Hacker den** | Choose your starting hack |
| **Workshop** | Choose between turret and drone |
| **Trophy wall** | Things taken from bosses |

### Augmentations

Your body is the skill tree. Augmentations cost salvage and are permanent. Details are proposals.

| Part | Abilities | Examples |
|---|---|---|
| **Eyes** | Hacker | See enemies through walls, faster hacks, a second hack |
| **Arms** | Gun | Faster reload, less recoil, a third gun |
| **Spine** | Engineer | Stronger turret, a second turret, more chips in the chests |
| **Legs** | Movement | Dash, double jump, less slowed by water |

Each part has a short path of upgrades that ends in one strong ability. Everything can be earned in time, so no choice is ever a mistake.

Augmentations give new options more than bigger numbers. Skill should still decide a run.

### Submarine skins

Skins only change how it looks. They are earned by doing things, such as beating the Warden, and are never sold.

## 9. Look and sound (proposal)

- Chunky low-poly models, small pixelated textures and a low-resolution picture enlarged sharply. The picture is drawn at 640 by 360 and shown at 1920 by 1080
- Menus and text stay at full resolution, so that they are easy to read
- Dark blue-green water with bright neon. Pink, cyan and yellow mark things that matter
- Enemies always have a glowing part, so that they stand out from the dark
- Colour is never the only sign of something important
- Settings for brightness, field of view, screen shake and mouse speed
- Muffled deep-sea ambience that becomes heavier as the water rises
- Text in English and Portuguese, chosen in the settings (section 23)

## 10. Approaches

### Engine

| Option | For | Against |
|---|---|---|
| **Godot (picked)** | Suits a pixel look, quick to change and test, small, no royalties | Walking and test tools must be rewritten |
| Unreal | Project and tools already exist | Slow to compile, large, and built for realism |

### Making random maps

| Option | For | Against |
|---|---|---|
| **A. City grid filled with hand-made pieces (proposal)** | Open streets for crowds, believable city, easy to guarantee a way through | Needs enough pieces to avoid repeating |
| B. Rooms joined by corridors | Simplest to build | Too cramped for 50 enemies, and does not feel like a city |
| C. Generated landscape | Very varied | Structures and city streets are hard to make convincing |

## 11. Technical plan (proposal)

- Godot 4.8, kept fixed, with GDScript
- The game lives in the `game/` folder of the repository
- Chips, augmentations, guns, enemies and objectives are stored as data files, so that new ones need little or no code
- 60 frames per second on a Radeon RX 7600 and Ryzen 5 5500 with 50 enemies fighting
- A map is ready in under 5 seconds
- Automated tests cover map rules, damage, chip combinations, salvage and saving. Feel is judged by playing
- 500 generated maps are checked against the rules in section 4 whenever map code changes

| Part | Responsible for |
|---|---|
| Player | Moving, looking, health |
| Guns | Firing, accuracy, recoil, reloading |
| Helpers | Turret, drone, hacks |
| Effects | Shock, water, stun, and how they combine |
| Enemies | Behaviour, groups, how many appear |
| Map | Layout, structures, reachability |
| Water | Level, warnings, slowing, conducting |
| Objectives | Main, extra, rewards, escape |
| Chips | Slots, effects, burning out |
| House | Rooms, repairs, augmentations, skins |
| Save | Salvage, augmentations, rooms, skins, settings |

**Saving:** the game saves at home and when a run ends. Closing the game during a run counts as dying, and the game says so first. A damaged save file is set aside, and the last good one is loaded.

**Public repository:** only original work, or work whose licence allows sharing, goes in. No passwords, keys or personal details.

### Carried over from the first version

Ideas: hacker abilities, learnable recoil, planting and defusing, sabotage, electricity and flooding. The layout of the walkable submarine can guide the size of rooms. The Unreal code itself cannot be used in Godot.

## 12. First playable version

A complete small loop, from home to a run and back **(proposal)**.

| Part | Included |
|---|---|
| Ocean house | Submarine pool and augmentation chair |
| Map | One district style, about 4 by 4 blocks, five structures, rising water |
| Main objectives | Blow the reactor, steal the data |
| Extra objectives | Crack a vault, defuse a bomb |
| Enemies | Scrapper, Gunner, Skimmer, Enforcer |
| Guns | Pistol, submachine gun, shotgun |
| Helpers | Turret and Shock |
| Chips | All 12, with Swarm Link giving a first drone |
| Augmentations | Two for each body part |
| Submarine skins | Three |

**Later:** the Warden, freeing prisoners, the alarm relay, Blind and Turncoat, the other house rooms, more structures, more chips and new districts.

**Done when**

- A new player can go from home to a finished run and back without help
- Winning, dying, quitting and loading a save all work
- The speed and map targets in section 11 are met
- The owner has played five runs and wants to play a sixth

### Build order

1. Godot project, walking and shooting in a grey room
2. Enemies and groups
3. Random district and rising water
4. Objectives, submarine arrival and escape
5. Turret, Shock and chips
6. Ocean house, augmentations, skins and saving
7. Look, sound and balance

The owner plays the game at the end of every step.

## 13. Choices still open

- **Name:** "Water Game" is the working title
- **First three submarine skins**

None of these hold up steps 1 and 2.

## 14. Additions

The owner asked for or picked everything here. The details, names and numbers are proposals.

### The mission timer

Every mission has a 12 minute countdown. Danger rises as it runs down.

| Time left | What changes |
|---|---|
| 12:00 to 9:00 | Small groups |
| 9:00 to 6:00 | Larger groups, first elites, water rises |
| 6:00 to 3:00 | Hunters look for you, water rises again |
| 3:00 to 0:00 | Large attacks, highest danger |
| 0:00 | The dome breaks. Water reaches its highest level and attacks do not stop. You can still escape |

### Breaches and Hot Breaches

A mission is called a **Breach**. One that other divers have already started is a **Hot Breach**, and you can join it from home.

You grow stronger inside a Breach. Kills, objectives and chests raise your **Surge**, and each level adds damage and health. Enemies grow with the clock. Both start low, so being there from the beginning matters.

| Joining rule | Why it is fair |
|---|---|
| You always start at Surge 0 with no chips | Nobody skips the build-up |
| Enemies and the boss are as strong as the clock says | Arriving late and going straight for the boss usually kills you |
| Your share is weighted by how much of the Breach you were there for | A last-minute arrival gets a small part |
| Chests opened before you came are gone | Early divers keep what they found |
| Surge grows faster for a late arrival, but never fully catches up | Joining halfway is hard, not hopeless |
| Nobody can join in the last 3 minutes | No stealing the finish |

The same rules hold for rivals who join your Breach. The board at home shows the time left, the danger and your largest possible share before you decide.

### A boss in every mission

The main objective wakes the district's boss, who must be beaten before you can leave. Each boss drops its power, which can be installed at home and used in later missions.

### Rival divers

Other divers, controlled by the game, act like players. One to three of them invade during a mission, fight the city's enemies and go for the same objective. They have names, characters and tempers.

- **Make a deal:** walk up and talk. If they accept, you finish the mission together and split the salvage between every diver. The split is even if everyone was there from the start
- **Fight:** kill them, keep everything and take a chip from each
- **Ignore them:** they may finish the work for you, or steal it
- Whether they accept depends on their temper, your reputation, and whether you have shot at them. A treacherous one may turn on you during the escape
- Some missions at home are calls for help. The rival is already there when you arrive

### Your crew

You hire crew at the ocean house. One comes with you, or two after an upgrade. They follow and fight, and each has one ability that you order them to use. A crew member who falls can be picked up. Left behind, they miss the next mission, but never die for good.

| Class | On their own | On your order |
|---|---|---|
| **Ghostwire** | Hacks nearby enemies | Turns a group against itself |
| **Breacher** | Draws attention with a shield | Throws a charge |
| **Stitcher** | Heals you slowly | Heals everyone and lifts the fallen |
| **Tinker** | Repairs your turret | Places a second turret |
| **Siren** | Slows enemies nearby | Sound lure that pulls enemies away |
| **Magpie** | Finds more salvage | Marks chips and secrets |

### People

Characters, bosses, the people at the house and the rival divers come from one data file. Stand-ins are used now, and the owner's friends replace them later. Only nicknames of people who agree to it go in.

### During a mission

- **Deals with the deep:** an idol offers a curse with a reward
- **City events:** power cut, acid rain, gang war, or a leviathan that smashes the city
- **Weapon fusion:** a bench joins your two guns into a new one
- **Possession:** control an enemy or a boss's cannon for a few seconds. Security cameras work as in section 22

### Around missions

- **Your ghost:** after a death, a cyborg copy of you carries the chips you lost
- **Daily dive:** one map each day, the same for everyone. Scores are kept on each computer, and a short code can be sent to friends
- **Aquarium:** creatures caught in the city give small bonuses, and one opens a secret district

### Co-op later

The first version is for one player. Only the player's own controls read the keyboard and mouse, the run keeps a list of divers instead of a single player, and a map depends only on its number.

## 15. Settled while building

| Topic | What was built | Why |
|---|---|---|
| Blow the reactor | Two valves must be shut before the charge can be planted | One stop was much quicker than the other objectives |
| Enemy damage | About 30% softer at the start, unchanged at the end | An automatic player with no upgrades died within a minute |
| Catching your breath | Six seconds without a hit slowly heals you to half | One early mistake should not decide a Breach |
| Models, textures, letters and sounds | All made by code | Nothing to license, and the look stays consistent |

## 16. The rebuild

The owner played the first version and asked for the changes below. They gave the look of Cruelty Squad as the example to follow. Only the style is followed: every model, texture, sound and name here is our own.

**Asked for**

- One map for now: a cyberpunk market with different levels and an elevator. It is not random and not an arena
- Rough textures and loud colours, but less pixelated than before
- Enemies that are easy to see, with more interesting models. New models for bosses and the main character
- A pump shotgun, an AK-47, a Glock and a Desert Eagle
- Better sounds, and a very fast pace
- A better display, above all for health
- A house where you see yourself sit down in the chair, with a detailed Breach board
- Life outside the house: bubbles, fish, passing submarines, moss, vines, a visible sea floor, and daylight that comes and goes

**What was built (details are proposals)**

| Topic | What was built |
|---|---|
| Market | A hand-made map with several floors, stairs, an elevator, shops and rooms. The rules for reaching everything still hold |
| Picture | Drawn at full resolution, with small rough textures on Blender models |
| Enemies | A thin bright edge around each one, in its own colour |
| Pace | Shift slides, the right mouse button aims, and kills give back health |
| Health | A living heart in a jar that reacts to how you are doing, beside a large number |
| Chair | You walk over, sit and lie back while an arm works on you. Any use key skips it |
| Breach board | A card for each Breach with a figure of its boss, danger lamps and time left |
| Sound | More than 80 sounds, and music that rises when someone is after you. It has its own slider |

Random maps (section 4) are set aside, not cancelled.

## 17. Our own look: neon night

The owner played the rebuild. It was too close to its example, too bright, too much like an arcade game, and not cyberpunk. Where this section and section 16 differ, this one holds.

**Asked for**

- A darker game, and a real cyberpunk city at night with neon that lights the place
- 8-bit textures, like the characters of Megabonk. The picture itself stays sharp
- Scenery that stays dark, so that enemies do not blend into it. The enemies themselves were liked
- A display of our own, creative with health, from the sea and from cyberpunk
- Only the market. No other maps

**Chosen by the owner from drawn options**

| Question | Choice |
|---|---|
| Neon | Pink and cyan on dark purple |
| Display | You look out of a diving helmet. The glass cracks when you are hit, and water rises inside. Later changed: see sections 18 and 24 |
| Pace | Unchanged. Only light, colours, textures and display are new |
| House | Always night, with neon inside and city lights in the dark sea |

**What was built (details are proposals)**

| Topic | What was built |
|---|---|
| Light | No sun. Each shop sign has a lamp of its own colour, floors are wet and show it again, and damp air shows the beams |
| City | Neon tubes, tall signs, holograms, and lit towers outside the dome |
| Enemies | People, guns and items have a light of their own that never touches the scenery |
| Textures | 32 dots wide with at most eight colours. Scenery loses most of its colour, people keep theirs |
| Water in the helmet | Never higher than about a third of the screen, and cracks never reach the middle, so that you can always aim. Later changed: see sections 18 and 24 |
| Power Cut | The neon dies and only red emergency lamps burn |
| Blackwater | Green, teal and red neon instead of pink and cyan |

## 18. Capsules on the sea floor

The owner played the neon version and liked the market and its light. Where this section differs from sections 16 and 17, this one holds.

**Asked for**

- Water belongs outside. The helmet does not fill when you are hurt, and the house does not flood
- No big sphere around the city
- The same market, cut into parts, with one floor fewer and more open space, inside capsules and spheres of glass and metal, always with round windows
- Some parts of the map may hold water
- More sounds of water, and none that sound like birds
- The white patches on the diver's visor, the way you sit in the augmentation chair, and the windows of the submarine put right

**Left to the builder:** a key for the helmet, or a helmet that works by itself. It works by itself. There is nothing to choose when you fall into water in a gunfight, so a key would only be a chore.

**What was built (details are proposals)**

| Topic | What was built |
|---|---|
| Market | Ten halls joined by round tunnels: docks, bazaar, reactor, food court, arcade, sink, clinic, stores, cooling and pumps. Two floors and a lift |
| Hulls | Metal with many round windows, or large panes in a metal frame. The sea, its fish and the other halls show through |
| Water | Two pools and a drain under the floor. You walk on the bottom or swim up. Everywhere else stays dry until the clock runs out and the glass breaks |
| Helmet | Closes under water with bubbles along the edge, opens in the air with drops running off. Health was the cracks in the glass and a number, and is now the bowl of section 24 |
| House | Dry, with five round windows on the sea and four in the roof. Rooms you have not repaired are sealed |
| Sounds | Water against the hull, pools, bubbles, creaking metal, whales, swimming, and everything muffled when your head is under |
| Toxic Leak | Replaces Acid Rain: pipes burst over the bazaar, and only there |
| Leviathan | Rams the hull, now that there is no dome to circle |

## 19. A market that is never the same

The owner played the capsules, liked the maps, and found the stairs a little strange. Where this section differs from earlier ones, this one holds.

**Asked for**

- More dramatic deaths, two gun slots at first with an upgrade for another, and a very fast crouch
- Goals shown as a list, whose yellow diamonds then fly to their places on the map
- The people you meet in a Dive are not those you hire. They are bots without a name: an invasion
- Picking up a chip shows a large card with the chip spinning, its icon and what it does
- Maps that are put together at random from dozens of modules and dozens of connections, with the old halls among them and new ones such as an aquarium
- Your own model and that of the invaders clearly unlike the enemies, and a way to make your character
- Guns in a chest of their own, for now only the Desert Eagle, the AK-47 and the shotgun
- Chests at random places in every module: about five places for each chest, and some modules without any
- Modules that need not be round: a square one without windows, ways up and down, a lift, an area for the boss, better stairs and more structure

**What was built (details are proposals)**

| Topic | What was built |
|---|---|
| Modules | 30 halls. Round ones with windows, and square ones without. Every market has a dock, a large square, something wet, a tower and an arena |
| Connections | 27 kinds of tunnel: glass tubes, alleys, sky bridges, stair halls, double decks and more. A sign over each says where it leads |
| Board | Five by three cells. Halls are turned and mirrored, and one to three cells stay empty |
| Chests | None, one or two for each hall, and some in tunnels, with five places each. The number of the market picks one |
| Boss | Waits in one of three arenas until you come in or hurt it, and comes for you after 45 seconds |
| Stairs | Three real steps on every tile, with light on their edges, beams at the sides and handrails |
| Structure | Beams, pipes and posts in halls without windows, and frames with numbers on the freight |
| Lifts | Two or three floors, with a call post on each |
| Toxic Leak | Falls in a different hall each time, and says which |

## 20. Solid walls and more enemies

| Topic | What was built |
|---|---|
| Walls | Walls, portals, columns, stall posts and tank glass stop you. No jump or slide gets you into a wall |
| Things | No thing, chest, weapon chest or aim stands in a wall. They move to the nearest free place that can be walked to |
| Enemies | 1.8 times as many, each weaker, for about the same difficulty. At most 80 bodies |

## 21. Murky water

The sea around the house and the market is thick. Rooms stay clear, because the fog is not in the air: each window measures the water between itself and what is behind it, and hides that by how far it is.

| Topic | What was built |
|---|---|
| Market | 5.5 metres of water hide two thirds of what is behind them. Fish and plants at the glass show, other halls do not |
| House | 9 metres, so that the plants, lamps and fish near the windows stay |
| Colour | The water colour of the district, brighter towards the surface |
| Signs, canals, holograms and tanks | Hidden behind the windows of other halls too |
| Pictures | `tests/views.tscn -- city windows` compares clear and murky water |

## 22. Chests, bars, chips, the alarm and cameras

The owner asked for all of this after playing. The numbers are proposals.

| Topic | What was built |
|---|---|
| Chests and weapon chests | One press opens them. The lid flies up with light and its own sound. A chip or gun jumps out and lands in front of you, and coins fly to you |
| Longer jobs | Hold E. A bar of 16 pieces fills with a sound that climbs. Let go, and it runs back with a sound of its own |
| Sounds | Everything that you use has a sound while you work at it and one when it is done |
| Chips | No limit. They float in light, always on a floor that you can reach |
| Labels | A small black box with a green stripe hangs over each chip, gun and idol and always faces you. A coin turns at its left. Close by, it says what the thing does |
| What you own | A row of coins at the right of the screen. Tab says what each one does |
| Alarm | Rings for 18 seconds with a siren and red light. A group comes after 2.5 seconds and another 8.5 seconds later. Rung by cameras, vaults and goals |
| Alarm post | One in every market. Holding E there stops the alarm for the rest of the Breach, also before it rings, and turns the cameras off |
| Cameras | Each one sweeps a cone of light. It rings the alarm when it has seen you within 13 metres for 1.5 seconds, or longer if you crouch |
| Against cameras | Go around, shoot the head for 4 salvage, or hold E at the box below it. Then it turns green and marks enemies within 24 metres, and marked enemies take 25% more damage |
| Guns in your hands | They hang on springs. They kick, sway with your steps, drop when you land, hang low while you run and smoke when hot. Your left hand reaches for what you use |
| Halls | Props, beams and cables end at the walls. Stairs, plants and chests have new models. Lanterns hang above your head |
| Pictures | `tests/story.tscn` shows what happens when you use things |

## 23. Black chips, deeper dives and much to fight with

The owner chose these from [the plan of 23 December](2026-12-23-next-features.md): two of its three big features, all smaller additions, and all changes except the controller. The numbers are proposals.

| Topic | What was built |
|---|---|
| Black chips | Six pairs of chips each wake up a third one. You keep both. Time slows, the two coins crash together, and a black coin shows its card. Tab and the label of a chip on the floor say what it would wake up |
| More chips | 10 new ones, so 23 in all. A second copy of any chip does something |
| Dive deeper | At the submarine you go home, dive on, or stop until another day. You keep chips, guns, Surge and health. There is no last depth |
| Depths | Each one adds 50% salvage, 6 more levels of Surge and more danger. The second starts 0.6 higher, and each after that 0.8 more. From the third on there are two bosses |
| Black market | A booth in one hall opens 70 to 130 seconds after you arrive, for 190 seconds. Three chips, healing, a gun, and a secret about the boss that makes you hit it 25% harder. The first chip fits one you own, if it can |
| Map | M shows the halls you have been in, what lies next to them, the goals, the lifts, the bench, the market and the submarine |
| New enemies | The Welder heals others and puts plates on them. The Mine Crab blows up whoever stands around it. The Eel hunts only in water |
| Hunters | The third alarm calls one of three: Red Mako, Lady Lantern or Old Nine Fingers. Each has a trick of their own and drops a black chip |
| Bosses | From half their health each has a second form, with a new name, a new attack and a changed arena. A short line says how to get away. The Owner uses all the tricks |
| Harpoon | Pins enemies to walls. Aim at a wall and shoot, and its line pulls you there |
| Grenade Launcher | Grenades roll, bounce and explode. With both guns there are nine new fusions, 15 in all |
| Heist | A fourth job: carry a glowing core to the submarine. You hold only a pistol, and enemies see you from 45 metres. The boss waits until the core is on board |
| Surge | From level 5 your bullets burn. From level 10 they are white-hot and splash onto others. The gun glows |
| Gun bench | In the shooting range at home. Four barrels, three sights and eight colours for each gun, from 60 to 2500 salvage. You see them in your hands |
| Result screen | Also shows your chips, your best moment and what killed you. The result of a daily dive can be copied for friends |
| Language | English and Portuguese, also on signs, posters and labels. The game starts in Portuguese on a Portuguese computer. A change in the settings shows at once |

**Where it differs from the plan**

- Bosses change at half their health, not at 40%
- The market sells one gun and one secret, and healing costs more each time
- Nothing breaks windows, because Break the glass was not chosen

**How it is kept in order**

- `game/core/portuguese.gd` holds every Portuguese line. A test finds any text without one, and any letter that the font does not have
- `tests/story.tscn -- screens` shows every menu. `SAY=pt` takes the pictures in Portuguese

## 24. A lighter game, video settings, the bowl and golden chests

A friend of the owner has a weak computer. The owner asked for video settings, a faster game, a better valve, a new display of health, and chests that shine. The numbers are proposals.

| Topic | What was built |
|---|---|
| Quality | Lowest, low, medium and high. Automatic picks one from the graphics card, and goes one lower after 5 slow seconds, if the graphics card is what holds the game up |
| Video menu | Quality, resolution, full screen, brightness, gamma, how large the world is drawn, details, reflections, glow, light in the air, shadows, smooth edges, V-Sync, a limit of frames per second, and a counter. Changes show at once |
| Smaller world, sharp words | The world can be drawn at 40% to 100% of the size. The display and the menus stay sharp |
| Health | A round fishbowl at the bottom left, with a fish. It is the only thing that tells your health. There is no number |
| Damage | Up to nine cracks. Water spurts out of the new ones and drips from them later, and the water level falls to your health. Near death the glass and the water turn red. Healing fills the bowl and mends the cracks |
| Helmet | Its glass no longer cracks and its light no longer changes colour. It still flashes red at a hit and closes under water |
| Valve | The wheel has a red handle and turns flat, hand over hand, with your left hand on it. It sinks as it closes, and springs back when you let go |
| Chests | Closed chests, also those with guns, stand in golden light with slow rays, glitter that rises and a pool of light on the floor. You see it from across a hall. It flashes and goes out when you open one |

**What makes it faster**

- Things that look the same are drawn together, and far things have fewer faces
- Fish move on the graphics card. Limbs, eyes and paths of enemies who are far away are worked out less often, and paths are found on another thread
- The display is only drawn again when something on it changes

**Measured** with a Ryzen 5 5500 and an RX 7600 at 1920 x 1080, in a fight, before the bowl and the golden light were added:

| | Before | After |
|---|---|---|
| Frames per second in the test build | 66 to 75 | 120 to 133 |
| Things drawn in each frame | about 1500 | about 577 |
| Faces in each frame | 1.37 million | 0.34 million |

| Quality | Time of the graphics card for one frame at double size | Video memory |
|---|---|---|
| High | 10.9 ms | 249 MB |
| Medium | 5.7 ms | 214 MB |
| Low | 3.8 ms | 174 MB |
| Lowest | 3.0 ms | 126 MB |

**How it is kept in order**

- `game/core/video.gd` holds all qualities and what belongs to them
- `tests/weight.tscn` measures how heavy the game is
- `--hands` walks through the video menu with real keys

## 25. Refined: display, light, market and fair play

The owner asked for a night of refining: better display and light, more cyberpunk and still fast, the geometry of the whole market checked, more halls and tunnels, bugs found, and small things only at the end. The fishbowl and the colours stay. The plan with every step is `docs/superpowers/plans/2026-12-25-refining.md`.

| Topic | What was built |
|---|---|
| Display | Everything around the bowl is new. One shape for all panels, rounds as an arc beside the crosshair, a crosshair for each kind of gun, arcs that show where a hit came from, abilities as cells that fill up again, surge as an arc around the bowl |
| Room to see | The flash of a gun is small, and the trail of your bullet is thin in front of your eyes. Whoever is hit close by glows only a little. A boss in front of you has no sign on its head |
| Light | Dark between the lamps, light at doors, stairs and goals. Wet floors with puddles that mirror the neon |
| Street | Adverts that move, arrows on the floor, tubes of light that fail now and then, steam and loose wires |
| Market | 36 halls and 34 kinds of tunnel, with more ways between the upper floors |
| Stairs | Every flight can be walked on every line, up and down. Nothing stands in a doorway. You duck by yourself where a round wall leans over you |
| Speed | Only what you can see is drawn. Markets are freed when you leave them |
| Fair play | Nothing hits you that you could not have seen or avoided. Several Welders heal a boss no faster than one |
| Guns | The gun you already have becomes salvage. Crates do not hold one that you have. A gun made of two is never lost by accident |
| Small things | Presses a moment too early still count, a calmer mouse while you aim, cans from vending machines, a tip on the way, colours for the crosshair |

**How it is kept in order**

- `tests/test_stairs.gd`, `test_doorways.gd`, `test_fair.gd`, `test_memory.gd`, `test_sight.gd`, `test_signs.gd`, `test_small.gd` and `test_soak.gd`
- `tests/story.tscn -- readme` takes the pictures of fights for the README
