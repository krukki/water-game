extends "res://tests/suite.gd"

func test_clock_raises_danger_and_water() -> void:
	var clock := Clock.new()
	near(clock.left, 720, "starts at 12 minutes")
	var danger := clock.danger()
	var water := clock.water_goal()
	for minute in 12:
		clock.tick(60)
		check(clock.danger() > danger, "danger rises in minute %d" % minute)
		check(clock.water_goal() >= water, "water never falls")
		danger = clock.danger()
		water = clock.water_goal()
	check(clock.broken(), "the glass breaks at zero")
	near(clock.water_goal(), Clock.WATER.max(), "highest water")
	clock.tick(30)
	check(clock.danger() > danger, "danger keeps rising in overtime")

func test_clock_warns_before_water_rises() -> void:
	var clock := Clock.new()
	clock.left = 541 + Clock.WARNING
	check(not clock.water_warning(), "no early warning")
	clock.tick(2)
	check(clock.water_warning(), "warning before the step at 9:00")

func test_late_arrivals_get_less_but_are_not_hopeless() -> void:
	near(Bargain.weight(0, 600), 1, "there from the start")
	near(Bargain.weight(300, 600), 0.5, "there for half")
	check(Bargain.weight(500, 600) < 0.2, "last minute is a small part")
	check(Bargain.weight(600, 600) >= 0.05, "never nothing")
	check(not Bargain.can_join(170), "closed in the last 3 minutes")
	check(Bargain.can_join(190), "open before that")
	check(Bargain.catch_up(360) > 1 and Bargain.catch_up(360) <= 1.6, "a late diver grows faster, within reason")
	near(Bargain.catch_up(0), 1, "no bonus from the start")

func test_split_loses_nothing() -> void:
	same(Bargain.split(100, [1.0, 1.0]), [50, 50], "even")
	same(Bargain.split(100, [1.0, 1.0, 1.0]), [34, 33, 33], "rounding goes to the first")
	same(Bargain.split(100, [1.0, 0.25]), [80, 20], "late diver")
	same(Bargain.split(0, [1.0, 1.0]), [0, 0], "nothing to split")

func test_bargain_depends_on_temper_and_trust() -> void:
	check(Bargain.chance("honest", 0, false, 0) > Bargain.chance("hothead", 0, false, 0), "temper matters")
	check(Bargain.chance("honest", 5, false, 0) > Bargain.chance("honest", -5, false, 0), "reputation matters")
	near(Bargain.chance("honest", 5, true, 5), 0, "nobody trusts someone who shot them")

func test_builds_combine() -> void:
	var plain := Build.new([], [], [], [], 0)
	near(plain.of("damage"), 1, "plain damage")
	check(not plain.numbers.has("chip_slots"), "no end to the chips")
	var strong := Build.new([], ["hollow_point"], [], [], 5)
	check(strong.of("headshot") > plain.of("headshot"), "chip counts")
	check(strong.of("damage") > plain.of("damage"), "surge counts")
	check(strong.of("max_health") > plain.of("max_health"), "surge adds health")
	near(Build.new([], ["chain_shock"], [], [], 0).of("shock_jumps"), 2, "chain shock jumps")

func test_every_item_changes_something_real() -> void:
	var base := Build.BASE
	for group in [Data.CHIPS, Data.BLACK, Data.AUGMENTATIONS, Data.PETS, Data.DEALS]:
		for id in group:
			check(not group[id].mods.is_empty(), "%s does nothing" % id)
			for key in group[id].mods:
				check(base.has(key), "%s changes unknown %s" % [id, key])

func test_every_pair_of_guns_can_fuse() -> void:
	for a in Data.GUNS:
		for b in Data.GUNS:
			if a == b:
				continue
			var fused := Data.fuse(a, b)
			same(fused, Data.fuse(b, a), "order does not matter")
			check(fused.damage > 0 and fused.magazine > 0 and fused.has("quirk"), "%s + %s" % [a, b])
			var power: float = fused.damage * fused.pellets * fused.rate
			var better := maxf(_power(Data.GUNS[a]), _power(Data.GUNS[b]))
			check(power > better, "%s + %s is weaker than its parts" % [a, b])

func _power(gun: Dictionary) -> float:
	return gun.damage * gun.pellets * gun.rate
