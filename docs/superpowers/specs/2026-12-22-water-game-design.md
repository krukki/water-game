# Water Game: design

Status: draft, waiting for approval.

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
- Hired crew with different jobs. The player never picks a class
- Water that feels convincing
- Gunfights on foot with Counter-Strike's mechanics: precise, tense and quick to kill

**Not planned (proposal):** multiplayer, consoles, phones, VR, swimming outside the submarine, and a fully open ocean.

**It has failed if (proposal):**

- the submarine feels like a plane or a car instead of something heavy in water
- the crew feels like a menu bonus instead of people on board
- the gunfights feel loose, or like a different game bolted on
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

This is what gets built first. It should take a player about 25 to 35 minutes **(proposal)**.

1. **Wake up** in your small apartment. The ocean presses against the window. A company message explains the debt.
2. **Walk through one city district:** apartment, neon street, bar, company office and dock.
3. **Receive the submarine** at the dock, with a company pistol. A few targets on the dock let you learn how it shoots.
4. **Hire an engineer** at the bar, choosing one of two candidates. One is cheaper and slower; the other costs more and works faster. Starting money always covers the cheaper one.
5. **Launch and learn to pilot** on the way to the city's outer defence line.
6. **Defend the city** from three small enemy raiders. The last one latches onto your submarine, and two soldiers cut their way in through the airlock. You leave the cockpit and fight them on foot while water comes in.
7. **Hear the signal** for a few seconds after the fight. Nobody at the company will discuss it.
8. **Dock, get paid and buy one upgrade:** hull, engine or torpedoes.
9. **Repeat** a harder version of the raid to feel the upgrade working.

**Not in the first version:** more guns, buying weapons, boarding enemy submarines, planting or defusing charges, the war map, attack missions, other cities, other crew jobs, path selection and the story's turn. The systems should leave room for them.

### Done when

- The whole sequence can be played from start to finish without developer commands.
- Winning, losing and continuing from a save all work.
- It holds 60 frames per second at 1080p on a Radeon RX 7600 with a Ryzen 5 5500, using upscaling if needed.
- The owner has played it and says that both piloting and shooting feel good.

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

### Gunfights

The owner asked for Counter-Strike-style gunfights. Fighting them during boardings, and the details below, are proposals.

- **Accuracy:** shots are accurate when standing still or crouching, and poor when moving
- **Recoil:** each gun has its own pattern that can be learned
- **Damage:** a few body shots or one or two head shots kill, for you and for enemies
- **Reloading** takes time and leaves you open. Ammunition is limited
- **Movement** is heavier than Counter-Strike's: no fast strafing or jumping tricks, and water slows everyone down
- **Darkness** matters. You have a torch, and it gives you away

While a raider is attached, your engine cannot push free, so the submarine drifts slowly. This keeps the fight steady enough to aim in. Killing both soldiers makes the raider break off and wins the fight. The last raider always boards, too close and too sudden to torpedo, so nobody misses the gunfight.

Enemy soldiers enter, take cover at doors, push forward and call out. The engineer does not fight: they hide, keep fixing leaks if it is safe, and can be knocked down but not killed. Shots do not break the hull or equipment in the first version.

**Later ideas (proposal):** more guns, spending mission money on weapons before launch, and boarding enemy submarines to plant a charge.

### Losing

You fail the mission if you are killed, if the submarine is lost, or if two of the three raiders get past the defence line.

In every case you and the engineer return to the dock, by rescue pod if you were killed or the submarine is gone (you are revived at the dock), and the cost is added to your debt. You then retry the mission. Debt never ends the game, and the company always restores the submarine to working order, so the player cannot get stuck. The city is never permanently lost in the first version.

### Saving

The game saves automatically at the dock, on accepting a mission and on being paid.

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
| Enemy submarines | Patrol, detect, attack, latch on, retreat |
| Weapons | Firing, accuracy, recoil, damage, reloading |
| Soldiers | Boarding, cover, pushing forward, shooting |
| Missions | Objectives, winning, losing, payment |
| Economy | Money, debt, hiring, upgrades |
| Dialogue | Conversations and choices |
| Save | Everything that must survive closing the game |

Buoyancy, flooding, weapon damage, debt and crew job choice get automated tests. Piloting and shooting feel are tested by playing.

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
6. Pistol, soldiers and the boarding fight
7. Grey-box city, dialogue, hiring, money and upgrades
8. Full sequence joined together, with saving
9. Art, light, sound and performance

The owner plays the game at the end of steps 2, 3, 5, 6 and 8.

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
