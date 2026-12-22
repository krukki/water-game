extends "res://tests/suite.gd"

func test_same_number_makes_the_same_map() -> void:
	var a := City.new(42)
	var b := City.new(42)
	check(a.low == b.low and a.deck == b.deck and str(a.spots) == str(b.spots), "42 differs from 42")
	check(a.low != City.new(43).low, "42 equals 43")

func test_500_maps_follow_every_rule() -> void:
	var slowest := 0
	for number in 500:
		var started := Time.get_ticks_msec()
		var city := City.new(number)
		slowest = maxi(slowest, Time.get_ticks_msec() - started)
		var reach := city.reach_from(city.node_at(city.dock))
		for kind in city.spots:
			for spot: Vector3 in city.spots[kind]:
				if reach[city.node_at(spot)] < 0:
					problems.append("map %d: %s cannot be reached" % [number, kind])
		var furthest := 0.0
		for spot: Vector3 in city.spots.main:
			furthest = maxf(furthest, spot.distance_to(city.dock))
			if spot.y < Clock.WATER.max():
				problems.append("map %d: main objective can flood" % number)
		if furthest < City.SPAN / 2:
			problems.append("map %d: main objective only %d m away" % [number, furthest])
		if city.dock.y < Clock.WATER.max():
			problems.append("map %d: dock can flood" % number)
		if city.spots.main.size() != 3 or city.spots.extra.size() < 3 or city.spots.chest.size() < 6:
			problems.append("map %d: too few places" % number)
	check(slowest < 5000, "slowest map took %d ms" % slowest)
	print("  slowest of 500 maps: %d ms" % slowest)

func test_paths_lead_to_the_target() -> void:
	var city := City.new(7)
	var goal := city.node_at(city.spots.main[0])
	var steps := city.reach_from(goal)
	var node := city.node_at(city.dock)
	var guard := 0
	while node != goal and guard < 2000:
		node = city.next_step(steps, node)
		guard += 1
	same(node, goal, "path end")

func test_walls_stop_walkers_and_ramps_do_not() -> void:
	var city := City.new(7)
	var steps := city.reach_from(city.node_at(city.spots.main[0]))
	var place: Vector3 = city.dock
	for i in 6000:
		var next := city.next_step(steps, city.node_at(place))
		var toward := city.node_position(next) - place
		toward.y = 0
		if toward.length() > 0.01:
			place = city.walk(place, toward.normalized() * 0.1)
	check(place.distance_to(city.spots.main[0]) < 2.5, "walker ended %.1f m away" % place.distance_to(city.spots.main[0]))
	var outside := city.walk(Vector3(1, 0, 1), Vector3(-5, 0, 0))
	check(outside.x >= 0, "walker left the map")

func test_blocks_vary_between_maps() -> void:
	var kinds := {}
	for number in 10:
		for kind in City.new(number).kinds:
			kinds[kind] = true
	same(kinds.size(), 6, "structure kinds seen")
