class_name Data
## Everything in the game that is content instead of code. Add new things here.
## "mods" are added to the numbers in Build.BASE.

const GUNS := {
	"glock": {name = "Glock", damage = 25.0, rate = 8.0, magazine = 17, reload = 0.85, pellets = 1, spread = 0.7, kick = 0.75, range = 70.0, automatic = false},
	"deagle": {name = "Desert Eagle", damage = 78.0, rate = 2.9, magazine = 7, reload = 1.1, pellets = 1, spread = 0.35, kick = 3.4, range = 110.0, automatic = false},
	"shotgun": {name = "Pump Shotgun", damage = 13.0, rate = 1.35, magazine = 7, reload = 1.6, pellets = 10, spread = 4.6, kick = 3.8, range = 28.0, automatic = false},
	"ak47": {name = "AK-47", damage = 25.0, rate = 10.0, magazine = 30, reload = 1.4, pellets = 1, spread = 1.3, kick = 0.95, range = 85.0, automatic = true},
}

## What lies in the weapon chests.
const CRATE_GUNS := ["deagle", "ak47", "shotgun"]

## Two guns make a new one. Keys are both gun names in alphabetical order.
const FUSIONS := {
	"ak47+deagle": {name = "Needle Storm", quirk = "chain", about = "Hits jump to a second enemy"},
	"ak47+glock": {name = "Pinball", quirk = "bounce", about = "Bullets bounce off walls"},
	"ak47+shotgun": {name = "Meat Grinder", quirk = "explode", about = "Kills explode"},
	"deagle+glock": {name = "Judge", quirk = "hack", about = "Every hit may hack the target"},
	"deagle+shotgun": {name = "Leviathan's Tooth", quirk = "pierce", about = "Each pellet goes through everyone"},
	"glock+shotgun": {name = "Tin Nursery", quirk = "turretlet", about = "Shots grow tiny turrets"},
}

const CHIPS := {
	"chain_shock": {name = "Chain Shock", about = "Shock jumps to two more enemies", mods = {shock_jumps = 2}},
	"leaky_pipes": {name = "Leaky Pipes", about = "Kills leave a puddle that conducts", mods = {puddles = 1}},
	"live_wire": {name = "Live Wire", about = "Bullets shock enemies standing in water", mods = {live_wire = 1}},
	"hollow_point": {name = "Hollow Point", about = "Headshots hit much harder", mods = {headshot = 1.2}},
	"hair_trigger": {name = "Hair Trigger", about = "Fire faster, with more recoil", mods = {fire_rate = 0.35, recoil = 0.3}},
	"ricochet": {name = "Ricochet", about = "Missed bullets bounce once", mods = {bounce = 1}},
	"swarm_link": {name = "Swarm Link", about = "One more drone", mods = {drones = 1}},
	"overwatch": {name = "Overwatch", about = "Turrets fire faster at what you just shot", mods = {overwatch = 1.0}},
	"scrap_feed": {name = "Scrap Feed", about = "Kills repair your turret", mods = {scrap_feed = 15}},
	"backdoor": {name = "Backdoor", about = "Hacked enemies take more damage", mods = {backdoor = 0.5}},
	"contagion": {name = "Contagion", about = "A hack spreads when its target dies", mods = {contagion = 1}},
	"adrenal_pump": {name = "Adrenal Pump", about = "Move faster after a kill", mods = {adrenal = 0.4}},
	"holster": {name = "Back Holster", about = "One more weapon slot", mods = {gun_slots = 1}},
}

## Your body is the skill tree. Each part is a path, bought from left to right.
const PARTS := {eyes = "Eyes: hacker", arms = "Arms: guns", spine = "Spine: engineer", legs = "Legs: movement"}
const AUGMENTATIONS := {
	"thermal": {part = "eyes", name = "Thermal Sight", cost = 60, about = "See nearby enemies through walls", mods = {sight = 22}},
	"fast_hacks": {part = "eyes", name = "Cold Boot", cost = 120, about = "Hacks are ready 40% sooner", mods = {hack_rate = 0.4}},
	"second_hack": {part = "eyes", name = "Split Mind", cost = 260, about = "Hacks hit two targets, and possession lasts longer", mods = {hack_count = 1, possess = 4}},
	"quick_hands": {part = "arms", name = "Quick Hands", cost = 60, about = "Reload 35% faster", mods = {reload = 0.35}},
	"third_gun": {part = "arms", name = "Third Arm", cost = 140, about = "One more weapon slot", mods = {gun_slots = 1}},
	"steady": {part = "arms", name = "Steady Frame", cost = 240, about = "35% less recoil, and 10% more damage", mods = {recoil = -0.35, damage = 0.1}},
	"tough_turret": {part = "spine", name = "Plated Turret", cost = 60, about = "Turrets are twice as tough", mods = {turret_health = 1.0}},
	"second_turret": {part = "spine", name = "Twin Mount", cost = 140, about = "Place a second turret", mods = {turrets = 1}},
	"seventh_chip": {part = "spine", name = "Spare Socket", cost = 280, about = "More chips in the chests, and a second crew member", mods = {loot = 1, crew_slots = 1}},
	"dash": {part = "legs", name = "Piston Dash", cost = 60, about = "Slide twice in a row, also in the air", mods = {dash = 1}},
	"double_jump": {part = "legs", name = "Bubble Jump", cost = 120, about = "Jump again in the air", mods = {jumps = 1}},
	"sea_legs": {part = "legs", name = "Sea Legs", cost = 240, about = "Water hardly slows you, and you run faster", mods = {water_drag = -0.35, speed = 0.12}},
}

const HACKS := {
	"shock": {name = "Shock", cooldown = 7.0, about = "Damages and stuns. Spreads through water"},
	"blind": {name = "Blind", cooldown = 9.0, about = "A group shoots wildly for a while"},
	"turncoat": {name = "Turncoat", cooldown = 14.0, about = "An enemy fights for you"},
}

## How many enemies stand where there was once one. Each has that much less of everything:
## health, damage and what it is worth, so that a fight is as hard as it was.
const CROWD := 1.8

const ENEMIES := {
	"scrapper": {name = "Scrapper", health = 45.0, speed = 7.6, damage = 12.0, reach = 1.9, every = 0.9, size = 1.0, glow = Color(1, 0.25, 0.3), surge = 6, salvage = 1},
	"gunner": {name = "Gunner", health = 60.0, speed = 5.0, damage = 9.0, reach = 26.0, every = 1.5, size = 1.0, glow = Color(1, 0.75, 0.2), surge = 9, salvage = 2},
	"skimmer": {name = "Skimmer", health = 32.0, speed = 8.0, damage = 6.5, reach = 16.0, every = 1.1, size = 0.95, glow = Color(0.3, 0.95, 1), surge = 8, salvage = 2, flies = true},
	"enforcer": {name = "Enforcer", health = 380.0, speed = 3.7, damage = 26.0, reach = 13.0, every = 2.2, size = 1.45, glow = Color(1, 0.3, 0.95), surge = 40, salvage = 10, shield = true},
}

const BOSSES := {
	"warden": {name = "The Warden", health = 4600.0, speed = 4.6, size = 2.3, glow = Color(0.4, 0.8, 1), attacks = ["bolts", "surge_water", "slam"], power = "arc", line = "This city drowns when I say so."},
	"static": {name = "Mother Static", health = 3900.0, speed = 4.0, size = 2.0, glow = Color(0.8, 0.4, 1), attacks = ["summon", "blind", "bolts"], power = "swarm", line = "I can hear your thoughts buffering."},
	"anchor": {name = "Anchor", health = 5400.0, speed = 5.6, size = 2.7, glow = Color(1, 0.45, 0.2), attacks = ["charge", "slam", "charge"], power = "quake", line = "Everything sinks. You too."},
	"kingfisher": {name = "Kingfisher", health = 3700.0, speed = 6.6, size = 1.8, glow = Color(0.35, 1, 0.6), attacks = ["snipe", "blink", "bolts"], power = "blink", line = "Run. It makes the shot prettier."},
	"owner": {name = "The Owner", health = 7600.0, speed = 5.8, size = 2.2, glow = Color(1, 0.9, 0.4), attacks = ["bolts", "blink", "summon", "charge", "snipe", "surge_water"], power = "arc", line = "Nice house. I built it.", secret = true},
}

const POWERS := {
	"arc": {name = "Warden's Arc", cooldown = 22.0, about = "Shocks everything around you"},
	"swarm": {name = "Static Swarm", cooldown = 30.0, about = "Three drones for a while"},
	"quake": {name = "Anchor Drop", cooldown = 18.0, about = "Slam the ground, throwing enemies back"},
	"blink": {name = "Kingfisher Step", cooldown = 9.0, about = "Appear 12 metres ahead"},
}

const CREW := {
	"ghostwire": {name = "Ghostwire", cost = 40, cooldown = 28.0, about = "Hacks enemies. Order: a group turns on itself", glow = Color(0.4, 1, 0.7)},
	"breacher": {name = "Breacher", cost = 40, cooldown = 20.0, about = "Draws attention with a shield. Order: throws a charge", glow = Color(1, 0.55, 0.25)},
	"stitcher": {name = "Stitcher", cost = 60, cooldown = 32.0, about = "Heals you slowly. Order: heals and lifts everyone", glow = Color(0.6, 1, 0.5)},
	"tinker": {name = "Tinker", cost = 60, cooldown = 34.0, about = "Repairs turrets. Order: places another turret", glow = Color(1, 0.9, 0.35)},
	"siren": {name = "Siren", cost = 80, cooldown = 26.0, about = "Slows enemies nearby. Order: a sound lure", glow = Color(1, 0.45, 0.8)},
	"magpie": {name = "Magpie", cost = 80, cooldown = 30.0, about = "Finds extra salvage. Order: marks chests and secrets", glow = Color(0.5, 0.7, 1)},
}

## Stand-ins for the owner's friends. You hire them at home, and one of them teaches you what they know.
## Nobody you meet in a Breach is one of them. Change the names, lines and colours here.
## Only use nicknames of people who are happy to be in a public game.
const PEOPLE := {
	"moss": {name = "Moss", cost = 0, gun = "glock", colour = Color(0.4, 0.9, 0.5), about = "Balanced, and salvage pays 15% more", mods = {salvage = 0.15}},
	"vex": {name = "Vex", cost = 60, gun = "shotgun", colour = Color(1, 0.35, 0.3), about = "More health, slower hacks", mods = {max_health = 30, hack_rate = -0.15}},
	"juno": {name = "Juno", cost = 60, gun = "ak47", colour = Color(1, 0.8, 0.3), about = "Faster on foot, less health", mods = {speed = 0.15, max_health = -15}},
	"pike": {name = "Pike", cost = 90, gun = "deagle", colour = Color(0.65, 0.5, 1), about = "Headshots hit harder, less salvage", mods = {headshot = 0.5, salvage = -0.1}},
	"tally": {name = "Tally", cost = 90, gun = "glock", colour = Color(0.35, 0.85, 1), about = "Starts with a drone, does less damage", mods = {drones = 1, damage = -0.08}},
}

## The nameless divers who break into your Breach: what they are like decides what they say and whether they keep a deal.
const INVADERS := {
	"honest": {guns = ["glock", "ak47"], lines = ["Split it fair and we both go home.", "I only want my half.", "No reason to die for a bounty."]},
	"greedy": {guns = ["ak47", "glock"], lines = ["What's my cut?", "Half. And I pick first.", "Everything has a price. So do you."]},
	"hothead": {guns = ["shotgun", "ak47"], lines = ["You talk a lot for someone in my way.", "Wrong hall, wrong day.", "This one is mine. Swim home."]},
	"treacherous": {guns = ["deagle", "shotgun"], lines = ["Trust me. Everybody does. Once.", "Sure. Partners. After you.", "I never shoot first. Much."]},
}
const INVADER_GLOW := Color(1, 0.22, 0.12)

## What you can wear. The pieces are in tools/models/people.py, under hero().
const LOOKS := {
	helmet = {bubble = "Bubble", brass = "Old Brass", visor = "Night Visor", octopus = "Octopus", angler = "Anglerfish", catfish = "Catfish"},
	suit = {jacket = "Jacket", armour = "Armour", poncho = "Poncho", vest = "Life Vest"},
	back = {tanks = "Tanks", props = "Propellers", shell = "Nautilus", radio = "Radio"},
	colour = {orange = "Orange", red = "Red", pink = "Pink", violet = "Violet", blue = "Blue", teal = "Teal", lime = "Lime", yellow = "Yellow", white = "White", black = "Black"},
	light = {cyan = "Cyan", magenta = "Magenta", acid = "Acid", amber = "Amber", ruby = "Ruby", ice = "Ice"},
}
const COLOURS := {
	orange = Color(1, 0.45, 0.12), red = Color(0.85, 0.14, 0.16), pink = Color(1, 0.42, 0.72), violet = Color(0.55, 0.3, 0.95), blue = Color(0.18, 0.4, 0.95),
	teal = Color(0.1, 0.7, 0.68), lime = Color(0.6, 0.92, 0.2), yellow = Color(1, 0.82, 0.18), white = Color(0.92, 0.95, 1), black = Color(0.16, 0.17, 0.22),
	cyan = Color(0.15, 0.95, 1), magenta = Color(1, 0.25, 0.85), acid = Color(0.55, 1, 0.2), amber = Color(1, 0.7, 0.2), ruby = Color(1, 0.25, 0.25), ice = Color(0.8, 0.92, 1),
}

const DEALS := {
	"drowned_strength": {name = "Drowned Strength", about = "+60% damage, but the water rises higher", mods = {damage = 0.6, water_extra = 0.8, loot = 1}},
	"glass_blood": {name = "Glass Blood", about = "Hacks twice as often, but 35 less health", mods = {hack_rate = 1.0, max_health = -35, loot = 1}},
	"golden_teeth": {name = "Golden Teeth", about = "Twice the salvage, but enemies hit 40% harder", mods = {salvage = 1.0, enemy_damage = 0.4, loot = 1}},
	"hungry_guns": {name = "Hungry Guns", about = "Fire 50% faster, but reload much slower", mods = {fire_rate = 0.5, reload = -0.45, loot = 1}},
	"loud_heart": {name = "Loud Heart", about = "Surge grows twice as fast, but danger is higher", mods = {surge = 1.0, danger = 0.35, loot = 1}},
}

const EVENTS := {
	"calm": {name = "", about = ""},
	"power_cut": {name = "POWER CUT", about = "The city lights are out"},
	"acid_rain": {name = "TOXIC LEAK", about = "Pipes burst over the bazaar. Stay out of the drops"},
	"gang_war": {name = "GANG WAR", about = "Enemies fight each other"},
	"leviathan": {name = "LEVIATHAN", about = "Something huge is ramming the capsules"},
}

const PETS := {
	"lamp_squid": {name = "Lamp Squid", about = "+10 health", mods = {max_health = 10}},
	"coin_crab": {name = "Coin Crab", about = "+8% salvage", mods = {salvage = 0.08}},
	"volt_shrimp": {name = "Volt Shrimp", about = "Hacks hit 15% harder", mods = {hack_damage = 0.15}},
	"dart_ray": {name = "Dart Ray", about = "+4% speed", mods = {speed = 0.04}},
	"blackwater_eel": {name = "Blackwater Eel", about = "Opens the Blackwater district, with richer loot", mods = {salvage = 0.02}},
}

const SKINS := {
	"rust": {name = "Rust Bucket", hull = Color(0.45, 0.22, 0.12), trim = Color(1, 0.6, 0.2), need = "Yours from the start"},
	"neon": {name = "Night Market", hull = Color(0.12, 0.08, 0.2), trim = Color(1, 0.2, 0.75), need = "Escape a Breach"},
	"shark": {name = "Grinning Shark", hull = Color(0.3, 0.42, 0.5), trim = Color(0.95, 0.95, 0.9), need = "Beat three different bosses"},
	"gold": {name = "Bad Taste", hull = Color(0.75, 0.55, 0.12), trim = Color(0.3, 1, 0.9), need = "Beat The Owner"},
}

const ROOMS := {
	"range": {name = "Gun range", cost = 40, about = "Choose your starting gun"},
	"den": {name = "Hacker den", cost = 60, about = "Choose your starting hack"},
	"crew": {name = "Crew quarters", cost = 30, about = "Hire people to come with you"},
	"workshop": {name = "Workshop", cost = 60, about = "Choose turret or drone"},
	"aquarium": {name = "Aquarium", cost = 40, about = "Creatures you caught help you"},
	"trophies": {name = "Trophy wall", cost = 80, about = "Install the power of a boss you beat"},
}

const OBJECTIVES := {
	"reactor": {name = "Blow the reactor", about = "Shut two valves, plant the charge, hold the place while it arms, then beat the boss"},
	"data": {name = "Steal the data", about = "Hack three terminals, then beat the boss"},
	"hunt": {name = "Hunt the boss", about = "Break three seals to draw it out"},
}

const EXTRAS := {
	"vault": {name = "Crack the vault", about = "Loud. A large group will come"},
	"bomb": {name = "Defuse the bomb", about = "Lots of salvage, if you are quick"},
	"prisoner": {name = "Free the prisoner", about = "They will fight beside you"},
	"relay": {name = "Cut the alarm", about = "Nothing can ring it any more, and the cameras go dark"},
}

static func fuse(a: String, b: String) -> Dictionary:
	var pair := [a, b]
	pair.sort()
	var one: Dictionary = GUNS[pair[0]]
	var two: Dictionary = GUNS[pair[1]]
	var fused: Dictionary = FUSIONS["%s+%s" % pair].duplicate()
	for key in ["rate", "reload", "spread", "kick", "range"]:
		fused[key] = (one[key] + two[key]) / 2.0
	fused.pellets = maxi(one.pellets, two.pellets)
	fused.magazine = ceili((one.magazine + two.magazine) / 2.0)
	fused.automatic = one.automatic or two.automatic
	var strongest := maxf(one.damage * one.pellets * one.rate, two.damage * two.pellets * two.rate)
	fused.damage = 1.35 * strongest / (fused.pellets * fused.rate)
	return fused
