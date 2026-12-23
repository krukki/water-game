# Water Game: what to build next

Status: chosen on 23 December 2026. The owner picked **black chips** and **dive deeper**, all of section 3, and all of section 4 except the controller. **Break the glass** and the controller are not built. What was built, and where it differs from this plan, is in section 23 of the design. The names and numbers here were first guesses.

Sizes compare the ideas with each other: **small**, **medium**, **large**.

## 1. What the game lacks today

Read from the code on 23 December 2026.

| Today | Why it matters |
|---|---|
| The water stays in the pools for all 12 minutes. It rises only after the clock runs out | Water is what should make this game special, and a mission that ends in time never shows it |
| A mission is one market, then home. Chips burn out just when you have become strong | A roguelike is at its best when a strong build is put to the test |
| 13 chips. A few work together, such as Leaky Pipes and Live Wire, but nothing new appears when they do | Now that there is no limit, finding many should lead to something wild |
| A second Leaky Pipes, Live Wire or Contagion does nothing | A chip without a use feels broken |
| Salvage cannot be spent during a mission | You collect coins all the time and never decide anything with them |
| Everything at home costs 2750 salvage together | After that, salvage has no use |
| Four kinds of enemy and four guns | Fights begin to look the same |
| A boss below 40% health gets faster, and Mother Static calls more helpers, but no attack is new | The end of the fight is much like the start |
| No map, no controller, and all text is English | It is easy to get lost in a dozen halls, and the owner speaks Portuguese |

## 2. Three big features

### A. Black chips (medium)

Two chips that belong together wake up a third, much stronger one. You keep both. The game slows down for a moment, the two coins crash into each other, and the big card shows a black coin with a sound of its own.

| You have | You get | What it does |
|---|---|---|
| Leaky Pipes + Live Wire | **Power Line** | Lightning runs between your puddles and hits everyone in between |
| Ricochet + Hollow Point | **Smart Round** | A bullet that bounces turns towards the nearest head |
| Swarm Link + Overwatch | **Hive** | Your drones all fire at what you shoot |
| Contagion + Backdoor | **Plague** | A hacked enemy bursts when it dies and hacks everyone close by |
| Adrenal Pump + Hair Trigger | **Overclock** | Three quick kills slow down everything except you |
| Chain Shock + Scrap Feed | **Tesla Turret** | Your turret shocks everyone who comes near |

- Tab shows which partner a chip is waiting for
- A second copy of any chip does something: more puddles, stronger shock, a hack that spreads to two
- Eight to ten new chips, so that two missions do not end with the same set

**Ways to do it:** pairs that join by themselves *(suggested: quick, and a surprise in the middle of a fight)*, a bench where you join them *(more choice, but more walking)*, or five copies of one chip *(simple, but takes too long)*.

**Done when** each pair works, looks and sounds different, and repeated chips always do something.

### B. Dive deeper (large)

After the boss, the submarine gives you a choice: **go home** with what you have, or **dive deeper**. Below waits another market. You keep your chips, guns, Surge and health.

| Depth | What changes |
|---|---|
| 1 | The game as it is now |
| 2 | Danger starts higher, 50% more salvage, darker and greener water |
| 3 | Twice the salvage, elites from the start, two bosses |
| 4 and more | No end. How deep can you get? The depth counts for the daily dive |

- The salvage of all depths stays at risk. Dying still costs half, so half of much more
- Boss powers, creatures and allies' shares are settled at each dock, so these are never lost
- You can stop playing at the dock and go on another day. Closing the game in a market still counts as dying
- Surge may rise above 14 below the first depth

**Ways to do it:** a new mission that takes over what you carry *(suggested: each market already starts from a number, so little can break)*, or one mission that swaps its map *(no pause, but every part must learn to start again)*.

**Done when** a build can go through three depths, stopping at the dock and coming back works, and both choices are tempting.

### C. Break the glass (large, not chosen)

The sea becomes your weapon, and theirs. Big windows crack when they are shot, and then burst. Everyone close by is pulled towards the hole, and the ground floor of that hall fills until the water is over your head. Upper floors stay dry.

- Shock hits everyone in the flooded hall
- Enemies on foot are slow in the water, and slowly drown. Your helmet closes. Skimmers do not care
- Each tunnel has a **bulkhead**. Hold E to shut it: it keeps water in, or a group out
- A pump on the wall dries the hall again
- Bosses and explosions break windows too, so no place stays safe
- Square halls without windows stay dry

The owner wants water outside, with some parts of the map that may hold water (section 18 of the design). So the market starts dry, only single halls flood, and only because someone broke something.

**Ways to do it:** one water level for each hall, held by bulkheads *(suggested)*, raising the water everywhere with the clock *(cheap, but against section 18)*, or water that really flows *(too slow with 80 bodies)*.

**The risk:** the whole market shares one water level now. Enemies, the helmet, shock, swimming and the picture all read it, so all of them change. That is why this comes last of the three.

**Rule for every map:** the way to the submarine can always be opened again.

**Done when** 500 maps keep that rule, enemies find their way around shut bulkheads, and the game keeps its speed.

## 3. Smaller additions

| Idea | What it is | Size |
|---|---|---|
| **Black market** | A shady seller in one hall, who opens for a while. Three chips to choose from, healing, a gun, or a secret about the boss, paid with the salvage you carry | Small |
| **Three new enemies** | A **Welder** who heals and shields others, so you shoot them first. A **Mine Crab** that runs at you and explodes, also among its friends. An **Eel** that hunts only in water | Medium |
| **Two new guns** | A **Harpoon** that pins enemies to walls and pulls you to far places. A **Grenade Launcher**. It would break windows, but only with Break the glass. Nine new fusions come with them | Medium |
| **Bosses change halfway** | Each gets a second form with one new attack, and changes its arena: the Warden floods it, Mother Static turns off the light | Medium |
| **Heist** | A new main goal: carry a glowing core to the submarine. You can only use a pistol while you hold it, and everyone sees you | Medium |
| **Hunter** | Ring the alarm three times, and someone with a name comes only for you. Beat them for a black chip | Small |

## 4. Things to change

| Today | Change | Size |
|---|---|---|
| All text is English | Portuguese and English, chosen in the settings | Medium |
| You only see how far a goal is | **M** opens a map of the halls you have seen, with goals, the lift and the submarine | Small |
| Salvage has no use once all is bought | **Gun bench** at home: barrels, sights and colours for each gun, with the last ones expensive | Medium |
| Surge only adds damage and health | Levels 5 and 10 also change your gun in a way you can see, such as burning bullets | Small |
| Keyboard and mouse only | A controller works everywhere, also in menus. **Not chosen** | Medium |
| The result screen shows numbers | It also shows your chips, your best moment and what killed you | Small |

## 5. Order

Each step ends with a game that can be played.

1. **Black chips**, with repeated chips repaired. The quickest big change, and the later steps need strong builds
2. **Black market** and the **map**
3. **Dive deeper**
4. **New enemies** and **bosses that change halfway**, so that the deep has something new
5. Harpoon, grenade launcher, heist and hunter
6. Gun bench, Surge, result screen, and Portuguese last, when all the words are there

## 6. Not now

- **Playing with friends online.** It would be great, but it is larger than everything above together. The game has no online part yet, although a mission already keeps a list of divers instead of a single player. Better once the rest is good
- **Other cities.** The owner wants only the market
- **Chips as cards.** The owner does not want cards

## 7. The choice

A and B, in that order. C stays an idea for later.
