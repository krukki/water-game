class_name City
## The market: spheres and capsules of glass and metal on the sea floor, joined by tunnels.
## There is a street and a gallery above it, and a few pools that go deeper.
## The number only decides where the loot, the objective and the people are.
##
## Inside, everything stands on a grid of 1 m tiles. Each tile holds a list of solid pieces from
## bottom to top, four numbers each: bottom, top, and how much the top rises along x and along z
## (for stairs). The last piece is what lies above the glass. The glass itself is exactly round.
## Rails stand on the lines between tiles. They stop feet, but not bullets.

const WIDE := 102
const DEEP := 78
const STEP := 0.6
const SLAB := 0.3
## Height of one floor.
const UP := 5.0
const CANAL := -3.0
const ROOF := 16.0
const RAIL := 1.0
const HEAD := 1.9
const FLOORS := 2
const LIFT := Rect2i(62, 37, 4, 4)
const LIFT_SPEED := 3.2
const LIFT_FLOORS: Array[float] = [0.0, UP]
## Where you call it from, on each floor.
const LIFT_CALLS: Array[Vector3] = [Vector3(60.5, 0, 41.5), Vector3(67.5, UP, 41.5)]
## The line through the middle of the big hall.
const MIDDLE := 39.0
const TUNNEL := 3.3
## The middle of each pool, and how wide it is.
const POOLS := [[Vector2(38, 66), 8.0], [Vector2(56, 65), 4.0]]

var number: int
var rng := RandomNumberGenerator.new()
## Every room is a capsule: all that lies within r of the line from a to b.
## {name, kind: hall or tunnel, a, b, r, floor, glass}
var shells: Array[Dictionary] = []
## Which of them reach into each tile.
var near: Array[PackedByteArray] = []
var solid: Array[PackedFloat32Array] = []
## The looks of each solid piece, in the same order, as a place in STYLES.
var style: Array[PackedByteArray] = []
## One bit for each floor: a rail on the low x side, or on the low z side, of the tile.
var rail_x := PackedInt32Array()
var rail_z := PackedInt32Array()
var dock := Vector3(6.5, UP, 39.5)
## Places by use: main, extra, chest, bench, idol, creature, camera, rival, ghost.
var spots := {}
## Furniture for the view: [kind, middle of its foot, quarter turns, variation]
var props: Array[Array] = []
## The shops: {box, level, wall, floor, south, index}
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

const STYLES := ["rock", "street", "grate", "octagon", "octagon_hot", "marble", "carpet", "wood", "lilac", "orange", "green", "brick", "lime", "scales", "flesh", "shutter", "concrete", "stairs", "counter", "awning", "awning_lime", "hidden", "canal", "roof"]

func _init(from: int) -> void:
	number = from
	rng.seed = hash([from, "market"])
	_build()
	_link()
	_choose_spots()

# --- The capsules.

func _ball(name: String, x: float, z: float, r: float, floor: String, glass := false) -> void:
	shells.append({name = name, kind = "hall", a = Vector3(x, 1.5, z), b = Vector3(x, 1.5, z), r = r, floor = floor, glass = glass})

func _tunnel(from: Vector2, to: Vector2, y := 1.4, r := TUNNEL) -> void:
	shells.append({name = "tunnel %d" % shells.size(), kind = "tunnel", a = Vector3(from.x, y, from.y), b = Vector3(to.x, y, to.y), r = r, floor = "grate", glass = false})

func _add_shells() -> void:
	shells.append({name = "BAZAAR", kind = "hall", a = Vector3(44, 1.5, MIDDLE), b = Vector3(58, 1.5, MIDDLE), r = 14.0, floor = "street", glass = true})
	_ball("DOCKS", 13, MIDDLE, 11, "octagon")
	_ball("REACTOR", 88, MIDDLE, 12.5, "octagon_hot")
	_ball("FOOD COURT", 38, 12, 10.5, "marble", true)
	_ball("ARCADE", 64, 12, 10.5, "octagon_hot")
	_ball("THE SINK", 38, 66, 10.5, "octagon", true)
	_ball("CLINIC", 64, 66, 10.5, "octagon")
	_ball("STORES", 13, 12, 6.5, "octagon")
	_ball("COOLING", 88, 12, 6.5, "octagon")
	_ball("PUMPS", 88, 66, 6.5, "octagon")
	for x in [38.0, 64.0]:
		_tunnel(Vector2(x, 20), Vector2(x, 29))
		_tunnel(Vector2(x, 49), Vector2(x, 58))
	_tunnel(Vector2(21, MIDDLE), Vector2(33, MIDDLE))
	_tunnel(Vector2(69, MIDDLE), Vector2(79, MIDDLE))
	_tunnel(Vector2(46, 12), Vector2(56, 12))
	_tunnel(Vector2(18, 12), Vector2(30, 12))
	_tunnel(Vector2(13, 17), Vector2(13, 31))
	_tunnel(Vector2(72, 12), Vector2(83, 12))
	_tunnel(Vector2(88, 17), Vector2(88, 30))
	_tunnel(Vector2(72, 66), Vector2(83, 66))
	_tunnel(Vector2(88, 48), Vector2(88, 61))
	# A drain between two pools. The only way through is under water.
	_tunnel(Vector2(45, 66), Vector2(57, 66), -2.0, 2.1)
	shells[-1].name = "drain"
	shells[-1].floor = "canal"

## How deep inside one capsule a place is. Below zero it is outside.
static func within(shell: Dictionary, place: Vector3) -> float:
	var a: Vector3 = shell.a
	var along: Vector3 = shell.b - a
	var long := along.length_squared()
	var spot := a if long == 0 else a + along * clampf((place - a).dot(along) / long, 0, 1)
	return shell.r - place.distance_to(spot)

## How far a place is from the nearest glass. Below zero it is out in the sea.
func depth(place: Vector3) -> float:
	var best := -1.0
	if place.x < 0 or place.z < 0 or place.x >= WIDE or place.z >= DEEP:
		return best
	for i in near[int(place.z) * WIDE + int(place.x)]:
		best = maxf(best, within(shells[i], place))
	return best

## How far away the nearest capsule is, seen from above. Below zero you are over or under one.
func gap(x: float, z: float) -> float:
	var best := INF
	for shell in shells:
		best = minf(best, -within(shell, Vector3(x, shell.a.y, z)))
	return best

## The name of the hall around a place, or the nearest one.
func room_at(place: Vector3) -> String:
	var best := -INF
	var name := ""
	for shell in shells:
		if shell.kind == "hall" and within(shell, place) > best:
			best = within(shell, place)
			name = shell.name
	return name

func _roomy(x: float, z: float, feet: float, tall: float, room: float) -> bool:
	return depth(Vector3(x, feet + 0.1, z)) > room and depth(Vector3(x, feet + tall, z)) > room

# --- The building.

static func look(name: String) -> int:
	return STYLES.find(name)

func _add(box: Rect2i, bottom: float, top: float, looks: String, rise := Vector2.ZERO) -> void:
	var kind := look(looks)
	for z in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var tile := z * WIDE + x
			if near[tile].is_empty():
				continue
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
		_add(strip, from, from + each * (i + 0.5), looks, Vector2(way) * each)

func _build() -> void:
	_add_shells()
	solid.resize(WIDE * DEEP)
	style.resize(WIDE * DEEP)
	near.resize(WIDE * DEEP)
	rail_x.resize(WIDE * DEEP)
	rail_z.resize(WIDE * DEEP)
	rail_x.fill(0)
	rail_z.fill(0)
	for z in DEEP:
		for x in WIDE:
			_ground_tile(x, z)
	_build_docks()
	_build_bazaar()
	_build_sides()
	_build_pools()
	_build_reactor()
	_add_rails()
	_furnish()

## The floor of a tile, and whatever closes it from above. Out in the sea everything is solid.
func _ground_tile(x: int, z: int) -> void:
	var tile := z * WIDE + x
	var reach := PackedByteArray()
	var roof := -INF
	var most := -INF
	var base := "hidden"
	var low := 0.0
	for i in shells.size():
		var shell := shells[i]
		var middle := within(shell, Vector3(x + 0.5, shell.a.y, z + 0.5))
		if middle < -0.71:
			continue
		reach.append(i)
		var across: float = maxf(0, shell.r - middle - 0.71)
		roof = maxf(roof, shell.a.y + sqrt(maxf(0, shell.r * shell.r - across * across)))
		# Halls lay their floor over the ends of the tunnels.
		var claim := middle + (100.0 if shell.kind == "hall" and middle > 0 else 0.0)
		if claim > most:
			most = claim
			base = shell.floor
			low = CANAL if shell.name == "drain" else 0.0
	near[tile] = reach
	if reach.is_empty():
		solid[tile] = PackedFloat32Array([-12, 60, 0, 0])
		style[tile] = PackedByteArray([look("hidden")])
		return
	solid[tile] = PackedFloat32Array([-12, low, 0, 0, roof, 60, 0, 0])
	style[tile] = PackedByteArray([look(base), look("hidden")])

func _dig(box: Rect2i, looks := "canal") -> void:
	_cut(box, CANAL, 0)
	for z in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var tile := z * WIDE + x
			if not near[tile].is_empty():
				style[tile][0] = look(looks)

## You arrive high up, and look down over the crates.
func _build_docks() -> void:
	_add(Rect2i(1, 27, 9, 25), UP - SLAB, UP, "marble")
	_stairs(Rect2i(10, 36, 10, 6), 0, Vector2i(-1, 0))
	for z in [33, 45]:
		_add(Rect2i(9, z, 1, 1), 0, UP - SLAB, "scales")

const WALLS := ["orange", "lime", "brick", "scales", "lilac", "flesh", "green"]
const INSIDES := ["wood", "octagon_hot", "carpet", "marble"]

## A shop under a gallery. The box has its walls in it, and the front looks at the street.
func _shop(box: Rect2i, south: bool) -> void:
	var i := rooms.size()
	var wall: String = WALLS[i % WALLS.size()]
	var top := UP - SLAB
	var front := box.position.y if south else box.end.y - 1
	var back := box.end.y - 1 if south else box.position.y
	_add(Rect2i(box.position.x, front, box.size.x, 1), 0, top, "lilac")
	_add(Rect2i(box.position.x, back, box.size.x, 1), 0, top, wall)
	for x in [box.position.x, box.end.x - 1]:
		_add(Rect2i(x, box.position.y + 1, 1, box.size.y - 2), 0, top, wall)
	var room := Rect2i(box.position + Vector2i.ONE, box.size - Vector2i(2, 2))
	for z in range(room.position.y, room.end.y):
		for x in range(room.position.x, room.end.x):
			style[z * WIDE + x][0] = look(INSIDES[i % INSIDES.size()])
	# A wide door, and an open window beside it that you can shoot through.
	_cut(Rect2i(room.position.x + (0 if i % 2 else room.size.x - 3), front, 3, 1), 0, 3.2)
	_cut(Rect2i(room.position.x + (4 if i % 2 else 0), front, room.size.x - 4, 1), 1.1, 3)
	rooms.append({box = room, level = 0, wall = wall, floor = INSIDES[i % INSIDES.size()], south = south, index = i})

func _build_bazaar() -> void:
	for x in [42, 52]:
		_shop(Rect2i(x, 27, 8, 5), false)
		_shop(Rect2i(x, 46, 8, 5), true)
	# A gallery on both sides, open to the hall, and one across the east end where the lift stops.
	_add(Rect2i(30, 25, 42, 9), UP - SLAB, UP, "octagon")
	_add(Rect2i(30, 44, 42, 9), UP - SLAB, UP, "octagon_hot")
	_add(Rect2i(66, 34, 6, 10), UP - SLAB, UP, "grate")
	_add(Rect2i(49, 34, 4, 10), UP - SLAB, UP, "grate")
	_stairs(Rect2i(42, 34, 10, 2), 0, Vector2i(-1, 0))
	_add(Rect2i(39, 34, 3, 2), UP - SLAB, UP, "grate")
	_stairs(Rect2i(50, 42, 10, 2), 0, Vector2i(1, 0))
	_add(Rect2i(60, 42, 3, 2), UP - SLAB, UP, "grate")
	for x in [33, 42, 51, 60, 67]:
		for z in [33, 44]:
			_add(Rect2i(x, z, 1, 1), 0, UP - SLAB, "scales")
	for z in [36, 41]:
		_add(Rect2i(61, z, 1, 1), 0, UP + 4.4, "scales")
		_add(Rect2i(66, z, 1, 1), 0, UP - SLAB, "scales")
		_add(Rect2i(66, z, 1, 1), UP, UP + 4.4, "scales")
	# The lift is a piece of its own, so that it can move.
	_cut(LIFT, -SLAB, 0)
	_add(LIFT, -SLAB, 0, "hidden")

## The balls around the big hall. Each has half a floor above the street.
func _build_sides() -> void:
	_shop(Rect2i(34, 3, 8, 5), false)
	_add(Rect2i(27, 1, 23, 9), UP - SLAB, UP, "wood")
	_stairs(Rect2i(33, 10, 10, 2), 0, Vector2i(-1, 0))
	_add(Rect2i(30, 10, 3, 2), UP - SLAB, UP, "grate")
	_shop(Rect2i(60, 3, 8, 5), false)
	_add(Rect2i(53, 1, 23, 9), UP - SLAB, UP, "carpet")
	_stairs(Rect2i(59, 10, 10, 2), 0, Vector2i(1, 0))
	_add(Rect2i(69, 10, 3, 2), UP - SLAB, UP, "grate")
	_shop(Rect2i(60, 71, 8, 5), true)
	_add(Rect2i(53, 69, 23, 9), UP - SLAB, UP, "marble")
	_stairs(Rect2i(62, 67, 10, 2), 0, Vector2i(-1, 0))
	_add(Rect2i(59, 67, 3, 2), UP - SLAB, UP, "grate")

## Two pools with a drain between them. This is where you need your helmet.
func _build_pools() -> void:
	for z in range(55, 78):
		for x in range(27, 50):
			if Vector2(x + 0.5 - 38, z + 0.5 - 66).length() < 8.2:
				_dig(Rect2i(x, z, 1, 1))
	_stairs(Rect2i(36, 58, 4, 6), CANAL, Vector2i(0, -1))
	_stairs(Rect2i(36, 68, 4, 6), CANAL, Vector2i(0, 1))
	# The drain comes out here, and opens through the wall of the pool.
	_dig(Rect2i(45, 64, 4, 4))
	_add(Rect2i(45, 63, 4, 6), -SLAB, 0, "grate")
	_dig(Rect2i(53, 61, 5, 9))
	_dig(Rect2i(58, 62, 6, 4))
	_stairs(Rect2i(58, 62, 6, 4), CANAL, Vector2i(1, 0))

func _build_reactor() -> void:
	_add(Rect2i(88, 26, 14, 26), UP - SLAB, UP, "octagon_hot")
	_stairs(Rect2i(78, 32, 10, 2), 0, Vector2i(1, 0))
	_stairs(Rect2i(78, 44, 10, 2), 0, Vector2i(1, 0))
	for z in [34, 43]:
		_add(Rect2i(88, z, 1, 1), 0, UP - SLAB, "scales")

## The height of the top at this level on the side of a tile that looks one way, or far below.
func _side(x: int, z: int, way: Vector2, level: float) -> float:
	var pieces := solid[z * WIDE + x]
	var best := NOWHERE
	for i in range(0, pieces.size(), 4):
		var height := pieces[i + 1] + (pieces[i + 2] * way.x + pieces[i + 3] * way.y) / 2
		if absf(height - level) < STEP:
			best = maxf(best, height)
	return best

## Rails along every edge that you could walk off.
func _add_rails() -> void:
	for level in FLOORS:
		var height := UP * level
		for z in range(1, DEEP):
			for x in range(1, WIDE):
				for way: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
					var before := Vector2i(x, z) - way
					if near[z * WIDE + x].is_empty() or near[before.y * WIDE + before.x].is_empty() or LIFT.has_point(Vector2i(x, z)) or LIFT.has_point(before):
						continue
					var here := _side(x, z, -Vector2(way), height)
					var there := _side(before.x, before.y, Vector2(way), height)
					# One side is this floor, and the other is a drop.
					if maxf(here, there) != height or minf(here, there) != NOWHERE or _wall_at(x, z, height) or _wall_at(before.x, before.y, height):
						continue
					if way.x:
						rail_x[z * WIDE + x] |= 1 << level
					else:
						rail_z[z * WIDE + x] |= 1 << level

func _wall_at(x: int, z: int, height: float) -> bool:
	var pieces := solid[z * WIDE + x]
	for i in range(0, pieces.size(), 4):
		if pieces[i] < height + 0.5 and pieces[i + 1] > height + 0.5 and pieces[i + 2] == 0 and pieces[i + 3] == 0:
			return true
	return false

const STALLS := [Vector2i(36, 38), Vector2i(45, 38), Vector2i(54, 39), Vector2i(36, 15), Vector2i(60, 16), Vector2i(66, 60)]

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
	for each in [[50, 28, 0], [51, 49, 2], [31, 5, 0], [44, 5, 0], [57, 5, 0], [70, 5, 0], [58, 72, 2], [69, 72, 2], [11, 8, 0], [86, 8, 0], [90, 69, 2]]:
		put.call("vending", each[0], 0, each[1], Vector2i.ONE, 2.1, each[2], each[0])
	for each in [[21, 0, 34], [20, 0, 34], [20, 0, 44], [5, 0, 36], [5, 0, 42], [6, 0, 42], [15, 0, 47], [8, UP, 32], [8, UP, 46], [16, 0, 9], [9, 0, 14], [34, 0, 35], [35, 0, 43], [59, 0, 35], [48, 0, 42], [38, UP, 29], [55, UP, 27], [46, UP, 50], [63, UP, 48], [69, UP, 36],
			[41, UP, 6], [33, UP, 7], [60, UP, 7], [67, UP, 6], [67, UP, 73], [60, UP, 72], [84, 0, 10], [92, 0, 14], [85, 0, 69], [91, 0, 63], [81, 0, 36], [82, 0, 36], [81, 0, 42], [92, UP, 31], [96, UP, 35], [92, UP, 47], [97, UP, 43]]:
		put.call("crate", each[0], each[1], each[2], Vector2i.ONE, 1.1, 0, each[0])
	for each in [[18, 0, 31], [18, 0, 46], [46, 0, 43], [57, 0, 35], [31, 0, 16], [44, 0, 16], [71, 0, 16], [57, 0, 17], [70, 0, 61], [86, 0, 63]]:
		put.call("planter", each[0], each[1], each[2], Vector2i.ONE, 0.9, 0, each[0])
	put.call("fish_tank", 47, UP, 31, Vector2i(3, 1), 2.0, 0, 0)
	put.call("fish_tank", 55, UP, 46, Vector2i(3, 1), 2.0, 0, 1)
	put.call("noodle_bar", 37, UP, 3, Vector2i(2, 4), 1.15, 1, 0)
	put.call("statue", 37, CANAL, 65, Vector2i(2, 2), 6.5, 0, 0)
	put.call("reactor_core", 94, 0, 38, Vector2i(2, 2), 3.4, 0, 0)
	for x in [62, 64, 66]:
		put.call("arcade", x, UP, 4, Vector2i.ONE, 1.9, 0, x)
	for x in [61, 63, 65, 67]:
		put.call("tank_tall", x, UP, 72, Vector2i.ONE, 2.4, 2, x)
	# Every shop has its own things, along the back wall and out of the way of the door.
	for i in rooms.size():
		var room: Dictionary = rooms[i]
		var box: Rect2i = room.box
		var back: int = box.end.y - 1 if room.south else box.position.y
		var turn := 2 if room.south else 0
		var kinds: Array = [["shelf", "shelf", "fridge"], ["washer", "washer", "washer", "washer"], ["bed", "fridge", "shelf"], ["shelf", "arcade", "vending"], ["shelf", "fridge", "shelf"], ["arcade", "arcade", "arcade"], ["tank_tall", "bed", "tank_tall"]][i]
		var x := box.position.x
		for kind in kinds:
			var size := 2 if kind in ["shelf", "bed"] else 1
			if x + size > box.end.x:
				break
			put.call(kind, x, 0, back, Vector2i(size, 1), {arcade = 1.9, shelf = 2.2, fridge = 2.0, tank_tall = 2.4, washer = 1.1, vending = 2.1, bed = 0.7}[kind], turn, i + x)
			x += size + (1 if kind in ["arcade", "tank_tall"] else 0)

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
			if free >= HEAD and pieces[i + 1] < ROOF and _roomy(tile % WIDE + 0.5, tile / WIDE + 0.5, pieces[i + 1], 1.8, 0.42):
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
	for level in FLOORS:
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
	return best if best == NOWHERE or _roomy(x, z, best, 1.8, 0.4) else NOWHERE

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
const MAINS := [Vector3(95.5, UP, 39.5), Vector3(93.5, UP, 46.5), Vector3(93.5, UP, 32.5)]
const SECONDS := [Vector3(42.5, UP, 5.5), Vector3(33.5, UP, 5.5), Vector3(58.5, UP, 5.5), Vector3(69.5, UP, 7.5), Vector3(58.5, UP, 71.5), Vector3(69.5, UP, 71.5), Vector3(37.5, UP, 31.5), Vector3(53.5, UP, 30.5), Vector3(64.5, UP, 31.5), Vector3(37.5, UP, 46.5), Vector3(49.5, UP, 48.5), Vector3(65.5, UP, 46.5)]
const CAMERAS := [Vector3(47.5, UP, 32.5), Vector3(58.5, UP, 45.5), Vector3(38.5, UP, 8.5), Vector3(65.5, UP, 70.5), Vector3(90.5, UP, 37.5)]
## Where loot can lie, apart from the shops: a box and the height of its floor.
const YARDS := [[Rect2i(30, 3, 16, 7), UP], [Rect2i(56, 3, 16, 7), UP], [Rect2i(56, 69, 16, 7), UP], [Rect2i(34, 27, 34, 6), UP], [Rect2i(34, 45, 34, 6), UP], [Rect2i(31, 60, 14, 12), CANAL], [Rect2i(53, 61, 5, 9), CANAL],
	[Rect2i(30, 12, 16, 8), 0.0], [Rect2i(56, 12, 16, 8), 0.0], [Rect2i(60, 57, 12, 9), 0.0], [Rect2i(9, 8, 8, 8), 0.0], [Rect2i(84, 8, 8, 8), 0.0], [Rect2i(84, 62, 8, 8), 0.0], [Rect2i(28, 58, 20, 16), 0.0]]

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
	spots.bench = [Vector3(7.5, UP, 34.5)]
	used += spots.bench
	spots.camera = take.call(CAMERAS, 5, 0)
	var inside_rooms := []
	for room in rooms:
		for i in 2:
			var spot := _free_in(room.box, room.level * UP)
			if spot != Vector3.ZERO:
				inside_rooms.append(spot)
	for yard in YARDS:
		for i in 2:
			var spot := _free_in(yard[0], yard[1])
			if spot != Vector3.ZERO:
				inside_rooms.append(spot)
	inside_rooms = _shuffled(inside_rooms)
	var streets := []
	for i in 40:
		var spot := _free_in([Rect2i(32, 32, 38, 14), Rect2i(30, 12, 16, 8), Rect2i(56, 12, 16, 8), Rect2i(78, 34, 10, 10)][i % 4], 0)
		if spot != Vector3.ZERO:
			streets.append(spot)
	spots.extra = take.call(inside_rooms, 4, 11)
	spots.chest = take.call(inside_rooms, 9, 5)
	spots.idol = take.call(inside_rooms + streets, 2, 4)
	spots.creature = take.call([Vector3(33.5, CANAL, 68.5), Vector3(42.5, CANAL, 63.5)], 1, 2)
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
	lift_goal = clampi(level, 0, FLOORS - 1)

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

## Whether there is a floor or a roof overhead. The glass does not count.
## The part of the bazaar under the pipes that burst.
const LEAK := Rect2(37, 32, 28, 14)

func leaks(place: Vector3) -> bool:
	return LEAK.has_point(Vector2(place.x, place.z)) and not covered(place)

func covered(place: Vector3) -> bool:
	var pieces := solid[_tile(place.x, place.z)]
	return pieces.size() >= 8 and pieces[pieces.size() - 8] > place.y + 1

func inside(place: Vector3) -> bool:
	if depth(place) < 0:
		return true
	var tile := _tile(place.x, place.z)
	var pieces := solid[tile]
	for i in range(0, pieces.size(), 4):
		if place.y > pieces[i] and place.y < pieces[i + 1] + pieces[i + 2] * (place.x - tile % WIDE - 0.5) + pieces[i + 3] * (place.z - tile / WIDE - 0.5):
			return true
	return false

## Whether a body of this height would be inside something solid.
func blocks(x: float, z: float, feet: float, tall: float) -> bool:
	if not _roomy(x, z, feet, tall, 0.02):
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
	for level in FLOORS:
		if bits & (1 << level) and reach > UP * level - 0.1:
			best = UP * level + RAIL
	return best

## How far a straight line gets, and which way the thing it hit is facing.
func ray(from: Vector3, way: Vector3, most: float) -> Dictionary:
	var hit := _tile_ray(from, way, most)
	if depth(from + way * hit.distance) >= 0:
		return hit
	# It left through the glass, somewhere on the way.
	var inner := 0.0
	var outer: float = hit.distance
	for i in 14:
		var half := (inner + outer) / 2
		if depth(from + way * half) >= 0:
			inner = half
		else:
			outer = half
	var at := from + way * inner
	var best := -INF
	var normal := -way
	for shell in shells:
		var deep := within(shell, at)
		if deep > best:
			best = deep
			var along: Vector3 = shell.b - shell.a
			var long := along.length_squared()
			var spot: Vector3 = shell.a if long == 0 else shell.a + along * clampf((at - shell.a).dot(along) / long, 0, 1)
			normal = (spot - at).normalized()
	return {distance = inner, normal = normal}

## The same, for everything that stands on the grid.
func _tile_ray(from: Vector3, way: Vector3, most: float) -> Dictionary:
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
