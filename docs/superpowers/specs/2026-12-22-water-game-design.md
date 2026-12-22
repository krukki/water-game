# Water Game: design

Status: approved by the owner on 2026-12-22. The hacker was asked for afterwards, and its details are waiting for approval.

Items marked **(proposal)** were suggested by Claude and have not been individually chosen. Everything else was asked for or picked by the game's owner.

## 1. What it is

A first-person 3D submarine game set in underwater cyberpunk cities. The mood takes after BioShock's drowned city, moved into the future: neon, implants and megacorporations.

**The tone is really murky and dark.** This was asked for directly and applies to the whole game.

Humans cannot breathe water **(proposal)**, so cities are sealed and full of air. Cities act like countries, and they are at war. You work for a company, live in one of the cities, and run your own submarine with a hired crew.

**What should make it special (proposal):** you own one submarine and know every room of it. You walk around inside it, it breaks around you, and you make it better.

## 2. Goals and limits

**Full game goals**

- A strong story with a choice of starting path
- Missions to defend your own city or attack others
- A war map showing allied and enemy cities
- A submarine you upgrade in your city
- Hired crew with different jobs, including a hacker. The player never picks a class
- Water that feels convincing
- Counter-Strike's mechanics on foot: precise gunfights, buying gear, and objectives such as planting or defusing a bomb
- Missions that last far longer than a Counter-Strike round
- Every mission is something new, so the game never becomes repetitive

**Not planned (proposal):** multiplayer, consoles, phones, VR, swimming outside the submarine, and a fully open ocean.

**It has failed if (proposal):**

- the submarine feels like a plane or a car instead of something heavy in water
- the crew feels like a menu bonus instead of people on board
- the gunfights feel loose, or like a different game bolted on
- two missions feel like the same mission in a different place
- the city is pretty but there is nothing to do in it

## 3. Story: company debt and the signal

**Setup.** The company gives you a worn-out submarine. It is yours to run, but you owe the company for it. Every mission pays off part of the debt.

**Turn.** The company orders you to attack a city that did nothing wrong. You can obey or refuse.

**Mystery.** Something in the deep is transmitting. The war is really a fight over who reaches it first. Your old submarine can hear it because of a part the company forgot was on board **(proposal)**.

**Starting paths**

| Path | Advantage | Problem |
|---|---|---|
| Corpo | Starts with more money | Starts with more debt |
| Dockrat | Cheaper crew and repairs | The company trusts you less |
| Deserter | Knows an enemy city from the inside | That city wants you back |

## 4. First playable version

This is what gets built first: two long missions that play nothing alike, with the city in between. It should take a player about 60 to 75 minutes **(proposal)**.

**In the city**

1. **Wake up** in your small apartment. The ocean presses against the window. A company message explains the debt.
2. **Walk through one city district:** apartment, neon street, bar, gear shop, company office and dock.
3. **Receive the submarine** at the dock, with a company pistol and a knife. A few targets on the dock let you learn how the guns shoot.
4. **Hire an engineer** at the bar, choosing one of two candidates. One is cheaper and slower; the other costs more and works faster. Starting money always covers the cheaper one.
5. **Buy gear** with what is left.

**Mission 1: Hold the Line (defend your city, about 20 to 25 minutes)**

6. **Launch and learn to pilot** on the way to the city's outer defence line.
7. **Fight three small enemy raiders.** The last one latches onto your submarine, and two soldiers cut their way in through the airlock.
8. **Fight them on foot** while water comes in. One heads for your reactor and plants a charge. **Defuse it** before it blows.
9. **Hear the signal** for a few seconds. Nobody at the company will discuss it.

**Back in the city:** get paid, choose how much goes to the debt, buy gear, and buy one submarine upgrade: hull, engine or torpedoes. **Hire a hacker** for the next job. The company pays the first fee, so you can always afford it.

**Mission 2: Dead Reactor (sabotage, about 25 to 30 minutes)**

10. **Sneak through a dark trench** with engine low and lights off, avoiding patrols instead of fighting them.
11. **Dock with an enemy submarine** and board it.
12. **Fight or slip through to its reactor and plant a charge.** Your hacker works its cameras, doors and lights for you.
13. **Get out while it floods**, undock and escape before it blows.
14. **Find the signal in its logs.** The enemy has been listening to it too. The first version ends here.

**Not in the first version:** the war map, attacking a city, other cities, other crew jobs, path selection, the story's turn and the other missions. The systems should leave room for them.

### Done when

- The whole sequence can be played from start to finish without developer commands.
- Winning, losing and continuing from a save all work.
- It holds 60 frames per second at 1080p on a Radeon RX 7600 with a Ryzen 5 5500, using upscaling if needed.
- The owner has played it and says that piloting and shooting feel good, and that the two missions feel different.

## 5. How it plays (proposal)

### The submarine

Four connected spaces: cockpit, corridor, engine room and airlock. You walk between them freely, including while moving.

You pilot from the cockpit seat, looking through a real window:

- Throttle, turning, and ballast to rise or sink
- Sonar, which shows contacts but also reveals you to enemies
- Headlights, which help you see but make you easier to spot
- Forward torpedoes, with limited ammunition

### Water

"Good water" here means five things:

1. **Weight:** slow to start and slow to stop.
2. **Buoyancy:** ballast and flooding both change how the submarine rises, sinks and tilts.
3. **Currents:** marked areas push the submarine.
4. **Pressure:** below its safe depth, the hull creaks, then leaks.
5. **Flooding:** each room has its own water level. Water moves through open doors, slows you down and disables equipment.

Flooding uses a water level per room with visual effects on top. It does not simulate individual splashes or waves.

### Damage and the engineer

Hits and pressure create leaks. The player or the engineer can seal them. A pump removes water while the submarine has power.

The engineer works without being told: the worst leak first, then broken equipment, then the pump. The player can give one order, "fix this first". The engineer walks to the job, so distance and water matter. The engineer follows fixed walking points inside the submarine, because Unreal's normal pathfinding is built for ground that stays still.

### The hacker

The owner asked for a crew member who hacks people, cameras and more for you. The details are proposals.

The hacker stays at a console on your submarine and talks to you by radio. You look at a target and give the order; they do the work.

| Hack | What it does |
|---|---|
| **Eyes** | Takes over a camera. You see its picture, and soldiers it sees are marked for you |
| **Doors and lights** | Opens, locks or blacks out a room |
| **Overload** | Hits a soldier's implants: blinds them, jams their gun or cuts their radio |
| **Puppet** | Makes a soldier's implants see friends as enemies for a few seconds |
| **Drown** | Opens a flood valve in a room, with anyone inside it |
| **Ghost** | Puts a fake submarine on enemy sonar |

**What keeps it fair**

- The hacker does one hack at a time, and stronger hacks take longer
- Every hack raises a **trace**. When it fills, the enemy knows where you are and their own hacker strikes back at your lights, doors or pump
- They need a link: your submarine docked or close by, or a small relay that you plant deeper inside
- If the console loses power or floods, the hacking stops

The first version has Eyes, Doors and lights, and Overload. Puppet, Drown, Ghost and the enemy hacker come later. Until then, a full trace raises the alarm.

### Missions

The owner asked for long missions that are each something new. The rules below are proposals.

- A mission lasts about 20 to 40 minutes and has several stages, such as travel, a fight, an objective and an escape
- Missions are made by hand. They are not random combinations
- Each one must bring a **new place, a new main objective and a new twist**. A mission that cannot name all three does not get made
- The balance changes from mission to mission: some are mostly piloting, some mostly gunfights, some mostly sneaking or story

Example missions for the full game:

| Mission | Main objective | Twist |
|---|---|---|
| Hold the Line | Defend your city | You are boarded and must defuse a charge |
| Dead Reactor | Sabotage an enemy reactor | You escape while it floods |
| Quiet Passenger | Smuggle someone past a blockade | They are not who they said |
| Blackout | Restore power in a dead city district | No light except your torch |
| Salvage Rights | Strip a wreck before a rival crew does | The wreck is sliding into the deep |
| Pressure Debt | Rescue a crew below safe depth | Your hull gives out as you go |
| The Order | Attack an innocent city | You can refuse |
| The Signal | Reach the source | Everyone else arrives too |

The cost of this rule is fewer missions, each taking longer to make. A full game would have around 10 to 12.

### Gunfights and movement

The owner asked for Counter-Strike-style gunfights. The details are proposals.

- **Accuracy:** shots are accurate when standing still or crouching, and poor when moving
- **Recoil:** each gun has its own pattern that can be learned
- **Damage:** a few body shots or one or two head shots kill, for you and for enemies
- **Reloading** takes time and leaves you open. Ammunition is limited
- **Running speed** is the same whatever you hold
- **The knife** is a silent close attack
- **Water** slows everyone down
- **Darkness** matters. You have a torch, and it gives you away

While a raider is attached to your submarine, your engine cannot push free, so the submarine drifts slowly. When you board an enemy submarine, both are locked together. This keeps fights steady enough to aim in. The last raider in Hold the Line always boards, so nobody misses the gunfight.

Enemy soldiers take cover at doors, push forward and call out. The engineer does not fight: they hide, keep fixing leaks if it is safe, and can be knocked down but not killed. When you board an enemy submarine, the engineer stays to look after yours. Shots do not break the hull or equipment in the first version.

### Buying gear

The owner asked for buying gear. The details are proposals.

- You buy before launching, not during a mission
- Money you spend on gear is money that does not pay off the debt
- Gear stays yours after the mission. Ammunition and single-use items are used up
- The pistol, the knife and basic ammunition are always free, so you can never be too poor to play

In the first version the shop sells a submachine gun, a shotgun, armour, a faster defuse kit and flares.

### Objectives

- **Plant:** carry a charge to the target and hold to arm it. You cannot shoot while arming
- **Defuse:** hold to disarm before time runs out. A kit makes it faster. Letting go starts it over
- **Other objectives**, such as rescue, escort, theft and repair, arrive with the missions that need them

### Losing

You fail if you are killed, if your submarine is lost, or if the mission's own objective is lost: a charge destroys your reactor, or two of the three raiders get past the defence line.

Because missions are long, you continue from the last checkpoint, with a rescue cost added to your debt. You can also give up and return to the dock. Debt never ends the game, and the company always restores the submarine to working order, so the player cannot get stuck. The city is never permanently lost in the first version.

### Saving

The game saves automatically at the dock and at a checkpoint between the stages of every mission. A checkpoint keeps your health, gear, ammunition, submarine damage and flooding.

## 6. Look and sound

The murky, dark tone is the owner's choice. How to reach it, below, is a proposal.

- The water is thick with silt. Headlights reach only a short way, and shapes appear late
- Darkness is the normal state. Neon is scarce and dirty, and it marks places that matter
- The city is damp, cramped and badly lit, with failing signs and leaking pipes
- The story stays bleak: people are tired, in debt and lying to each other
- Dark must not mean unreadable. Controls, exits, leaks and threats always have a light, a silhouette or a sound, and there is a brightness setting
- Wet metal, thick scratched glass, and small pools of warm light against a black-green ocean
- Fog and drifting particles hide distance, which also helps performance
- Hull groans, sonar and muffled sound tell the player what is wrong before the screen does
- Dialogue is text in the first version, in English, stored so that Portuguese can be added

## 7. Approaches

### Engine

| Option | For | Against |
|---|---|---|
| **Unreal Engine 5 (picked)** | Strongest lighting, fog and city visuals in first-person 3D | Large install, slower to build |
| Godot | Small and quick to work with | Much more effort to reach this look in 3D |
| Unity | Capable all-rounder | No clear advantage for this game |

Unreal was recommended for first-person 3D, and first-person 3D was picked.

### Walking inside a moving submarine

This is the riskiest technical part.

| Option | For | Against |
|---|---|---|
| **A. The submarine really moves, with custom motion and limited tilt (proposal)** | The window view is always true, and it is one consistent world | Walking and crew movement need careful work |
| B. The interior stands still somewhere hidden, and the outside view is faked | Walking is very stable | Windows, leaks and docking become complicated |
| C. Cockpit only | Easiest | Loses the crew, flooding and living-on-board feeling |

A is the plan. Tilt is limited to about 15 degrees. It gets tested first with plain grey rooms. If walking or the engineer's movement is not solid, switch to B before any art is made.

## 8. Technical plan (proposal)

- The latest stable Unreal Engine 5 release at the time of installation, with that version then kept fixed
- C++ for the systems, Blueprints for levels, effects and screens
- Mission, upgrade, crew and dialogue values stored as data, so that they can be changed without code

| Part | Responsible for |
|---|---|
| Submarine movement | Thrust, drag, buoyancy, currents, tilt |
| Hull | Health, depth limit, creating leaks |
| Flooding | Water level per room, flow through doors, pumps, added weight |
| Stations | Cockpit, sonar, lights, torpedoes, pump |
| Crew | Choosing jobs, moving, repairing, taking the priority order |
| Hacking | Targets, orders, hack time, trace, link range |
| Enemy submarines | Patrol, detect, attack, latch on, retreat |
| Weapons | Firing, accuracy, recoil, damage, reloading, knife |
| Gear shop | Buying, owned gear, single-use items |
| Soldiers | Boarding, guarding, cover, pushing forward, shooting, planting |
| Missions | Stages, checkpoints, objectives, winning, losing, payment |
| Economy | Money, debt, hiring, upgrades |
| Dialogue | Conversations and choices |
| Save | Everything that must survive closing the game |

Buoyancy, flooding, weapon damage, buying, plant and defuse timing, checkpoints, hack timing and trace, debt and crew job choice get automated tests. Piloting and shooting feel are tested by playing.

Soldiers use the same fixed walking points as the engineer. Aiming and hits are worked out relative to the submarine, so its movement does not spoil a good shot.

### The repository is public

- Art and sound bought or downloaded from stores usually cannot be shared as raw files in a public repository. Those files stay out of Git and are listed in a document instead. Anything committed must be original or have a licence that allows it.
- Large files use Git LFS, which has storage and bandwidth limits on GitHub.
- No passwords, keys or personal details go in the repository.
- The owner has not chosen a code licence yet.

## 9. Build order

1. Unreal project and repository setup
2. Grey-box submarine: move, walk inside, look out. **Decision point for A or B**
3. Water: buoyancy, currents, pressure, flooding
4. Leaks, pump and engineer
5. Sonar, torpedoes and raiders
6. Guns, knife, movement, soldiers and the boarding fight
7. Plant and defuse. Mission 1 complete, with checkpoints
8. Grey-box city, dialogue, hiring, gear shop, money and upgrades
9. Enemy submarine interior, sneaking, the hacker and Mission 2
10. Full sequence joined together
11. Art, light, sound and performance

The owner plays the game at the end of steps 2, 3, 5, 6, 7, 9 and 10. If the work proves too large, Mission 1 with the city is already a complete small game, and Mission 2 follows it.

## 10. Choices still open

Working names are used until the owner picks.

**Home city**

- Nova Abissal: Brazilian-influenced
- Meridian Deep: cold and corporate
- Lanternfall: worn, crowded, lit by old lanterns and dying neon

**Company**

- Halcyon Pelagic: friendly face, terrible contracts
- Benthic Union: calls its debtors "members"
- Orison Deepworks: almost religious about the deep

**Path used in the first version**

- Dockrat: suits the worn-out submarine and the dock setting (suggested)
- Corpo: puts the debt story up front
- Deserter: makes the raiders personal

None of these change the systems, so building can begin before they are decided.
