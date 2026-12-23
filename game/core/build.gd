class_name Build
## The numbers a diver has right now, from everything they carry and are.

const BASE := {
	damage = 1.0, headshot = 2.0, fire_rate = 1.0, recoil = 1.0, reload = 1.0, bounce = 0, live_wire = 0,
	max_health = 100, speed = 1.0, jumps = 1, dash = 0, water_drag = 0.5, adrenal = 0.0, sight = 0,
	hack_rate = 1.0, hack_count = 1, hack_damage = 1.0, possess = 8.0, shock_jumps = 0, puddles = 0, backdoor = 1.0, contagion = 0,
	turrets = 1, turret_rate = 1.0, turret_health = 1.0, overwatch = 0.0, scrap_feed = 0, drones = 0,
	kill_blast = 0, chill = 0, leech = 0, last_breath = 0.0, magazine = 1.0, thorns = 0, pierce = 0, echo = 0, ambush = 0.0, wallet = 0.0,
	power_line = 0, smart_round = 0, hive = 0, plague = 0, overclock = 0, tesla = 0,
	gun_slots = 2, crew_slots = 1, salvage = 1.0, surge = 1.0, loot = 0,
	water_extra = 0.0, enemy_damage = 1.0, danger = 1.0,
}
const DAMAGE_PER_LEVEL := 0.09
const HEALTH_PER_LEVEL := 7

var numbers: Dictionary

func _init(augmentations: Array, chips: Array, pets: Array, deals: Array, level: int, person := "", blacks := []) -> void:
	numbers = BASE.duplicate()
	for pair in [[Data.AUGMENTATIONS, augmentations], [Data.CHIPS, chips], [Data.BLACK, blacks], [Data.PETS, pets], [Data.DEALS, deals], [Data.PEOPLE, [person] if person else []]]:
		for id in pair[1]:
			for key in pair[0][id].mods:
				numbers[key] += pair[0][id].mods[key]
	numbers.damage += DAMAGE_PER_LEVEL * level
	numbers.max_health = maxi(20, numbers.max_health + HEALTH_PER_LEVEL * level)

func of(key: String) -> float:
	return numbers[key]
