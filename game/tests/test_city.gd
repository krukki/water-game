extends "res://tests/suite.gd"

func test_another_number_is_another_market() -> void:
	var a := City.new(42)
	var again := City.new(42)
	same(str(again.spots), str(a.spots), "the same number puts things in the same places")
	check(again.solid == a.solid and again.rail_x == a.rail_x and again.dock == a.dock, "the same number builds the same market")
	var seen := {}
	var halls := {}
	var kinds := {}
	for number in 40:
		var layout := City.new(number)
		var plan := str(layout.halls.map(func(h): return [h.name, h.cells]))
		check(not seen.has(plan), "two markets are the same")
		seen[plan] = true
		for each in layout.halls:
			halls[each.name] = true
		for each in layout.tunnels:
			kinds[each.kind] = true
		check(layout.halls.size() >= 9, "market %d has only %d halls" % [number, layout.halls.size()])
	check(halls.size() == Halls.ALL.size(), "never seen: %s" % [Halls.ALL.keys().filter(func(h): return not halls.has(h))])
	check(kinds.size() == Tunnels.ALL.size(), "never seen: %s" % [Tunnels.ALL.keys().filter(func(k): return not kinds.has(k))])

func test_there_are_dozens_of_halls_and_of_tunnels() -> void:
	check(Halls.ALL.size() >= 24, "%d halls" % Halls.ALL.size())
	check(Tunnels.ALL.size() >= 24, "%d tunnels" % Tunnels.ALL.size())

func test_every_number_follows_the_rules() -> void:
	var slowest := 0
	for number in 60:
		var started := Time.get_ticks_msec()
		var city := City.new(number)
		var took := Time.get_ticks_msec() - started
		if took > 1200:
			# Other programs may have been busy at that moment. What is really slow is slow every time.
			for i in 3:
				started = Time.get_ticks_msec()
				City.new(number)
				took = mini(took, Time.get_ticks_msec() - started)
		slowest = maxi(slowest, took)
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
		for kind in {main = 3, extra = 3, chest = 6, camera = 3, idol = 2, creature = 1, ghost = 1, rival = 1, boss = 1}:
			if city.spots[kind].size() < {main = 3, extra = 3, chest = 6, camera = 3, idol = 2, creature = 1, ghost = 1, rival = 1, boss = 1}[kind]:
				problems.append("market %d: only %d places for %s" % [number, city.spots[kind].size(), kind])
	check(slowest < 1500, "slowest market took %d ms" % slowest)
	print("  slowest market: %d ms" % slowest)

func test_the_boss_has_a_place_of_its_own() -> void:
	for number in 12:
		var city := City.new(number)
		var arenas := city.halls.filter(func(h): return h.arena)
		check(arenas.size() == 1, "%d arenas" % arenas.size())
		var boss: Vector3 = city.spots.boss[0]
		check(city.hall_at(boss) == city.halls.find(arenas[0]), "the boss is not in the arena")
		check(boss.distance_to(city.dock) > 50, "market %d: the arena is only %d m from the dock" % [number, boss.distance_to(city.dock)])
		check(city.hall_at(city.spots.main[0]) == city.halls.find(arenas[0]), "the first objective is there too")

func test_stairs_can_be_walked_up_and_under() -> void:
	var city := City.new(1)
	check(city.flights.size() >= 6, "only %d flights" % city.flights.size())
	for flight in city.flights:
		var box: Rect2 = Rect2(flight.box)
		var way := Vector2(flight.way)
		var foot := box.get_center() - way * (box.size * way.abs()).length() / 2
		var place := Vector3(foot.x - way.x * 0.4, flight.from, foot.y - way.y * 0.4)
		for i in 200:
			place = city.walk(place, Vector3(way.x, 0, way.y) * 0.1)
		check(place.y > flight.to - 0.4, "%s: from %s you only get to %s" % [city.room_at(place), foot, place])

func test_the_market_is_inside_hulls_joined_by_tunnels() -> void:
	var city := City.new(1)
	var people := {}
	for node in city.count():
		if city.home[node] < 0:
			continue
		var at := city.node_position(node)
		for up in [0.1, 1.8]:
			if city.depth(at + Vector3.UP * up) < 0.35:
				problems.append("%s is not inside a hull" % at)
				return
		for i in city.shells.size():
			if City.within(city.shells[i], at + Vector3.UP) > 0.3:
				people[i] = people.get(i, 0) + 1
	for i in city.shells.size():
		check(people.get(i, 0) > 8, "nobody can stand in the %s" % city.shells[i].name)

func test_nobody_and_nothing_goes_through_the_glass() -> void:
	var city := City.new(3)
	var luck := RandomNumberGenerator.new()
	luck.seed = 3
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
		if city.depth(place + Vector3.UP * 1.4 + up * maxf(0, hit.distance - 0.01)) < -0.06:
			problems.append("a bullet from %s went through the glass" % place)
			return
	check(city.blocks(1.5, 1.5, 0, 1.8), "the sea is no place to stand")

func test_the_streets_are_dry_until_the_glass_breaks() -> void:
	for stage in 4:
		check(Clock.WATER[stage] < -0.15 and Clock.WATER[stage] > City.CANAL + 1.6, "the pools are deep enough to dive in, and stay in their place: %s" % Clock.WATER[stage])
	check(Clock.WATER[4] > 1.7 and Clock.WATER[4] < City.UP - 1, "then the streets go under, and the galleries do not")

func test_a_walker_gets_from_every_place_to_the_dock() -> void:
	for number in [7, 8, 9, 10]:
		var city := City.new(number)
		for spot: Vector3 in city.spots.main + city.spots.rival.slice(0, 4) + city.spots.chest + city.spots.creature + city.spots.boss:
			var place := spot
			for i in 4200:
				var node := city.node_at(place)
				var next := city.next_step(city.home, node)
				if next == node:
					break
				var toward := city.node_position(next) - place
				toward.y = 0
				place = city.walk(place, toward.normalized() * minf(0.1, toward.length()))
			check(place.distance_to(city.dock) < 2.5, "market %d: from %s it ended at %s in %s" % [number, spot, place, city.room_at(place)])
		check(city.depth(city.walk(city.dock, Vector3(-5, 0, 0))) > 0, "a walker left the market")

func test_lifts_go_up_and_never_crush_anyone() -> void:
	var city := City.new(7, ["THE HOIST"])
	var lift: Dictionary = city.lifts[0]
	var middle := Vector3(lift.box.position.x + 2, 0, lift.box.position.y + 2)
	near(city.top_under(middle + Vector3.UP * 0.5), 0, "waits at the street")
	for level in [1, 2]:
		city.send_lift(0, level)
		for i in 300:
			city.tick_lift(0, 0.05, [])
		near(lift.at, City.UP * level, "arrives on floor %d" % level)
		near(city.top_under(middle + Vector3.UP * (City.UP * level + 0.5)), City.UP * level, "and you stand on it")
	var under := Body.new()
	under.place = middle
	city.send_lift(0, 0)
	for i in 300:
		city.tick_lift(0, 0.05, [under])
	check(lift.at - City.SLAB >= under.tall, "stops above a head, at %.1f" % lift.at)
	under.place = Vector3.ZERO
	for i in 300:
		city.tick_lift(0, 0.05, [under])
	near(lift.at, 0, "and goes on when they leave")
	under.free()

func test_rays_agree_with_the_solid_shape() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for number in 4:
		var city := City.new(number)
		for i in 1500:
			var node := rng.randi() % city.count()
			if city.home[node] < 0:
				continue
			var from := city.node_position(node) + Vector3.UP * 1.4
			var way := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 0.6), rng.randf_range(-1, 1)).normalized()
			var hit := city.ray(from, way, 50)
			for part in [0.2, 0.5, 0.8, 0.99]:
				var at: Vector3 = from + way * (hit.distance * part)
				if city.inside(at):
					problems.append("market %d: a ray from %s went through a wall at %s" % [number, from, at])
					return
			if hit.normal != Vector3.ZERO and hit.distance > 0.1:
				# inside() leaves 2 cm open, and a ray stops a hair short.
				var past: Vector3 = from + way * hit.distance - hit.normal * 0.03
				# The foot of a ramp is thinner than that.
				var edge := minf(absf(past.x - roundf(past.x)), absf(past.z - roundf(past.z)))
				if not city.inside(past) and edge > 0.03:
					problems.append("market %d: a ray from %s stopped in thin air at %s" % [number, from, past])
					return
