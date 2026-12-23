extends "res://tests/suite.gd"

func test_the_market_is_always_the_same_place() -> void:
	var a := City.new(42)
	var b := City.new(43)
	check(a.solid == b.solid and a.rail_x == b.rail_x and a.dock == b.dock, "the building changed")
	same(str(City.new(42).spots), str(a.spots), "the same number puts things in the same places")
	check(str(a.spots) != str(b.spots), "another number moves the loot")

func test_every_number_follows_the_rules() -> void:
	var slowest := 0
	for number in 60:
		var started := Time.get_ticks_msec()
		var city := City.new(number)
		slowest = maxi(slowest, Time.get_ticks_msec() - started)
		for kind in city.spots:
			for spot: Vector3 in city.spots[kind]:
				if city.home[city.node_at(spot)] < 0 or city.node_position(city.node_at(spot)).distance_to(spot) > 1:
					problems.append("market %d: %s at %s cannot be reached" % [number, kind, spot])
		var furthest := 0.0
		for spot: Vector3 in city.spots.main:
			furthest = maxf(furthest, spot.distance_to(city.dock))
			if spot.y < Clock.WATER.max():
				problems.append("market %d: main objective can flood" % number)
		if furthest < 40:
			problems.append("market %d: main objective only %d m away" % [number, furthest])
		if city.dock.y < Clock.WATER.max():
			problems.append("market %d: the dock can flood" % number)
		if city.spots.main.size() != 3 or city.spots.extra.size() < 3 or city.spots.chest.size() < 6 or city.spots.camera.size() < 3:
			problems.append("market %d: too few places" % number)
	check(slowest < 1500, "slowest market took %d ms" % slowest)
	print("  slowest market: %d ms" % slowest)

func test_there_are_two_floors_and_some_pools() -> void:
	var city := City.new(1)
	var tall := {}
	var all := 0
	for node in city.count():
		if city.home[node] >= 0:
			all += 1
			var height := city.node_position(node).y
			check(height < City.UP + 1.5, "somewhere above the second floor, at %s" % city.node_position(node))
			for floor_at in [City.CANAL, 0.0, City.UP]:
				if absf(height - floor_at) < 0.01:
					tall[floor_at] = tall.get(floor_at, 0) + 1
	for floor_at in [City.CANAL, 0.0, City.UP]:
		check(tall.get(floor_at, 0) > 80, "floor at %s has %d places to stand" % [floor_at, tall.get(floor_at, 0)])
	check(tall[City.CANAL] < all * 0.2, "water is only in some parts: %d of %d" % [tall[City.CANAL], all])

func test_the_market_is_inside_capsules_joined_by_tunnels() -> void:
	var city := City.new(1)
	var people := {}
	for node in city.count():
		if city.home[node] < 0:
			continue
		var at := city.node_position(node)
		for up in [0.1, 1.8]:
			if city.depth(at + Vector3.UP * up) < 0.35:
				problems.append("%s is not inside a capsule" % at)
				return
		for i in city.shells.size():
			if City.within(city.shells[i], at + Vector3.UP) > 0.3:
				people[i] = people.get(i, 0) + 1
	var halls := city.shells.filter(func(shell): return shell.kind == "hall")
	check(halls.size() >= 8, "only %d capsules" % halls.size())
	for i in city.shells.size():
		check(people.get(i, 0) > 8, "nobody can stand in the %s" % city.shells[i].name)

func test_nobody_and_nothing_goes_through_the_glass() -> void:
	var city := City.new(3)
	var luck := RandomNumberGenerator.new()
	for i in 700:
		var node := luck.randi() % city.count()
		if city.home[node] < 0:
			continue
		var place := city.node_position(node)
		var way := Vector3.FORWARD.rotated(Vector3.UP, luck.randf() * TAU)
		for step in 60:
			place = city.walk(place, way * 0.3)
		if city.depth(place + Vector3.UP * 0.1) < 0.2 or city.depth(place + Vector3.UP * 1.7) < 0.2:
			problems.append("a walker is out in the sea at %s" % place)
			return
		var up := Vector3(way.x, luck.randf_range(-0.5, 1), way.z).normalized()
		var hit := city.ray(place + Vector3.UP * 1.4, up, 90)
		if city.depth(place + Vector3.UP * 1.4 + up * hit.distance) < -0.06:
			problems.append("a bullet from %s went through the glass" % place)
			return
	check(city.blocks(51, 24, 0, 1.8), "the sea between two capsules is no place to stand")

func test_the_streets_are_dry_until_the_glass_breaks() -> void:
	for stage in 4:
		check(Clock.WATER[stage] < -0.15 and Clock.WATER[stage] > City.CANAL + 1.6, "the pools are deep enough to dive in, and stay in their place: %s" % Clock.WATER[stage])
	check(Clock.WATER[4] > 1.7 and Clock.WATER[4] < City.UP - 1, "then the streets go under, and the galleries do not")

func test_a_walker_gets_from_every_place_to_the_dock() -> void:
	var city := City.new(7)
	for spot: Vector3 in city.spots.main + city.spots.rival + city.spots.extra:
		var place := spot
		for i in 2600:
			var node := city.node_at(place)
			var next := city.next_step(city.home, node)
			if next == node:
				break
			var toward := city.node_position(next) - place
			toward.y = 0
			place = city.walk(place, toward.normalized() * minf(0.1, toward.length()))
		check(place.distance_to(city.dock) < 2.5, "from %s it ended at %s" % [spot, place])
	check(city.depth(city.walk(city.dock, Vector3(-5, 0, 0))) > 0, "a walker left the market")

func test_rails_stop_feet_but_not_bullets() -> void:
	var city := City.new(7)
	# The north balcony, looking over the street.
	var place := Vector3(58.5, City.UP, 33.5)
	check(city.ground(place.x, place.z, place.y) == City.UP, "stands on the balcony")
	same(city.walk(place, Vector3(0, 0, 0.8)), place, "the rail holds")
	check(city.fenced(place.x, place.z + 0.3, place.y, 0.38), "a player's feet stop too")
	check(not city.fenced(place.x, place.z + 0.3, place.y + 1.1, 0.38), "until they jump")
	check(city.sees(place + Vector3.UP * 0.6, Vector3(58.5, 0.8, 39.5)), "you can shoot through it")

func test_the_lift_goes_up_and_never_crushes_anyone() -> void:
	var city := City.new(7)
	var middle := Vector3(City.LIFT.get_center().x, 0, City.LIFT.get_center().y)
	near(city.top_under(middle + Vector3.UP * 0.5), 0, "waits at the street")
	city.send_lift(1)
	for i in 300:
		city.tick_lift(0.05, [])
	near(city.lift, City.UP, "arrives at the top")
	near(city.top_under(middle + Vector3.UP * (City.UP + 0.5)), City.UP, "and you stand on it")
	var under := Body.new()
	under.place = middle
	city.send_lift(0)
	for i in 300:
		city.tick_lift(0.05, [under])
	check(city.lift - City.SLAB >= under.tall, "stops above a head, at %.1f" % city.lift)
	under.place = Vector3.ZERO
	for i in 300:
		city.tick_lift(0.05, [under])
	near(city.lift, 0, "and goes on when they leave")
	under.free()

func test_rays_agree_with_the_solid_shape() -> void:
	var city := City.new(5)
	var rng := RandomNumberGenerator.new()
	for i in 1500:
		var node := rng.randi() % city.count()
		if city.home[node] < 0:
			continue
		var from := city.node_position(node) + Vector3.UP * 1.4
		var way := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 0.6), rng.randf_range(-1, 1)).normalized()
		var hit := city.ray(from, way, 50)
		for part in [0.2, 0.5, 0.8, 0.99]:
			var at: Vector3 = from + way * (hit.distance * part)
			# Where a tunnel meets a ball, a ray may cut the corner of the wall.
			if city.inside(at) and (city.depth(at) >= 0 or city.depth(at) < -0.75):
				problems.append("a ray from %s went through a wall at %s" % [from, at])
				return
		if hit.normal != Vector3.ZERO and hit.distance > 0.1:
			var past: Vector3 = from + way * hit.distance - hit.normal * 0.02
			if not city.inside(past):
				problems.append("a ray from %s stopped in thin air at %s" % [from, past])
				return
