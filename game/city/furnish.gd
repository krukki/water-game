class_name Furnish
## Fills the bare floors of the halls: something to hide behind in the middle of every wide open place,
## and machines along walls that have nothing. The number of the market decides what stands where.

## Tiles in every direction that have to be free around a piece of cover, and before a wall.
const ROOM := 3
## Things that stand with their back to a wall.
const AT_WALLS := ["vending", "crate", "planter", "arcade", "vending", "washer", "tank_tall", "crate"]

## For checks that want to see the halls as they were drawn.
static var bare := false

static func fill(city: City) -> void:
	if bare:
		return
	var luck := RandomNumberGenerator.new()
	luck.seed = hash([city.number, "furniture"])
	var keep_off := _keep_off(city)
	for hall in city.halls:
		var area := Rect2i(hall.cells.position * Layout.CELL, hall.cells.size * Layout.CELL).grow(-2)
		var most: int = hall.cells.get_area() * 3
		for level: float in [City.UP, 0.0]:
			var stood := 0
			for tries in 150:
				if stood >= most:
					break
				var x := luck.randi_range(area.position.x, area.end.x - 1)
				var z := luck.randi_range(area.position.y, area.end.y - 1)
				var at := Vector3(x + 0.5, level, z + 0.5)
				if keep_off.any(func(each): return absf(each[0].y - level) < 3 and Vector2(each[0].x - at.x, each[0].z - at.z).length() < each[1]):
					continue
				if _open(city, x - ROOM, z - ROOM, ROOM * 2 + 1, ROOM * 2 + 1, level):
					_cover(city, luck, x, z, level)
				elif not _at_wall(city, luck, x, z, level):
					continue
				keep_off.append([at, 6.0])
				stood += 1

## Places that have to stay free: [middle, how far around it].
static func _keep_off(city: City) -> Array:
	var found := [[city.dock, 6.0]]
	for tunnel in city.tunnels:
		for mouth in tunnel.mouths:
			found.append([mouth.at, 6.5])
	for hall in city.halls:
		var plot: Plot = hall.plot
		for places in plot.chests:
			for place: Vector3 in places:
				found.append([place, 2.6])
		for place: Vector3 in Array(plot.goals) + Array(plot.bench) + Array(plot.creatures):
			found.append([place, 3.6])
		if hall.arena:
			found.append([plot.boss, 8.0])
	for lift in city.lifts:
		var middle: Vector2 = Rect2(lift.box).get_center()
		for floor: float in lift.floors:
			found.append([Vector3(middle.x, floor, middle.y), 6.0])
	return found

## Whether all of these tiles are the same flat floor, with air above it.
static func _open(city: City, from_x: int, from_z: int, wide: int, deep: int, level: float) -> bool:
	if from_x < 0 or from_z < 0 or from_x + wide > City.WIDE or from_z + deep > City.DEEP:
		return false
	for z in range(from_z, from_z + deep):
		for x in range(from_x, from_x + wide):
			if not _flat(city, x, z, level):
				return false
	return true

static func _flat(city: City, x: int, z: int, level: float) -> bool:
	var tile := z * City.WIDE + x
	if city.opened.has(tile) or city.depth(Vector3(x + 0.5, level + 0.2, z + 0.5)) < 0.7:
		return false
	var pieces := city.solid[tile]
	var found := false
	for i in range(0, pieces.size(), 4):
		if absf(pieces[i + 1] - level) < 0.01 and pieces[i + 2] == 0 and pieces[i + 3] == 0 and city.style[tile][i / 4] != City.look("hidden"):
			found = true
		elif pieces[i] < level + 2.9 and pieces[i + 1] > level + 0.01:
			return false
	return found

## Something to hide behind, three tiles long.
static func _cover(city: City, luck: RandomNumberGenerator, x: int, z: int, level: float) -> void:
	var along_x := luck.randf() < 0.5
	var tile := func(along: int, across: int) -> Vector2i: return Vector2i(x + along, z + across) if along_x else Vector2i(x + across, z + along)
	match luck.randi() % 5:
		0:
			# A low wall with a line of light on it.
			var from: Vector2i = tile.call(-1, 0)
			var box := Rect2i(from, Vector2i(3, 1) if along_x else Vector2i(1, 3))
			city.raise(box, level, level + 1.1, "shutter")
			for way in [0.0, 1.0]:
				var a := Vector3(box.position.x, level + 0.98, box.position.y) + (Vector3(0, 0, way) if along_x else Vector3(way, 0, 0))
				city.glows.append([a, a + (Vector3(3, 0, 0) if along_x else Vector3(0, 0, 3)), luck.randi() % 3])
		1:
			for step: Vector2i in [Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 1)]:
				_put(city, "crate", tile.call(step.x, step.y), level, luck.randi() % 4, luck.randi() % 9)
			_put(city, "crate", tile.call(0, 0), level + 1.1, luck.randi() % 4, luck.randi() % 9)
		2:
			for along in [-1, 1]:
				_put(city, "planter", tile.call(along, 0), level, 0, luck.randi() % 9)
			_put(city, "crate", tile.call(0, 0), level, luck.randi() % 4, luck.randi() % 9)
		3:
			# Two machines, back to back.
			for across in [0, 1]:
				_put(city, "vending", tile.call(0, across), level, _turn_away(along_x, across == 1), luck.randi() % 9)
			_put(city, "crate", tile.call(-1, 0), level, luck.randi() % 4, luck.randi() % 9)
		4:
			for along in [-1, 0]:
				_put(city, "tank_tall", tile.call(along, 0), level, 0, luck.randi() % 9)
			_put(city, "crate", tile.call(1, 0), level, luck.randi() % 4, luck.randi() % 9)

## Quarter turns that face one side across a row, or the other.
static func _turn_away(along_x: bool, far: bool) -> int:
	var out := (Vector2i(0, 1) if far else Vector2i(0, -1)) if along_x else (Vector2i(1, 0) if far else Vector2i(-1, 0))
	return Plot.turn_to(out)

static func _put(city: City, kind: String, at: Vector2i, level: float, turn: int, looks: int) -> void:
	var box := Rect2i(at, Vector2i.ONE)
	city.raise(box, level, level + Plot.TALL[kind], "hidden")
	city.props.append([kind, Vector3(at.x + 0.5, level, at.y + 0.5), turn, looks, box])

## One or two things with their back to a bare wall. False if there is none here.
static func _at_wall(city: City, luck: RandomNumberGenerator, x: int, z: int, level: float) -> bool:
	for turn in 4:
		var out: Vector2i = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)][turn]
		var side := Vector2i(absi(out.y), absi(out.x))
		var a := Vector2i(x, z) - side * 2
		var b := Vector2i(x, z) + side * 2 + out * 3
		var box := Rect2i(a.min(b), (b - a).abs() + Vector2i.ONE)
		if not range(-2, 3).all(func(k): return _wall(city, Vector2i(x, z) - out + side * k, level)) or not _open(city, box.position.x, box.position.y, box.size.x, box.size.y, level):
			continue
		# No sign, painted door or line of light may end up behind it.
		var at := Vector3(x + 0.5, level + 1.5, z + 0.5)
		if city.words.any(func(each): return each[1].distance_to(at) < 4) or city.glows.any(func(each): return Geometry3D.get_closest_point_to_segment(at, each[0], each[1]).distance_to(at) < 2.2):
			continue
		var kind: String = AT_WALLS[luck.randi() % AT_WALLS.size()]
		var second: String = kind if luck.randf() < 0.6 else "crate"
		_put(city, kind, Vector2i(x, z), level, Plot.turn_to(out), luck.randi() % 9)
		if luck.randf() < 0.7:
			_put(city, second, Vector2i(x, z) + side, level, Plot.turn_to(out), luck.randi() % 9)
		return true
	return false

static func _wall(city: City, at: Vector2i, level: float) -> bool:
	var pieces := city.solid[at.y * City.WIDE + at.x]
	for i in range(0, pieces.size(), 4):
		if pieces[i] <= level + 0.1 and pieces[i + 1] >= level + 2.6:
			return true
	return false
