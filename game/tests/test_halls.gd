extends "res://tests/suite.gd"

## Every hall once, the way it was drawn.
var drawn := {}

func hall(name: String) -> City:
	if not drawn.has(name):
		drawn[name] = City.new(1, [name])
	return drawn[name]

func test_you_can_walk_everywhere_in_every_hall() -> void:
	for name: String in Halls.ALL:
		var city := hall(name)
		var which := city.halls.find(city.hall(name))
		var lost := 0
		var all := 0
		var where := Vector3.ZERO
		var walked := {}
		for tile in City.WIDE * City.DEEP:
			for node in range(city.first[tile], city.first[tile] + city.many[tile]):
				var at := city.nodes[node]
				if city.hall_at(at + Vector3.UP) != which:
					continue
				var looks: String = City.STYLES[city.style[tile][_piece(city, tile, at.y)]]
				if looks not in City.FLOORING:
					continue
				all += 1
				if city.home[node] < 0:
					lost += 1
					where = at
				else:
					walked[roundi(at.y)] = walked.get(roundi(at.y), 0) + 1
		check(lost <= 3, "%s: %d of %d places cannot be reached, one is %s" % [name, lost, all, _local(city, name, where)])
		check(all > 60, "%s: only %d places to stand" % [name, all])
		if Halls.ALL[name].has("tower"):
			check(walked.get(10, 0) > 60, "%s: only %d places at the top" % [name, walked.get(10, 0)])
		if Halls.ALL[name].has("wet"):
			check(walked.get(-3, 0) + walked.get(-6, 0) > 12, "%s: only %s places in deep water" % [name, walked])
		if Halls.ALL[name].has("high"):
			check(walked.get(5, 0) > 40, "%s: only %d places upstairs" % [name, walked.get(5, 0)])

func _piece(city: City, tile: int, top: float) -> int:
	for i in range(0, city.solid[tile].size(), 4):
		if absf(city.solid[tile][i + 1] - top) < 0.01:
			return i / 4
	return 0

## From the market back to the tiles in which a hall was drawn.
func _local(city: City, name: String, at: Vector3) -> Vector3:
	return Vector3(at.x - city.hall(name).plot.origin.x, at.y, at.z - city.hall(name).plot.origin.y)

func test_every_chest_has_five_places_and_stands_in_one() -> void:
	var without := 0
	for name: String in Halls.ALL:
		var city := hall(name)
		var drawn_places: Array = city.hall(name).plot.chests
		without += int(drawn_places.is_empty())
		for i in drawn_places.size():
			check(drawn_places[i].size() == 5, "%s: a chest with %d places" % [name, drawn_places[i].size()])
			for place: Vector3 in drawn_places[i]:
				var node := city.node_at(place + Vector3.UP * 0.3)
				if city.home[node] < 0 or city.nodes[node].distance_to(place) > 0.9:
					problems.append("%s: a chest cannot stand at %s" % [name, _local(city, name, place)])
		for goal: Vector3 in city.hall(name).plot.goals + city.hall(name).plot.creatures + city.hall(name).plot.bench:
			var node := city.node_at(goal + Vector3.UP * 0.3)
			if city.home[node] < 0 or city.nodes[node].distance_to(goal) > 0.9:
				problems.append("%s: a goal cannot be at %s" % [name, _local(city, name, goal)])
	check(without >= 2, "some halls have no chest at all")
	# Which of its places a chest takes is up to the number.
	var taken := {}
	for number in 12:
		var city := City.new(number, ["STORES"])
		var places: Array = city.chest_places["STORES"][0]
		var here: Array = city.spots.chest.filter(func(spot): return spot in places)
		check(here.size() == 1, "%d chests in the stores" % here.size())
		if here:
			taken[here[0]] = true
	check(taken.size() >= 3, "the chest was only ever in %d places" % taken.size())

func test_halls_come_in_many_shapes() -> void:
	var blocks := 0
	for name: String in Halls.ALL:
		var city := hall(name)
		var mine := city.shells.filter(func(s): return s.name == name)
		blocks += int(mine[0].has("half"))
		if mine[0].has("half"):
			check(not mine[0].glass, "%s has no windows" % name)
	check(blocks >= 8 and blocks <= Halls.ALL.size() - 8, "%d blocks" % blocks)
	check(hall("THE HOIST").lifts.any(func(l): return l.floors.size() == 3), "a lift with three floors")

func test_rails_stop_feet_but_not_bullets() -> void:
	var city := hall("BAZAAR")
	# The gallery, looking over the street.
	var place := city.spot_in("BAZAAR", Vector3(38.5, City.UP, 8.5))
	check(city.ground(place.x, place.z, place.y) == City.UP, "stands on the gallery")
	same(city.walk(place, Vector3(0, 0, 0.8)), place, "the rail holds")
	check(city.fenced(place.x, place.z + 0.3, place.y, 0.38), "a player's feet stop too")
	check(not city.fenced(place.x, place.z + 0.3, place.y + 1.1, 0.38), "until they jump")
	check(city.sees(place + Vector3.UP * 0.6, place + Vector3(0, 0.8 - City.UP, 6)), "you can shoot through it")

func test_nobody_falls_off_the_side_of_the_stairs() -> void:
	var city := hall("THE STACK")
	# Halfway up the second flight, which stands in the open.
	var place := city.spot_in("THE STACK", Vector3(19.5, 0, 14.5))
	place.y = city.top_under(place + Vector3.UP * 8.3)
	check(place.y > 6.5 and place.y < 8.5, "stands on the flight, at %.1f" % place.y)
	near(city.walk(place, Vector3(-1, 0, 0)).x, place.x, "the handrail holds")

## Pillars once stood in the doorways of the bathhouse.
func test_nothing_stands_in_a_doorway() -> void:
	for name: String in Halls.ALL:
		var city := hall(name)
		var which := city.halls.find(city.hall(name))
		for tunnel in city.tunnels:
			for mouth in tunnel.mouths:
				if mouth.hall != which:
					continue
				var out := Vector3(mouth.out.x, 0, mouth.out.y)
				for aside in [-1.6, -0.8, 0.0, 0.8, 1.6]:
					var from: Vector3 = mouth.at + out.cross(Vector3.UP) * aside + Vector3.UP
					var free: float = city.ray(from, -out, 9).distance
					check(free > 3.4, "%s: something stands %.1f m behind the doorway at %s" % [name, free, _local(city, name, from)])

## Wide floors have something to hide behind, and it always stands somewhere else.
func test_bare_floors_are_furnished() -> void:
	for name in ["REACTOR", "ARCADE", "THE PIT", "CLINIC"]:
		var city := hall(name)
		var which := city.halls.find(city.hall(name))
		var bare := 0
		for node in city.count():
			var at := city.nodes[node]
			if at.y == City.UP and city.hall_at(at + Vector3.UP) == which and Furnish._open(city, int(at.x) - 5, int(at.z) - 5, 11, 11, at.y):
				bare += 1
		check(bare < 12, "%s: %d places upstairs with nothing around them" % [name, bare])
	check(City.new(3).props != City.new(4).props, "another market, other things")
	same(City.new(3).props.map(func(p): return [p[0], p[1]]), City.new(3).props.map(func(p): return [p[0], p[1]]), "the same market, the same things")
