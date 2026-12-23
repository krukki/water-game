class_name City
## The market: one hand-made building in a dome, with a sunken canal, a street and two upper floors.
## The number only decides where the loot, the objective and the people are.
##
## The building is a grid of 1 m tiles. Each tile holds a list of solid pieces from bottom to top,
## four numbers each: bottom, top, and how much the top rises along x and along z (for stairs).
## Rails stand on the lines between tiles. They stop feet, but not bullets.

const WIDE := 72
const DEEP := 56
const STEP := 0.6
const SLAB := 0.3
## Height of one floor.
const UP := 5.0
const CANAL := -3.0
const ROOF := 15.0
const RAIL := 1.0
const HEAD := 1.9
const LIFT := Rect2i(54, 26, 4, 4)
const LIFT_SPEED := 3.2
const LIFT_FLOORS: Array[float] = [0.0, UP, UP * 2]

var number: int
var rng := RandomNumberGenerator.new()
var solid: Array[PackedFloat32Array] = []
## The looks of each solid piece, in the same order, as a place in STYLES.
var style: Array[PackedByteArray] = []
## One bit for each floor: a rail on the low x side, or on the low z side, of the tile.
var rail_x := PackedInt32Array()
var rail_z := PackedInt32Array()
var dock := Vector3(5.5, UP, 27.5)
## Places by use: main, extra, chest, bench, idol, creature, camera, rival, ghost.
var spots := {}
## Furniture for the view: [kind, middle of its foot, quarter turns, variation]
var props: Array[Array] = []
var rooms: Array[Dictionary] = []

var lift := 0.0
var lift_goal := 0

# Places to stand.
var nodes := PackedVector3Array()
var links := PackedInt32Array()
var first := PackedInt32Array()
var many := PackedByteArray()
## Steps from every place to the dock, or -1 where you cannot walk.
var home := PackedInt32Array()

const STYLES := ["rock", "street", "grate", "octagon", "octagon_hot", "marble", "carpet", "wood", "lilac", "orange", "green", "brick", "lime", "scales", "flesh", "shutter", "concrete", "stairs", "counter", "awning", "awning_lime", "hidden", "canal", "roof", "glass"]

func _init(from: int) -> void:
	number = from
	rng.seed = hash([from, "market"])
	_build()
	_link()
	_choose_spots()

# --- The building.

static func look(name: String) -> int:
	return STYLES.find(name)

func _add(box: Rect2i, bottom: float, top: float, looks: String, rise := Vector2.ZERO) -> void:
	var kind := look(looks)
	for z in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var tile := z * WIDE + x
			var at := 0
			var pieces := solid[tile]
			while at < pieces.size() and pieces[at] < bottom:
				at += 4
			for value in [rise.y, rise.x, top, bottom]:
				pieces.insert(at, value)
			solid[tile] = pieces
			var skins := style[tile]
			skins.insert(at / 4, kind)
			style[tile] = skins

## Cuts a hole between two heights.
func _cut(box: Rect2i, bottom: float, top: float) -> void:
	for z in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var tile := z * WIDE + x
			var left := PackedFloat32Array()
			var skins := PackedByteArray()
			var pieces := solid[tile]
			for i in range(0, pieces.size(), 4):
				if pieces[i + 1] <= bottom or pieces[i] >= top:
					left.append_array(pieces.slice(i, i + 4))
					skins.append(style[tile][i / 4])
					continue
				if pieces[i] < bottom - 0.01:
					left.append_array([pieces[i], bottom, 0, 0])
					skins.append(style[tile][i / 4])
				if pieces[i + 1] > top + 0.01:
					left.append_array([top, pieces[i + 1], 0, 0])
					skins.append(style[tile][i / 4])
			solid[tile] = left
			style[tile] = skins

## Stairs over a box that climb a whole floor towards one side.
func _stairs(box: Rect2i, from: float, way: Vector2i, looks := "stairs") -> void:
	var count := box.size.x if way.x != 0 else box.size.y
	var each := UP / count if from >= 0 else -CANAL / count
	for i in count:
		var along := i if way.x + way.y > 0 else count - 1 - i
		var strip := Rect2i(box.position + Vector2i(along, 0), Vector2i(1, box.size.y)) if way.x != 0 else Rect2i(box.position + Vector2i(0, along), Vector2i(box.size.x, 1))
		_add(strip, from - (SLAB if from > 0 else 0.0), from + each * (i + 0.5), looks, Vector2(way) * each)

func _rail(from: Vector2i, count: int, along_x: bool, level: int) -> void:
	for i in count:
		var tile := (from.y + (0 if along_x else i)) * WIDE + from.x + (i if along_x else 0)
		if along_x:
			rail_z[tile] |= 1 << level
		else:
			rail_x[tile] |= 1 << level

func _unrail(from: Vector2i, count: int, along_x: bool, level: int) -> void:
	for i in count:
		var tile := (from.y + (0 if along_x else i)) * WIDE + from.x + (i if along_x else 0)
		if along_x:
			rail_z[tile] &= ~(1 << level)
		else:
			rail_x[tile] &= ~(1 << level)

## The same box on the other side of the canal.
static func _south(box: Rect2i) -> Rect2i:
	return Rect2i(box.position.x, DEEP - box.end.y, box.size.x, box.size.y)

func _build() -> void:
	solid.resize(WIDE * DEEP)
	style.resize(WIDE * DEEP)
	rail_x.resize(WIDE * DEEP)
	rail_z.resize(WIDE * DEEP)
	rail_x.fill(0)
	rail_z.fill(0)
	_build_street()
	_build_side(false)
	_build_side(true)
	_build_ends()
	_build_crossings()
	_furnish()

func _build_street() -> void:
	# The canal runs down the middle, with stairs at both ends.
	var canal := Rect2i(24, 25, 25, 6)
	for z in DEEP:
		for x in WIDE:
			var at := Vector2i(x, z)
			var edge := x == 0 or z == 0 or x == WIDE - 1 or z == DEEP - 1
			if edge:
				# Windows onto the sea at both ends of the hall, plain walls everywhere else.
				var window := z > 17 and z < 38
				_add(Rect2i(at, Vector2i.ONE), -10, 0, "rock")
				for level in 3:
					_add(Rect2i(at, Vector2i.ONE), UP * level, UP * (level + 1) + (1.0 if level == 2 else 0.0), "glass" if window and level > 0 else "scales")
			elif canal.has_point(at):
				_add(Rect2i(at, Vector2i.ONE), -10, CANAL, "canal")
			elif LIFT.has_point(at):
				_add(Rect2i(at, Vector2i.ONE), -10, -SLAB, "concrete")
				_add(Rect2i(at, Vector2i.ONE), -SLAB, 0, "hidden")
			else:
				var walk := z < 17 or z > 38
				_add(Rect2i(at, Vector2i.ONE), -10, 0, "octagon" if walk or x < 12 or x > 58 else "street")
	_stairs(Rect2i(24, 26, 6, 4), CANAL, Vector2i(-1, 0), "stairs")
	_stairs(Rect2i(43, 26, 6, 4), CANAL, Vector2i(1, 0), "stairs")
	# Two street bridges over the water.
	_add(Rect2i(32, 25, 3, 6), -SLAB, 0, "grate")
	_add(Rect2i(39, 25, 3, 6), -SLAB, 0, "grate")
	for x in [32, 35, 39, 42]:
		_rail(Vector2i(x, 25), 6, false, 0)

const WALLS_NORTH := ["orange", "lime", "brick", "scales", "lilac", "green"]
const WALLS_SOUTH := ["scales", "flesh", "orange", "lilac", "lime", "brick"]
const FLOORS := ["wood", "octagon_hot", "carpet", "marble", "octagon", "wood"]
const SPLITS := [0, 13, 25, 37, 49, 61, 71]

## One long side: shops on the street, a balcony with rooms, and a narrower one above.
func _build_side(south: bool) -> void:
	var flip := func(box: Rect2i) -> Rect2i: return _south(box) if south else box
	var walls: Array = WALLS_SOUTH if south else WALLS_NORTH
	# Floors and the roof.
	_add(flip.call(Rect2i(1, 1, 70, 16)), UP - SLAB, UP, "octagon_hot" if south else "octagon")
	_add(flip.call(Rect2i(1, 1, 70, 14)), UP * 2 - SLAB, UP * 2, "marble" if south else "carpet")
	_add(flip.call(Rect2i(1, 1, 70, 15)), ROOF - SLAB, ROOF, "roof")
	for level in 3:
		var from := UP * level
		var front: int = [12, 11, 10][level]
		var above := from + UP - SLAB
		_add(flip.call(Rect2i(1, front, 70, 1)), from, above, "lilac")
		for i in range(1, 6):
			_add(flip.call(Rect2i(SPLITS[i], 1, 1, front - 1)), from, above, walls[i])
		for i in 6:
			var left: int = SPLITS[i] + 1
			var size: int = SPLITS[i + 1] - left
			var room: Rect2i = flip.call(Rect2i(left, 1, size, front - 1))
			rooms.append({box = room, level = level, wall = walls[(i + level * 2) % 6], floor = FLOORS[(i + level) % 6], south = south, index = i})
			var lined := []
			for x in range(left, left + size):
				lined.append(flip.call(Rect2i(x, front, 1, 1)))
				lined.append(flip.call(Rect2i(x, 0, 1, 1)))
			for z in range(1, front):
				if i == 0:
					lined.append(flip.call(Rect2i(0, z, 1, 1)))
				if i == 5:
					lined.append(flip.call(Rect2i(WIDE - 1, z, 1, 1)))
			for tile: Rect2i in lined:
				var place := tile.position.y * WIDE + tile.position.x
				var skins := style[place]
				var pieces := solid[place]
				for k in skins.size():
					if pieces[k * 4] == from and pieces[k * 4 + 1] >= above - 0.01:
						skins[k] = look(rooms[-1].wall)
				style[place] = skins
			# A wide door, and an open window beside it that you can shoot through.
			var door := left + (1 if (i + level) % 2 else size - 4)
			_cut(flip.call(Rect2i(door, front, 3, 1)), from, from + 3.2)
			var window := left + (5 if (i + level) % 2 else 1)
			_cut(flip.call(Rect2i(window, front, size - 6, 1)), from + 1.1, from + 3)
		# Back rooms join in pairs, so nobody gets cornered.
		for i in [1, 3, 5] if level != 1 else [2, 4]:
			_cut(flip.call(Rect2i(SPLITS[i], 5, 1, 3)), from, from + 3)
	# Pillars under the balconies.
	for x in [6, 14, 31, 42, 55, 66]:
		_add(flip.call(Rect2i(x, 16, 1, 1)), 0, UP - SLAB, "scales")
		if x != 14 and x != 55:
			_add(flip.call(Rect2i(x, 14, 1, 1)), UP, UP * 2 - SLAB, "scales")
			_add(flip.call(Rect2i(x, 14, 1, 1)), UP * 2, ROOF - SLAB, "scales")
	# Rails along the balcony edges.
	_rail(Vector2i(1, 39 if south else 17), 70, true, 1)
	_rail(Vector2i(1, 41 if south else 15), 70, true, 2)

	# Stairs from the street to the balcony, standing in the hall.
	var climb := Rect2i(47, 17, 10, 2) if not south else Rect2i(16, 37, 10, 2)
	var way := Vector2i(1, 0) if not south else Vector2i(-1, 0)
	_stairs(climb, 0, way)
	var landing := Rect2i(57, 17, 3, 2) if not south else Rect2i(13, 37, 3, 2)
	_add(landing, UP - SLAB, UP, "grate")
	_unrail(Vector2i(landing.position.x, 39 if south else 17), 3, true, 1)
	_rail(Vector2i(landing.position.x, 37 if south else 19), 3, true, 1)
	_rail(Vector2i(13 if south else 60, landing.position.y), 2, false, 1)
	# Stairs from the balcony to the top walkway.
	var second := Rect2i(20, 15, 10, 2) if not south else Rect2i(42, 39, 10, 2)
	_stairs(second, UP, -way)
	var top := Rect2i(17, 15, 3, 2) if not south else Rect2i(52, 39, 3, 2)
	_add(top, UP * 2 - SLAB, UP * 2, "grate")
	_unrail(Vector2i(top.position.x, 41 if south else 15), 3, true, 2)
	_rail(Vector2i(top.position.x, 39 if south else 17), 3, true, 2)
	_rail(Vector2i(55 if south else 17, top.position.y), 2, false, 2)
	# A back stair inside one shop on each side.
	var inner: Rect2i = flip.call(Rect2i(50, 1, 10, 2) if south else Rect2i(26, 1, 10, 2))
	_cut(Rect2i(inner.position.x + 4, inner.position.y, 6, 2), UP - SLAB, UP)
	_stairs(inner, 0, Vector2i(1, 0))
	_rail(Vector2i(inner.position.x + 4, 53 if south else 3), 6, true, 1)
	_rail(Vector2i(inner.position.x + 4, inner.position.y), 2, false, 1)

func _build_ends() -> void:
	# The west end: the dock, high above the street, with grand stairs down into the hall.
	_add(Rect2i(1, 17, 11, 22), UP - SLAB, UP, "marble")
	_unrail(Vector2i(1, 17), 11, true, 1)
	_unrail(Vector2i(1, 39), 11, true, 1)
	_stairs(Rect2i(12, 24, 10, 8), 0, Vector2i(-1, 0), "stairs")
	_rail(Vector2i(12, 17), 7, false, 1)
	_rail(Vector2i(12, 32), 7, false, 1)
	_unrail(Vector2i(12, 37), 2, false, 1)
	_add(Rect2i(12, 37, 1, 2), UP - SLAB, UP, "grate")
	for spot in [Vector2i(11, 20), Vector2i(11, 35)]:
		_add(Rect2i(spot, Vector2i.ONE), 0, UP - SLAB, "scales")
	# The east end: two open floors above each other. The boss lives here.
	_add(Rect2i(61, 17, 10, 22), UP - SLAB, UP, "octagon_hot")
	_add(Rect2i(62, 15, 9, 26), UP * 2 - SLAB, UP * 2, "marble")
	_add(Rect2i(62, 15, 9, 26), ROOF - SLAB, ROOF, "roof")
	_unrail(Vector2i(61, 17), 10, true, 1)
	_unrail(Vector2i(61, 39), 10, true, 1)
	_unrail(Vector2i(62, 15), 9, true, 2)
	_unrail(Vector2i(62, 41), 9, true, 2)
	_rail(Vector2i(61, 17), 22, false, 1)
	_rail(Vector2i(62, 15), 26, false, 2)
	_unrail(Vector2i(60, 17), 2, false, 1)
	_add(Rect2i(60, 17, 1, 2), UP - SLAB, UP, "grate")
	_unrail(Vector2i(61, 17), 2, false, 1)
	_rail(Vector2i(60, 19), 1, true, 1)
	for spot in [Vector2i(62, 19), Vector2i(62, 36)]:
		_add(Rect2i(spot, Vector2i.ONE), 0, UP - SLAB, "scales")
		_add(Rect2i(spot, Vector2i.ONE), UP, UP * 2 - SLAB, "scales")
		_add(Rect2i(spot, Vector2i.ONE), UP * 2, ROOF - SLAB, "scales")

func _build_crossings() -> void:
	# A wide bridge on the first floor and a thin one above it.
	_add(Rect2i(28, 17, 4, 22), UP - SLAB, UP, "grate")
	_unrail(Vector2i(28, 17), 4, true, 1)
	_unrail(Vector2i(28, 39), 4, true, 1)
	_rail(Vector2i(28, 17), 22, false, 1)
	_rail(Vector2i(32, 17), 22, false, 1)
	_add(Rect2i(38, 15, 3, 26), UP * 2 - SLAB, UP * 2, "grate")
	_unrail(Vector2i(38, 15), 3, true, 2)
	_unrail(Vector2i(38, 41), 3, true, 2)
	_rail(Vector2i(38, 15), 26, false, 2)
	_rail(Vector2i(41, 15), 26, false, 2)
	# The lift tower stands at the end of the canal. You enter from the west and leave to the east.
	_add(Rect2i(58, 26, 3, 4), UP - SLAB, UP, "grate")
	_add(Rect2i(58, 26, 4, 4), UP * 2 - SLAB, UP * 2, "grate")
	_unrail(Vector2i(61, 26), 4, false, 1)
	_unrail(Vector2i(62, 26), 4, false, 2)
	for level in [1, 2]:
		_rail(Vector2i(58, 26), 3 if level == 1 else 4, true, level)
		_rail(Vector2i(58, 30), 3 if level == 1 else 4, true, level)
	for corner in [Vector2i(53, 25), Vector2i(58, 25), Vector2i(53, 30), Vector2i(58, 30)]:
		_add(Rect2i(corner, Vector2i.ONE), 0, ROOF, "scales")

const STALLS := [Vector2i(14, 20), Vector2i(23, 21), Vector2i(33, 20), Vector2i(41, 21), Vector2i(26, 34), Vector2i(35, 33), Vector2i(43, 34), Vector2i(50, 33)]

func _furnish() -> void:
	# Stalls: a counter you can hide behind and a roof you can stand on.
	for i in STALLS.size():
		var at: Vector2i = STALLS[i]
		_add(Rect2i(at, Vector2i(4, 1)), 0, 1.1, "hidden")
		_add(Rect2i(at + Vector2i(0, -1), Vector2i(4, 3)), 2.65, 2.8, "awning" if i % 2 else "awning_lime")
		props.append(["stall", Vector3(at.x + 2, 0, at.y + 0.5), 0, i])
	var put := func(kind: String, x: int, y: float, z: int, size: Vector2i, tall: float, turn: int, extra := 0) -> void:
		_add(Rect2i(Vector2i(x, z), size), y, y + tall, "hidden")
		props.append([kind, Vector3(x + size.x / 2.0, y, z + size.y / 2.0), turn, extra])
	for i in 6:
		put.call("vending", [3, 22, 44, 9, 34, 61][i], 0, 13 if i < 3 else 42, Vector2i.ONE, 2.1, 2 if i < 3 else 0, i)
	for each in [[20, 0, 23], [21, 0, 23], [51, 0, 22], [52, 0, 36], [30, 0, 36], [64, 0, 22], [65, 0, 22], [64, 0, 33], [4, 0, 22], [5, 0, 34], [66, UP, 33], [66, UP, 21], [65, UP * 2, 20], [66, UP * 2, 35], [8, UP, 19], [8, UP, 36], [40, UP, 13], [18, UP, 42], [46, UP * 2, 12], [25, UP * 2, 43]]:
		put.call("crate", each[0], each[1], each[2], Vector2i.ONE, 1.1, 0, each[0])
	for each in [[38, 0, 18], [12, 0, 35], [9, 0, 28], [60, 0, 24], [60, 0, 31]]:
		put.call("planter", each[0], each[1], each[2], Vector2i.ONE, 0.9, 0, each[0])
	put.call("fish_tank", 37, 0, 36, Vector2i(3, 1), 2.0, 0, 0)
	put.call("fish_tank", 56, UP, 13, Vector2i(3, 1), 2.0, 0, 1)
	put.call("noodle_bar", 65, 0, 26, Vector2i(2, 4), 1.15, 1, 0)
	put.call("statue", 36, CANAL, 27, Vector2i(2, 2), 6.5, 0, 0)
	put.call("reactor_core", 67, UP * 2, 27, Vector2i(2, 2), 3.4, 0, 0)
	# Every room has its own things, along the back wall and out of the way of the doors.
	for i in rooms.size():
		var room: Dictionary = rooms[i]
		var box: Rect2i = room.box
		var y: float = room.level * UP
		var stairwell: bool = (room.index == 4 and room.south or room.index == 2 and not room.south) and room.level < 2
		if stairwell:
			continue
		var back: int = box.end.y - 1 if room.south else box.position.y
		var turn := 2 if room.south else 0
		var kinds: Array = [["arcade", "arcade", "arcade", "arcade"], ["shelf", "shelf", "fridge"], ["tank_tall", "shelf", "tank_tall"], ["washer", "washer", "washer", "washer"], ["shelf", "arcade", "vending"], ["bed", "fridge", "shelf"]][(i * 5 + 2) % 6]
		var x := box.position.x + 1
		for kind in kinds:
			var size := 2 if kind in ["shelf", "bed"] else 1
			if x + size > box.end.x - 1:
				break
			put.call(kind, x, y, back, Vector2i(size, 1), {arcade = 1.9, shelf = 2.2, fridge = 2.0, tank_tall = 2.4, washer = 1.1, vending = 2.1, bed = 0.7}[kind], turn, i + x)
			x += size + (1 if kind != "washer" else 0)
		# A low table in the middle to fight around.
		var middle := Vector2i(box.get_center().x - 1, box.get_center().y)
		put.call("table", middle.x, y, middle.y, Vector2i(2, 1), 0.95, 0, i)

# --- Paths. A node is a place to stand: one top on one tile.

func count() -> int:
	return nodes.size()

func _link() -> void:
	first.resize(WIDE * DEEP)
	many.resize(WIDE * DEEP)
	var lean := PackedVector2Array()
	for tile in WIDE * DEEP:
		first[tile] = nodes.size()
		if LIFT.has_point(Vector2i(tile % WIDE, tile / WIDE)):
			continue
		var pieces := solid[tile]
		for i in range(0, pieces.size(), 4):
			var free := pieces[i + 4] - pieces[i + 1] if i + 4 < pieces.size() else 9.0
			if free >= HEAD and pieces[i + 1] < ROOF - 1:
				nodes.append(Vector3(tile % WIDE + 0.5, pieces[i + 1], tile / WIDE + 0.5))
				lean.append(Vector2(pieces[i + 2], pieces[i + 3]))
		many[tile] = nodes.size() - first[tile]
	links.resize(nodes.size() * 4)
	links.fill(-1)
	for node in nodes.size():
		var tile := _tile(nodes[node].x, nodes[node].z)
		for w in 4:
			var x: int = tile % WIDE + [1, -1, 0, 0][w]
			var z: int = tile / WIDE + [0, 0, 1, -1][w]
			if x < 0 or z < 0 or x >= WIDE or z >= DEEP:
				continue
			var way := Vector2(x - tile % WIDE, z - tile / WIDE)
			var here := nodes[node].y + lean[node].dot(way) / 2
			if _railed(tile, z * WIDE + x, here):
				continue
			for other in range(first[z * WIDE + x], first[z * WIDE + x] + many[z * WIDE + x]):
				if absf(nodes[other].y - lean[other].dot(way) / 2 - here) <= 0.35:
					links[node * 4 + w] = other
	home.resize(nodes.size())
	home.fill(0)
	home = reach_from(node_at(dock))

## Whether a rail stands between two neighbouring tiles at this height.
func _railed(tile: int, other: int, height: float) -> bool:
	var bits := 0
	if other == tile + 1:
		bits = rail_x[other]
	elif other == tile - 1:
		bits = rail_x[tile]
	elif other == tile + WIDE:
		bits = rail_z[other]
	elif other == tile - WIDE:
		bits = rail_z[tile]
	if bits == 0:
		return false
	for level in 3:
		if bits & (1 << level) and height > UP * level - 0.5 and height < UP * level + RAIL - 0.05:
			return true
	return false

## The place on foot that is nearest to here. Someone in the air or on a roof gets the closest one below.
func node_at(place: Vector3) -> int:
	var tx := clampi(int(place.x), 0, WIDE - 1)
	var tz := clampi(int(place.z), 0, DEEP - 1)
	var best := -1
	var tile := tz * WIDE + tx
	for node in range(first[tile], first[tile] + many[tile]):
		if home[node] >= 0 and nodes[node].y <= place.y + 0.7:
			best = node
	if best >= 0:
		return best
	var nearest := INF
	for size in [1, 2, 4, 9, 80]:
		for z in range(maxi(0, tz - size), mini(DEEP, tz + size + 1)):
			for x in range(maxi(0, tx - size), mini(WIDE, tx + size + 1)):
				tile = z * WIDE + x
				for node in range(first[tile], first[tile] + many[tile]):
					if home[node] >= 0:
						var gap := nodes[node] - place
						var far := gap.length_squared() + (30.0 if gap.y > 0.8 else 0.0)
						if far < nearest:
							nearest = far
							best = node
		if best >= 0:
			return best
	return 0

func node_position(node: int) -> Vector3:
	return nodes[node]

## Steps to walk from every node to the goal, or -1 where there is no way.
func reach_from(goal: int) -> PackedInt32Array:
	var steps := PackedInt32Array()
	steps.resize(nodes.size())
	steps.fill(-1)
	steps[goal] = 0
	var queue := PackedInt32Array([goal])
	var head := 0
	while head < queue.size():
		var node := queue[head]
		head += 1
		var next_steps := steps[node] + 1
		for w in range(node * 4, node * 4 + 4):
			var next := links[w]
			if next >= 0 and steps[next] < 0:
				steps[next] = next_steps
				queue.append(next)
	return steps

func next_step(steps: PackedInt32Array, node: int) -> int:
	var best := node
	for w in range(node * 4, node * 4 + 4):
		var next := links[w]
		if next >= 0 and steps[next] >= 0 and (steps[best] < 0 or steps[next] < steps[best]):
			best = next
	return best

## Where to head for right now: as far along the path as you can walk in a straight line.
func ahead(steps: PackedInt32Array, node: int, place: Vector3) -> Vector3:
	var target := next_step(steps, node)
	var best := nodes[target]
	for i in 9:
		var next := next_step(steps, target)
		if next == target:
			break
		target = next
		if i % 2 == 1 and not _straight(place, nodes[target]):
			break
		if i % 2 == 1:
			best = nodes[target]
	return best

func _straight(from: Vector3, to: Vector3) -> bool:
	var gap := Vector3(to.x - from.x, 0, to.z - from.z)
	var pieces := maxi(1, ceili(gap.length() / 0.5))
	var side := gap.normalized().cross(Vector3.UP) * 0.35
	var left := from + side
	var right := from - side
	for i in pieces:
		for foot in 2:
			var at := left if foot == 0 else right
			var next := at + gap / pieces
			var height := ground(next.x, next.z, at.y)
			if height == NOWHERE or _crosses(at, next):
				return false
			next.y = height
			if foot == 0:
				left = next
			else:
				right = next
	return true

const NOWHERE := -100.0

## The height underfoot at a place, or NOWHERE if a walker at that height cannot stand there.
func ground(x: float, z: float, from_height: float) -> float:
	if x < 1 or z < 1 or x > WIDE - 1 or z > DEEP - 1:
		return NOWHERE
	var tx := int(x)
	var tz := int(z)
	if LIFT.has_point(Vector2i(tx, tz)):
		return NOWHERE
	var pieces := solid[tz * WIDE + tx]
	var best := NOWHERE
	for i in range(0, pieces.size(), 4):
		var top := pieces[i + 1] + pieces[i + 2] * (x - tx - 0.5) + pieces[i + 3] * (z - tz - 0.5)
		if absf(top - from_height) <= STEP + 0.1 and (i + 4 >= pieces.size() or pieces[i + 4] - top >= HEAD - 0.1):
			best = top
	return best

func _crosses(from: Vector3, to: Vector3) -> bool:
	var a := _tile(from.x, from.z)
	var b := _tile(to.x, to.z)
	if a == b:
		return false
	if absi(a % WIDE - b % WIDE) + absi(a / WIDE - b / WIDE) == 1:
		return _railed(a, b, from.y)
	var corner := a / WIDE * WIDE + b % WIDE
	var other := b / WIDE * WIDE + a % WIDE
	return _railed(a, corner, from.y) or _railed(corner, b, from.y) or _railed(a, other, from.y) or _railed(other, b, from.y)

## Moves a walker, sliding along anything it cannot climb.
func walk(place: Vector3, by: Vector3) -> Vector3:
	for step in [by, Vector3(by.x, 0, 0), Vector3(0, 0, by.z)]:
		var next: Vector3 = place + step
		var height := ground(next.x, next.z, place.y)
		if height != NOWHERE and not _crosses(place, next):
			next.y = height
			return next
	return place

# --- Where things go.

## Hand-picked places. The number shuffles them.
const MAINS := [Vector3(66.5, UP, 27.5), Vector3(65.5, UP * 2, 31.5), Vector3(66.5, UP * 2, 23.5)]
const SECONDS := [Vector3(18.5, UP, 7.5), Vector3(43.5, UP, 8.5), Vector3(31.5, UP * 2, 7.5), Vector3(19.5, UP, 47.5), Vector3(43.5, UP, 48.5), Vector3(31.5, UP * 2, 48.5), Vector3(55.5, UP * 2, 7.5), Vector3(8.5, UP * 2, 7.5), Vector3(8.5, UP * 2, 48.5), Vector3(55.5, UP * 2, 48.5), Vector3(66.5, UP, 7.5), Vector3(66.5, UP, 47.5)]
const CAMERAS := [Vector3(25.5, UP, 14.5), Vector3(48.5, UP * 2, 13.5), Vector3(35.5, UP, 40.5), Vector3(13.5, UP * 2, 42.5), Vector3(63.5, UP * 2, 17.5)]

func _shuffled(list: Array) -> Array:
	var result := list.duplicate()
	for i in range(result.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var kept = result[i]
		result[i] = result[j]
		result[j] = kept
	return result

func _choose_spots() -> void:
	var used := []
	var take := func(pool: Array, many_of: int, apart: float) -> Array:
		var taken := []
		for spot: Vector3 in pool:
			if taken.size() < many_of and used.all(func(other: Vector3): return other.distance_to(spot) > apart):
				taken.append(spot)
				used.append(spot)
		return taken
	spots = {main = take.call(_shuffled(MAINS), 1, 0)}
	spots.main += take.call(_shuffled(SECONDS), 2, 18)
	spots.bench = [Vector3(9.5, UP, 24.5)]
	used += spots.bench
	spots.camera = take.call(CAMERAS, 5, 0)
	var inside_rooms := []
	for room in rooms:
		for i in 2:
			var spot := _free_in(room.box, room.level * UP)
			if spot != Vector3.ZERO:
				inside_rooms.append(spot)
	inside_rooms = _shuffled(inside_rooms)
	var streets := []
	for i in 40:
		var spot := _free_in(Rect2i(13, 17, 56, 22), 0)
		if spot != Vector3.ZERO:
			streets.append(spot)
	spots.extra = take.call(inside_rooms, 4, 11)
	spots.chest = take.call(inside_rooms, 9, 5)
	spots.idol = take.call(inside_rooms + streets, 2, 4)
	spots.creature = take.call([Vector3(37.5, CANAL, 26.5), Vector3(40.5, CANAL, 28.5)], 1, 2)
	spots.ghost = take.call(streets, 1, 3)
	spots.rival = streets.filter(func(spot: Vector3): return spot.distance_to(dock) > 32)

func _free_in(box: Rect2i, height: float) -> Vector3:
	for i in 30:
		var tile := (box.position.y + rng.randi() % box.size.y) * WIDE + box.position.x + rng.randi() % box.size.x
		for node in range(first[tile], first[tile] + many[tile]):
			if home[node] >= 0 and absf(nodes[node].y - height) < 0.05:
				# Leave room to walk around it.
				var open := 0
				for w in 4:
					open += int(links[node * 4 + w] >= 0)
				if open == 4:
					return nodes[node]
	return Vector3.ZERO

# --- The lift.

func send_lift(level: int) -> void:
	lift_goal = clampi(level, 0, 2)

func lift_waits() -> bool:
	return lift == LIFT_FLOORS[lift_goal]

## Moves the lift. It stops while anyone is under it. Returns how far it moved.
func tick_lift(delta: float, bodies: Array) -> float:
	var before := lift
	var next := move_toward(lift, LIFT_FLOORS[lift_goal], LIFT_SPEED * delta)
	if next < lift:
		for body in bodies:
			if body.place.y < lift - SLAB - 0.05 and body.place.y + body.tall > next - SLAB - 0.05 and Rect2(LIFT).grow(body.radius).has_point(Vector2(body.place.x, body.place.z)):
				return 0
	if next == lift:
		return 0
	lift = next
	for z in range(LIFT.position.y, LIFT.end.y):
		for x in range(LIFT.position.x, LIFT.end.x):
			solid[z * WIDE + x][4] = lift - SLAB
			solid[z * WIDE + x][5] = lift
	return lift - before

func on_lift(place: Vector3) -> bool:
	return Rect2(LIFT).has_point(Vector2(place.x, place.z)) and absf(place.y - lift) < 0.7

# --- Solid things, for bullets, sight and the player.

func _tile(x: float, z: float) -> int:
	return clampi(int(z), 0, DEEP - 1) * WIDE + clampi(int(x), 0, WIDE - 1)

## The highest solid top that something at this height could rest on.
func top_under(place: Vector3) -> float:
	var tile := _tile(place.x, place.z)
	var pieces := solid[tile]
	var best := -10.0
	for i in range(0, pieces.size(), 4):
		if place.y >= pieces[i]:
			best = pieces[i + 1] + pieces[i + 2] * (place.x - tile % WIDE - 0.5) + pieces[i + 3] * (place.z - tile / WIDE - 0.5)
	return best

func covered(place: Vector3) -> bool:
	var pieces := solid[_tile(place.x, place.z)]
	return pieces[pieces.size() - 4] > place.y + 1

func in_hall(place: Vector3) -> bool:
	return place.x > 0 and place.z > 0 and place.x < WIDE and place.z < DEEP

func inside(place: Vector3) -> bool:
	if not in_hall(place):
		return true
	var tile := _tile(place.x, place.z)
	var pieces := solid[tile]
	for i in range(0, pieces.size(), 4):
		if place.y > pieces[i] and place.y < pieces[i + 1] + pieces[i + 2] * (place.x - tile % WIDE - 0.5) + pieces[i + 3] * (place.z - tile / WIDE - 0.5):
			return true
	return false

## Whether a body of this height would be inside something solid.
func blocks(x: float, z: float, feet: float, tall: float) -> bool:
	if x < 0.1 or z < 0.1 or x > WIDE - 0.1 or z > DEEP - 0.1:
		return true
	var tile := _tile(x, z)
	var pieces := solid[tile]
	for i in range(0, pieces.size(), 4):
		if pieces[i] < feet + tall and pieces[i + 1] + pieces[i + 2] * (x - tile % WIDE - 0.5) + pieces[i + 3] * (z - tile / WIDE - 0.5) > feet + STEP:
			return true
	return false

## Whether a rail runs through someone of this width at this height.
func fenced(x: float, z: float, feet: float, wide: float) -> bool:
	return rail_top(x, z, wide, feet + STEP) > feet + STEP

## The top of the rail under or in front of someone, or -10 without one.
func rail_top(x: float, z: float, wide: float, reach: float) -> float:
	var x0 := clampi(int(x - wide), 0, WIDE - 1)
	var x1 := clampi(int(x + wide), 0, WIDE - 1)
	var z0 := clampi(int(z - wide), 0, DEEP - 1)
	var z1 := clampi(int(z + wide), 0, DEEP - 1)
	var bits := 0
	if x0 != x1:
		for tz in range(z0, z1 + 1):
			bits |= rail_x[tz * WIDE + x1]
	if z0 != z1:
		for tx in range(x0, x1 + 1):
			bits |= rail_z[z1 * WIDE + tx]
	if bits == 0:
		return -10
	var best := -10.0
	for level in 3:
		if bits & (1 << level) and reach > UP * level - 0.1:
			best = UP * level + RAIL
	return best

## How far a straight line gets, and which way the thing it hit is facing.
func ray(from: Vector3, way: Vector3, most: float) -> Dictionary:
	var tx := clampi(int(from.x), 0, WIDE - 1)
	var tz := clampi(int(from.z), 0, DEEP - 1)
	var sx := 1 if way.x > 0 else -1
	var sz := 1 if way.z > 0 else -1
	var step_x := absf(1 / way.x) if way.x != 0 else INF
	var step_z := absf(1 / way.z) if way.z != 0 else INF
	var next_x := (tx + (1 if sx > 0 else 0) - from.x) / way.x if way.x != 0 else INF
	var next_z := (tz + (1 if sz > 0 else 0) - from.z) / way.z if way.z != 0 else INF
	var near := 0.0
	var side := -way
	while near < most:
		var far := minf(minf(next_x, next_z), most)
		var pieces := solid[tz * WIDE + tx]
		var y0 := from.y + way.y * near
		var y1 := from.y + way.y * far
		var hit := INF
		var normal := side
		for i in range(0, pieces.size(), 4):
			var bottom := pieces[i]
			var top0 := pieces[i + 1]
			var top1 := top0
			if pieces[i + 2] != 0 or pieces[i + 3] != 0:
				top0 += pieces[i + 2] * (from.x + way.x * near - tx - 0.5) + pieces[i + 3] * (from.z + way.z * near - tz - 0.5)
				top1 += pieces[i + 2] * (from.x + way.x * far - tx - 0.5) + pieces[i + 3] * (from.z + way.z * far - tz - 0.5)
			if y0 > bottom and y0 < top0 - 0.0001:
				return {distance = near, normal = side}
			if y0 >= top0 - 0.0001 and y1 < top1:
				var part := (y0 - top0) / maxf((y0 - top0) + (top1 - y1), 0.00001)
				var at := near + (far - near) * maxf(part, 0)
				if at < hit:
					hit = at
					normal = Vector3.UP
			elif y0 <= bottom and y1 > bottom:
				var at := near + (bottom - y0) / way.y
				if at < hit:
					hit = at
					normal = Vector3.DOWN
		if hit < INF:
			return {distance = hit, normal = normal}
		if far >= most:
			break
		near = far
		if next_x < next_z:
			tx += sx
			next_x += step_x
			side = Vector3(-sx, 0, 0)
		else:
			tz += sz
			next_z += step_z
			side = Vector3(0, 0, -sz)
		if tx < 0 or tz < 0 or tx >= WIDE or tz >= DEEP:
			return {distance = near, normal = side}
	return {distance = most, normal = Vector3.ZERO}

func sees(from: Vector3, to: Vector3) -> bool:
	var gap := to - from
	var length := gap.length()
	return length < 0.1 or ray(from, gap / length, length).distance >= length - 0.05
