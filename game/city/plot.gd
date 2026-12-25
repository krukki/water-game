class_name Plot
## The drawing board of one hall or one tunnel. Everything is drawn in its own tiles, from a corner at 0, 0,
## and lands in the market turned and mirrored as the layout wants it.
## Shapes are laid at once. All that stands inside waits until every shape is known.

var city: City
## Where the corner lies, and which way x and z run in the market.
var origin: Vector2i
var ax: Vector2i
var az: Vector2i
var name := ""
## Which hall it is, or -1 for a tunnel.
var hall := -1
var waiting: Array[Callable] = []
## Places for things: each chest has a list of its own places, of which the number picks one.
var chests: Array[PackedVector3Array] = []
var goals := PackedVector3Array()
var bench := PackedVector3Array()
var creatures := PackedVector3Array()
var boss := Vector3.ZERO

func _init(in_city: City, called: String, corner: Vector2i, x_way := Vector2i.RIGHT, z_way := Vector2i.DOWN) -> void:
	city = in_city
	name = called
	origin = corner
	ax = x_way
	az = z_way
	city.boards.append(self)

# --- From its own tiles to those of the market.

func box(x: int, z: int, wide: int, deep: int) -> Rect2i:
	var a := origin + ax * x + az * z
	var b := origin + ax * (x + wide) + az * (z + deep)
	return Rect2i(mini(a.x, b.x), mini(a.y, b.y), absi(a.x - b.x), absi(a.y - b.y))

func at(place: Vector3) -> Vector3:
	return Vector3(origin.x + ax.x * place.x + az.x * place.z, place.y, origin.y + ax.y * place.x + az.y * place.z)

func way(from: Vector2i) -> Vector2i:
	return ax * from.x + az * from.y

## In how many quarter turns something looks that way. Without a turn it looks along z.
static func turn_to(out: Vector2i) -> int:
	return {Vector2i(0, 1): 0, Vector2i(1, 0): 1, Vector2i(0, -1): 2, Vector2i(-1, 0): 3}[out]

# --- The shapes.

func capsule(from: Vector2, to: Vector2, r: float, floor: String, more := {}) -> void:
	var y: float = more.get("y", 1.5)
	var shell := {name = name, kind = "hall", a = at(Vector3(from.x, y, from.y)), b = at(Vector3(to.x, y, to.y)), r = r, floor = floor, glass = false, low = 0.0}
	shell.merge(more, true)
	city.shells.append(shell)

func ball(r: float, floor: String, glass := false, more := {}) -> void:
	var all := {glass = glass}
	all.merge(more)
	capsule(Vector2(14, 14), Vector2(14, 14), r, floor, all)

## A block without windows. The walls are one tile thick and lie inside the box.
func room(x: int, z: int, wide: int, deep: int, tall: float, walls: String, floor: String, more := {}) -> void:
	var under: float = more.get("under", -8.0)
	var low: float = more.get("low", 0.0)
	var over := low + tall + City.SLAB
	var there := box(x, z, wide, deep)
	var middle := Vector3(there.get_center().x, (under + over) / 2, there.get_center().y)
	middle.x = there.position.x + there.size.x / 2.0
	middle.z = there.position.y + there.size.y / 2.0
	var shell := {name = name, kind = "hall", a = middle, b = middle, half = Vector3(there.size.x / 2.0, (over - under) / 2, there.size.y / 2.0), r = minf(there.size.x, there.size.y) / 2.0, floor = floor, glass = false, low = low}
	shell.merge(more, true)
	city.shells.append(shell)
	var tunnel: bool = shell.kind == "tunnel"
	if not tunnel:
		_carry(Rect2(x + 1, z + 1, wide - 2, deep - 2), low + tall)
	waiting.append(func():
		for each in [Rect2i(there.position, Vector2i(there.size.x, 1)), Rect2i(there.position + Vector2i(0, there.size.y - 1), Vector2i(there.size.x, 1)), Rect2i(there.position + Vector2i(0, 1), Vector2i(1, there.size.y - 2)), Rect2i(there.position + Vector2i(there.size.x - 1, 1), Vector2i(1, there.size.y - 2))]:
			if tunnel and each.size[0 if ax.y == 0 else 1] == 1:
				continue
			city.raise(each, low, low + tall, walls, tunnel)
		city.raise(there, low + tall, over, "roof", tunnel))

## What carries the roof of a room: beams across, a post in every corner, and pipes along two of the walls.
func _carry(inner: Rect2, top: float) -> void:
	var across := inner.size.x >= inner.size.y
	var long := maxf(inner.size.x, inner.size.y)
	var spot := func(along: float, aside: float, y: float) -> Vector3:
		return Vector3(inner.position.x + (along if across else aside), y, inner.position.y + (aside if across else along))
	var wide := minf(inner.size.x, inner.size.y)
	var many := int(long / 5.5)
	for i in many:
		var along := (i + 0.5) * long / many
		beam(spot.call(along, 0, top - 0.17), spot.call(along, wide, top - 0.17), 0.42)
	for aside: float in [0.12, wide - 0.12]:
		beam(spot.call(0, aside, top - 0.3), spot.call(long, aside, top - 0.3), 0.36)
		for k in 2:
			var inward := (0.42 + k * 0.4) * (1 if aside < 1 else -1)
			beam(spot.call(0, aside + inward, top - 0.62), spot.call(long, aside + inward, top - 0.62), 0.26 - k * 0.08, true)
		for along: float in [0.12, long - 0.12]:
			beam(spot.call(along, aside, top - 0.1), spot.call(along + 0.001, aside, 0), 0.36)
			var foot := at(spot.call(along, aside, 0))
			city.posts.append([Rect2(foot.x - 0.25, foot.z - 0.25, 0.5, 0.5), 0.0, top])

# --- What stands in them.

func later(what: Callable) -> void:
	waiting.append(what)

## A solid piece from one height to another.
func block(x: int, z: int, wide: int, deep: int, from: float, to: float, looks: String) -> void:
	later(func(): city.raise(box(x, z, wide, deep), from, to, looks))

## Freight: a solid box with a steel frame, and its number on the longest side.
func container(x: int, z: int, wide: int, deep: int, y: float, looks: String, tall := 2.7) -> void:
	block(x, z, wide, deep, y, y + tall, looks)
	var a := Vector3(x, y + 0.06, z)
	var b := Vector3(x + wide, y + tall - 0.04, z + deep)
	for level: float in [a.y, b.y]:
		for side: float in [a.z, b.z]:
			beam(Vector3(a.x, level, side), Vector3(b.x, level, side), 0.16)
		for side: float in [a.x, b.x]:
			beam(Vector3(side, level, a.z), Vector3(side, level, b.z), 0.16)
	for cx: float in [a.x, b.x]:
		for cz: float in [a.z, b.z]:
			beam(Vector3(cx, a.y, cz), Vector3(cx + 0.001, b.y, cz), 0.18)
	var text: String = ["EEL 07", "BRINE 12", "TEETH", "THIS SIDE UP", "NOT FOOD", "FOOD", "DAMP 44", "LOST 3"][(x * 3 + z * 5 + int(y)) % 8]
	var middle := (a + b) / 2
	if wide >= deep:
		for side in [Vector2i(0, 1), Vector2i(0, -1)]:
			words(text, Vector3(middle.x, middle.y, (b.z if side.y > 0 else a.z) + side.y * 0.05), side)
	else:
		for side in [Vector2i(1, 0), Vector2i(-1, 0)]:
			words(text, Vector3((b.x if side.x > 0 else a.x) + side.x * 0.05, middle.y, middle.z), side)

## A floor you can walk on and under.
func deck(x: int, z: int, wide: int, deep: int, looks: String, y := City.UP) -> void:
	later(func():
		for k in deep:
			for i in wide:
				_lay(x + i, z + k, y, looks))

## One tile of a floor. A hall lays none outside its own walls, where a tunnel may have its own.
func _lay(x: int, z: int, y: float, looks: String) -> void:
	var there := box(x, z, 1, 1)
	if hall >= 0:
		var middle := Vector3(there.position.x + 0.5, y, there.position.y + 0.5)
		if not city.shells.any(func(shell): return shell.get("hall", -1) == hall and City.within(shell, middle) > -0.75):
			return
	city.raise(there, y - City.SLAB, y, looks)

## A floor over every tile whose distance to the middle lies between two numbers.
func ring(from: float, to: float, looks: String, y := City.UP, middle := Vector2(14, 14)) -> void:
	later(func():
		for z in range(floori(middle.y - to), ceili(middle.y + to)):
			for x in range(floori(middle.x - to), ceili(middle.x + to)):
				var far := Vector2(x + 0.5, z + 0.5).distance_to(middle)
				if far >= from and far < to:
					_lay(x, z, y, looks))

func cut(x: int, z: int, wide: int, deep: int, from: float, to: float) -> void:
	later(func(): city.cut(box(x, z, wide, deep), from, to))

func paint(x: int, z: int, wide: int, deep: int, looks: String) -> void:
	later(func(): city.paint(box(x, z, wide, deep), looks))

## A hole in the ground.
func pit(x: int, z: int, wide: int, deep: int, y := City.CANAL, looks := "canal") -> void:
	later(func(): city.dig(box(x, z, wide, deep), y, looks))

func round_pit(middle: Vector2, r: float, y := City.CANAL, looks := "canal") -> void:
	later(func():
		for z in range(floori(middle.y - r), ceili(middle.y + r)):
			for x in range(floori(middle.x - r), ceili(middle.x + r)):
				if Vector2(x + 0.5, z + 0.5).distance_to(middle) < r:
					city.dig(box(x, z, 1, 1), y, looks))

## Tells the view and the ears where deep water is.
func pool(middle: Vector2, r: float) -> void:
	var there := at(Vector3(middle.x, 0, middle.y))
	city.pools.append([Vector2(there.x, there.z), r])

## A flight of stairs over a box, climbing towards one side. You can walk under it, unless it stands on something
## that begins at base.
func stairs(x: int, z: int, wide: int, deep: int, up: Vector2i, from := 0.0, to := City.UP, base := INF) -> void:
	later(func(): city.climb(box(x, z, wide, deep), from, to, way(up), base))

## No rails around these tiles: a place to jump down.
func open(x: int, z: int, wide: int, deep: int) -> void:
	later(func(): city.leave_open(box(x, z, wide, deep)))

## Four thin pillars, or any number of them.
func pillars(spots: Array, from := 0.0, to := City.UP - City.SLAB, looks := "scales") -> void:
	for spot in spots:
		block(spot[0], spot[1], 1, 1, from, to, looks)

func put(kind: String, x: int, y: float, z: int, out := Vector2i(0, 1), size := Vector2i.ONE, tall := 1.1, extra := 0) -> void:
	later(func():
		var there := box(x, z, size.x, size.y)
		city.raise(there, y, y + tall, "hidden")
		city.props.append([kind, Vector3(there.position.x + there.size.x / 2.0, y, there.position.y + there.size.y / 2.0), turn_to(way(out)), extra + x + z * 3, there]))

const TALL := {crate = 1.1, planter = 0.9, vending = 2.1, arcade = 1.9, shelf = 2.2, fridge = 2.0, tank_tall = 2.4, washer = 1.1, bed = 0.7, jukebox = 1.6, table = 0.8, sofa = 0.8, fish_tank = 2.0, mirror = 2.0, van = 1.7, barrier = 1.1, scooter = 1.1}
const LONG := {shelf = 2, bed = 2, sofa = 2, fish_tank = 3, van = 4, barrier = 2, scooter = 2}
const DEEP := {van = 2}

## The same thing in several places: [x, z] or [x, z, height].
func many(kind: String, spots: Array, out := Vector2i(0, 1)) -> void:
	var size := Vector2i(LONG.get(kind, 1), DEEP.get(kind, 1))
	if out.x != 0:
		size = Vector2i(size.y, size.x)
	for spot in spots:
		put(kind, spot[0], spot[2] if spot.size() > 2 else 0.0, spot[1], out, size, TALL[kind])

## A counter to hide behind, and a roof you can stand on.
func stall(x: int, z: int, along_x := true) -> void:
	later(func():
		var i := city.props.size()
		city.raise(box(x, z, 4 if along_x else 1, 1 if along_x else 4), 0, 1.1, "hidden")
		city.raise(box(x - (0 if along_x else 1), z - (1 if along_x else 0), 4 if along_x else 3, 3 if along_x else 4), 2.65, 2.8, "awning" if i % 2 else "awning_lime")
		city.props.append(["stall", at(Vector3(x + (2.0 if along_x else 0.5), 0, z + (0.5 if along_x else 2.0))), turn_to(way(Vector2i(0, 1) if along_x else Vector2i(1, 0))), i, box(x, z, 4 if along_x else 1, 1 if along_x else 4)]))

const WALLS := ["orange", "lime", "brick", "scales", "lilac", "flesh", "green"]
const INSIDES := ["wood", "octagon_hot", "carpet", "marble"]
const GOODS := [["shelf", "shelf", "fridge"], ["washer", "washer", "washer", "washer"], ["bed", "fridge", "shelf"], ["shelf", "arcade", "vending"], ["shelf", "fridge", "shelf"], ["arcade", "arcade", "arcade"], ["tank_tall", "bed", "tank_tall"]]

## A shop with its front towards one side: a wide door, and an open window beside it that you can shoot through.
func shop(x: int, z: int, wide: int, deep: int, out: Vector2i, y := 0.0) -> void:
	var i := city.rooms.size()
	var wall: String = WALLS[i % WALLS.size()]
	var inside: String = INSIDES[i % INSIDES.size()]
	var top := y + City.UP - City.SLAB
	# Seen from the front: how long it is, how deep, and a box in those measures.
	var long := wide if out.y != 0 else deep
	var far := deep if out.y != 0 else wide
	var part := func(from: int, back: int, many_long: int, many_deep: int) -> Array:
		if out.y != 0:
			return [x + from, z + (far - back - many_deep if out.y > 0 else back), many_long, many_deep]
		return [x + (far - back - many_deep if out.x > 0 else back), z + from, many_deep, many_long]
	var inner := box(x + 1, z + 1, wide - 2, deep - 2)
	city.rooms.append({box = inner, level = y, out = way(out), index = i})
	later(func():
		var raise := func(p: Array, from: float, to: float, looks: String) -> void:
			city.raise(box(p[0], p[1], p[2], p[3]), from, to, looks)
		raise.call(part.call(0, 0, long, 1), y, top, "lilac")
		raise.call(part.call(0, far - 1, long, 1), y, top, wall)
		for side in [0, long - 1]:
			raise.call(part.call(side, 1, 1, far - 2), y, top, wall)
		city.paint(inner, inside, y)
		var door: Array = part.call(1 if i % 2 else long - 4, 0, 3, 1)
		var window: Array = part.call(5 if i % 2 else 1, 0, long - 6, 1)
		city.cut(box(door[0], door[1], door[2], door[3]), y, y + 3.2)
		if long > 6:
			city.cut(box(window[0], window[1], window[2], window[3]), y + 1.1, y + 3))
	# Its goods stand along the back wall, out of the way of the door.
	var along := 1
	for kind in GOODS[i % GOODS.size()]:
		var size: int = LONG.get(kind, 1)
		if along + size > long - 1:
			break
		var p: Array = part.call(along, far - 2, size, 1)
		put(kind, p[0], y, p[1], out, Vector2i(p[2], p[3]), TALL[kind], i)
		along += size + (1 if kind in ["arcade", "tank_tall"] else 0)

## A lift over a box. calls are the places where you call it, one for each floor.
func lift(x: int, z: int, floors: Array[float], calls: Array[Vector3]) -> void:
	var there := box(x, z, 4, 4)
	city.lifts.append({box = there, floors = floors, calls = calls.map(func(c): return at(c)), at = 0.0, goal = 0})
	later(func():
		city.cut(there, -City.SLAB, 0)
		city.raise(there, -City.SLAB, 0, "hidden"))

# --- What only the eye needs.

func lamp(x: float, y: float, z: float, colour := 0, reach := 14.0, power := 3.2) -> void:
	city.lamps.append([at(Vector3(x, y, z)), colour, reach, power])

func lamps(spots: Array, reach := 14.0, power := 3.2) -> void:
	for spot in spots:
		lamp(spot[0], spot[1], spot[2], city.lamps.size(), reach, power)

## A line of light between two places.
func glow(from: Vector3, to: Vector3, colour := 0) -> void:
	city.glows.append([at(from), at(to), colour])

## A beam or a pipe.
func beam(from: Vector3, to: Vector3, thick := 0.3, pipe := false) -> void:
	city.beams.append([at(from), at(to), thick, pipe])

## Light around a door in a wall, and the number of the flat above it. x and z are its first corner, on the side that you see.
func doorway(x: float, z: float, wide: float, y: float, out: Vector2i, text: String, colour := 0) -> void:
	var side := Vector3(absi(out.y), 0, absi(out.x))
	var a := Vector3(x, y, z) + Vector3(out.x, 0, out.y) * 0.04
	glow(a, a + Vector3.UP * 2.8, colour)
	glow(a + side * wide, a + side * wide + Vector3.UP * 2.8, colour)
	glow(a + Vector3.UP * 2.8, a + side * wide + Vector3.UP * 2.8, colour)
	words(text, a + side * wide / 2 + Vector3.UP * 3.25, out)

## A line of light around the inside of a hole in a gallery.
func rim(x: float, z: float, wide: float, deep: float, y := City.UP - 0.15, colour := 0) -> void:
	var corners := [Vector3(x, y, z), Vector3(x + wide, y, z), Vector3(x + wide, y, z + deep), Vector3(x, y, z + deep)]
	for i in 4:
		glow(corners[i], corners[(i + 1) % 4], colour)

## Lanterns or laundry on a cable from one place to another.
func cable(from: Vector3, to: Vector3, cloth := false) -> void:
	city.cables.append([at(from), at(to), cloth])

func words(text: String, place: Vector3, out: Vector2i, big := false) -> void:
	city.words.append([text, at(place), way(out), big])

## Something from the models that nobody touches: name, place, size, quarter turns.
func ornament(kind: String, place: Vector3, size := 1.0, out := Vector2i(0, 1)) -> void:
	city.ornaments.append([kind, at(place), size, turn_to(way(out))])

# --- Places.

## One chest, and the places where it may stand.
func chest(places: Array) -> void:
	var there := PackedVector3Array()
	for place in places:
		there.append(at(Vector3(place[0] + 0.5, place[1], place[2] + 0.5)))
	chests.append(there)

func goal(x: float, y: float, z: float) -> void:
	goals.append(at(Vector3(x, y, z)))
