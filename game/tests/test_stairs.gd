extends "res://tests/suite.gd"
## Every flight of stairs, walked up and down by a real diver, on every line across its width.

const DT := 0.02
## So far before the first step and behind the last one a walk begins and ends.
const BEYOND := 0.48

var run: Run

func _open(number: int, halls := []) -> City:
	if run:
		run.free()
	var save := Save.new("user://test_stairs.json")
	save.data = Save.DEFAULTS.duplicate(true)
	run = Run.new()
	run.manual = true
	run.quiet = true
	run.setup(save, {number = number, objective = "data", boss = "warden", event = "calm", rivals = [], halls = halls})
	tree.root.add_child(run)
	return run.city

## A place in the tiles its hall was drawn in, to find it back.
func _where(city: City, at: Vector3) -> String:
	var hall := city.halls[city.hall_at(at)]
	var ax: Vector2i = hall.plot.ax
	var az: Vector2i = hall.plot.az
	var from := at - Vector3(hall.plot.origin.x, 0, hall.plot.origin.y)
	var near := ""
	for tunnel in city.tunnels:
		if City.within(city.shells[tunnel.shell], at + Vector3.UP) > 0:
			near = ", tunnel " + tunnel.kind
	return "%s %s%s" % [hall.name, Vector3(from.x * ax.x + from.z * ax.y, from.y, from.x * az.x + from.z * az.y).snappedf(0.1), near]

## Where one flight ends and the next one begins, there is no flat floor.
func _on_a_flight(at: Vector3) -> bool:
	return run.city.flights.any(func(each): return Rect2(each.box).has_point(Vector2(at.x, at.z)) and at.y > each.from - 0.5 and at.y < each.to + 0.5)

## Walks a line. Gives back "" or what went wrong.
func _go(from: Vector3, to: Vector3) -> String:
	var diver := run.player
	var city := run.city
	if not diver._clear(from.x, from.z, from.y + 0.01, Player.TALL):
		return "something stands at the start"
	var floor := diver._floor(from.x, from.z, from.y + 0.1)
	if absf(floor - from.y) > (1.0 if _on_a_flight(from) else 0.35):
		return "no floor at the start, but one at %.1f" % floor
	diver.place = Vector3(from.x, floor, from.z)
	diver.fall_speed = 0
	diver.on_floor = true
	diver.slide = Vector3.ZERO
	diver.push = Vector3.ZERO
	diver.low = 0
	diver.tall = Player.TALL
	diver.controls.move = Vector2(0, 1)
	var way := Vector3(to.x - from.x, 0, to.z - from.z)
	diver.yaw = atan2(-way.x, -way.z)
	way = way.normalized()
	var long := Vector2(to.x - from.x, to.z - from.z).length()
	var stuck := 0
	for i in 2000:
		var before := diver.place
		diver._walk(DT)
		var gone := (diver.place - from).dot(way)
		if gone >= long:
			return "" if absf(diver.place.y - to.y) < (1.0 if _on_a_flight(to) else 0.35) else "ends at a height of %.1f, not %.1f" % [diver.place.y, to.y]
		stuck = stuck + 1 if before.distance_to(diver.place) < 0.02 else 0
		if stuck > 10:
			return "stuck after %.1f of %.1f m, at a height of %.1f" % [gone, long, diver.place.y]
	return "never gets there"

func _walk_all(city: City, found: Dictionary, name := "") -> int:
	var lines := 0
	for flight in city.flights:
		var box := Rect2(flight.box)
		var up := Vector3(flight.way.x, 0, flight.way.y)
		var side := Vector3(absf(up.z), 0, absf(up.x))
		var long: float = (box.size * Vector2(flight.way).abs()).length()
		var wide: float = (box.size * Vector2(side.x, side.z)).length()
		var foot := Vector3(box.get_center().x, flight.from, box.get_center().y) - up * (long / 2 + BEYOND)
		var top: Vector3 = foot + up * (long + BEYOND * 2) + Vector3.UP * (flight.to - flight.from)
		if name and city.hall_at((foot + top) / 2) != city.halls.find(city.hall(name)):
			continue
		var many := maxi(2, roundi((wide - 0.9) / 0.4) + 1)
		for i in many:
			var off := side * lerpf(-wide / 2 + 0.45, wide / 2 - 0.45, float(i) / (many - 1))
			for down in 2:
				lines += 1
				var bad := _go(foot + off, top + off) if down == 0 else _go(top + off, foot + off)
				if bad:
					var key := "%s, %s" % [_where(city, (foot + top) / 2), "down" if down else "up"]
					found[key] = found.get(key, []) + ["%d/%d %s" % [i + 1, many, bad]]
	return lines

func test_every_flight_of_every_hall_can_be_used_on_its_whole_width() -> void:
	var found := {}
	var lines := 0
	for name: String in Halls.ALL:
		lines += _walk_all(_open(1, [name]), found, name)
	for each in found:
		check(false, "%s: %s" % [each, found[each].slice(0, 3)])
	check(lines > 600, "only %d lines" % lines)
	run.free()

func test_every_flight_of_many_markets_can_be_used() -> void:
	var found := {}
	for number in range(500, 516):
		_walk_all(_open(number), found)
	for each in found:
		check(false, "%s: %s" % [each, found[each].slice(0, 3)])
	run.free()

## The rows of seats once were two centimetres too high for a diver.
func test_you_can_walk_up_over_the_seats_of_the_theatre() -> void:
	var city := _open(1, ["THEATRE"])
	var plot: Plot = city.hall("THEATRE").plot
	for x in [9.5, 18.5]:
		var bad := _go(plot.at(Vector3(x, 0, 11.5)), plot.at(Vector3(x, City.UP, 21.6)))
		check(bad == "", "at %.1f: %s" % [x, bad])
	run.free()

## Round walls lean over some cabinets and crates. Whoever comes down on one ducks, instead of looking through the wall.
func test_you_duck_where_a_wall_leans_over_you() -> void:
	var save := Save.new("user://test_stairs.json")
	save.data = Save.DEFAULTS.duplicate(true)
	var run := Run.new()
	run.manual = true
	run.setup(save, {number = 1421, objective = "data", boss = "warden", event = "calm", rivals = [], halls = ["CLINIC"]})
	tree.root.add_child(run)
	run.quiet = true
	for body in run.bodies.duplicate():
		if body != run.player:
			run.remove(body)
	var me := run.player
	var tried := 0
	var bad := []
	for i in City.WIDE * City.DEEP * 4:
		var x := (i % (City.WIDE * 2)) * 0.5 + 0.25
		var z := (i / (City.WIDE * 2)) * 0.5 + 0.25
		if tried >= 60:
			continue
		for from: float in [3.0, 8.0]:
			var y := me._floor(x, z, from)
			if y < from - 2.5 or me._clear(x, z, y, Player.TALL) or not me._clear(x, z, y, Player.CROUCHED) or run.city.fenced(x, z, y, me.radius):
				continue
			tried += 1
			me.place = Vector3(x, y, z)
			me.low = 0.0
			me.slide = Vector3.ZERO
			me.fall_speed = 0.0
			for step in 20:
				me.tick(1 / 30.0)
			if not me._clear(me.place.x, me.place.z, me.place.y, me.tall):
				bad.append(Vector3(x, y, z))
	# Too low even to crouch: you are moved aside.
	me.place = run.city.spot_in("CLINIC", Vector3(12.5, 7.4, 21.5))
	me.low = 0.0
	for step in 40:
		me.tick(1 / 30.0)
	check(me._clear(me.place.x, me.place.z, me.place.y, me.tall), "pushed out of the wall: %s" % me.place)
	print("   low places: %d" % tried)
	check(tried > 5, "there are such places")
	same(bad.size(), 0, "head in a wall: %s" % [bad.slice(0, 5)])
	run.free()

## Between the boxes at a door of this market there is a gap that you can fall into, and not get out of.
func test_nobody_is_trapped_for_good() -> void:
	var save := Save.new("user://test_stairs.json")
	save.data = Save.DEFAULTS.duplicate(true)
	var run := Run.new()
	run.manual = true
	run.setup(save, {number = 1533, objective = "data", boss = "warden", event = "calm", rivals = []})
	tree.root.add_child(run)
	run.quiet = true
	for body in run.bodies.duplicate():
		if body != run.player:
			run.remove(body)
	var me := run.player
	var good := run.city.spot_in("THE STACK", Vector3(27.5, 0, 20.5))
	var gap := run.city.spot_in("THE STACK", Vector3(24.4, 0, 22.6))
	check(run.city.leads_home(good) and not run.city.leads_home(gap), "one leads home, the other does not")
	me.place = good
	me.controls.move = Vector2.ZERO
	for i in 20:
		me.tick(1 / 30.0)
	me.place = gap
	me.controls.move = Vector2(0, 1)
	for i in 150:
		me.tick(1 / 30.0)
	check(not run.city.leads_home(me.place), "only for those who also try to jump")
	me.place = gap
	me.pushing = 0.0
	for i in 90:
		me.controls.jump = i == 30
		me.tick(1 / 30.0)
	check(not run.city.leads_home(me.place), "not at once")
	for i in 60:
		me.tick(1 / 30.0)
	check(run.city.leads_home(me.place), "out again: %s" % me.place)
	# Pushing against a wall on a way takes you nowhere.
	var node := run.city.node_position(run.city.node_at(run.city.dock))
	me.place = node
	for i in 300:
		me.tick(1 / 30.0)
	var here := me.place
	for i in 300:
		me.tick(1 / 30.0)
	near(me.place.distance_to(here), 0, "you stay at the wall", 0.3)
	run.free()


## The map of ways must not lead anyone through a place where a body does not fit, like off the side of a stair under a low deck.
func test_a_body_fits_through_every_step_of_every_way() -> void:
	var all := 0
	for number in [7, 31, 40, 58, 6000]:
		var save := Save.new("user://test_stairs.json")
		save.data = Save.DEFAULTS.duplicate(true)
		var run := Run.new()
		run.manual = true
		run.setup(save, {number = number, objective = "data", boss = "warden", event = "calm", rivals = []})
		tree.root.add_child(run)
		var me := run.player
		var city := run.city
		for node in city.count():
			if city.home[node] < 0:
				continue
			for w: int in [0, 2]:
				var other := city.links[node * 4 + w]
				if other < 0:
					continue
				all += 1
				var from := city.nodes[node]
				var to := city.nodes[other]
				var at := from.lerp(to, 0.5)
				var feet := me._floor(at.x, at.z, minf(from.y, to.y))
				check(me._clear(at.x, at.z, feet, 1.8) and not city.fenced(at.x, at.z, feet, me.radius), "market %d: nobody fits between %s and %s in %s" % [number, from, to, city.room_at(from)])
		run.free()
	check(all > 50000, "%d steps were tried" % all)
