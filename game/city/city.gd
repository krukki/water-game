class_name City
## The market: halls and tunnels on the sea floor. Some are balls and capsules of glass and metal,
## some are blocks without a window. The number picks the halls, how they are turned, what joins them,
## and where the loot, the objective and the people are.
##
## Inside, everything stands on a grid of 1 m tiles. Each tile holds a list of solid pieces from
## bottom to top, four numbers each: bottom, top, and how much the top rises along x and along z
## (for stairs). The last piece is what lies above the hull. A round hull is exactly round.
## Rails stand on the lines between tiles. They stop feet, but not bullets.

const WIDE := Layout.COLUMNS * Layout.CELL
const DEEP := Layout.ROWS * Layout.CELL
const STEP := 0.6
const SLAB := 0.3
## Height of one floor.
const UP := 5.0
const CANAL := -3.0
const ROOF := 16.0
const RAIL := 1.0
const HEAD := 1.9
const FLOORS := 3
const LIFT_SPEED := 3.2

var number: int
var rng := RandomNumberGenerator.new()
## Every room is a capsule: all that lies within r of the line from a to b. Or a box, half as big as half, around a.
## {name, kind: hall or tunnel, a, b, r, floor, glass, low: the height of its floor[, half]}
var shells: Array[Dictionary] = []
## Which of them reach into each tile.
var near: Array[PackedByteArray] = []
var solid: Array[PackedFloat32Array] = []
## The looks of each solid piece, in the same order, as a place in STYLES.
var style: Array[PackedByteArray] = []
## For each tile, the rail on its low x side, or on its low z side, as a place in rail_heights. 0 is none.
var rail_x := PackedInt32Array()
var rail_z := PackedInt32Array()
## The heights at which rails stand on one line, a rail for each floor.
var rail_heights: Array[PackedFloat32Array] = [PackedFloat32Array()]
## The same rails for the view: {tile, along_x, y, lean}
var rails: Array[Dictionary] = []
var opened := {}
var dock := Vector3.ZERO
## The halls: {name, cells, plot, tall, arena}
var halls: Array[Dictionary] = []
## What joins them: {kind, a, b, mouths: [{at, out, hall, other, r, level}]}
var tunnels: Array[Dictionary] = []
## Places by use: main, extra, chest, bench, idol, creature, camera, rival, ghost, boss.
var spots := {}
## The places where each chest might have stood, for each hall.
var chest_places := {}
var tunnel_chests: Array = []
## Furniture for the view: [kind, middle of its foot, quarter turns, variation]
var props: Array[Array] = []
## How many of them the halls asked for.
var wanted_things := 0
## The shops: {box, level, out, index}
var rooms: Array[Dictionary] = []
## Every flight of stairs: {box, from, to, way}
var flights: Array[Dictionary] = []
## {box, floors, calls, at, goal}
var lifts: Array[Dictionary] = []
## The middle of each pool, and how wide it is.
var pools: Array[Array] = []
## The part of the biggest hall under the pipes that burst.
var leak := Rect2()
# For the view only. See Plot.
var lamps: Array[Array] = []
var glows: Array[Array] = []
var cables: Array[Array] = []
var words: Array[Array] = []
var ornaments: Array[Array] = []
## Beams and pipes that nobody touches: from, to, how thick, and whether it is a pipe.
var beams: Array[Array] = []
## Every plot that was drawn on, also those that did not fit. Only while the market is being built.
var boards: Array[Plot] = []

# What is thinner than a tile, or stands across two.
## Posts: the ground each covers, its bottom and its top.
var posts: Array[Array] = []
## Round and solid from the ground up: middle, radius, top.
var columns: Array[Array] = []
## All of it for each tile that it touches, six numbers each: from x, from z, to x, to z, bottom, top.
var slim: Array[PackedFloat32Array] = []

# Places to stand.
var nodes := PackedVector3Array()
var links := PackedInt32Array()
var first := PackedInt32Array()
var many := PackedByteArray()
## Steps from every place to the dock, or -1 where you cannot walk.
var home := PackedInt32Array()

const STYLES := ["rock", "street", "grate", "octagon", "octagon_hot", "marble", "carpet", "wood", "lilac", "orange", "green", "brick", "lime", "scales", "flesh", "shutter", "concrete", "stairs", "counter", "awning", "awning_lime", "hidden", "canal", "roof", "metal"]
## What people are meant to walk on. Only these have rails.
const FLOORING := ["street", "grate", "octagon", "octagon_hot", "marble", "carpet", "wood", "stairs", "canal"]

## wanted names halls that have to be there, the way they were drawn. Only pictures and tests ask for that.
func _init(from: int, wanted: Array = []) -> void:
	number = from
	rng.seed = hash([from, "market"])
	_build(wanted)
	_link()
	_choose_spots()

# --- The hulls.

## How deep inside one hull a place is. Below zero it is outside.
static func within(shell: Dictionary, place: Vector3) -> float:
	var a: Vector3 = shell.a
	if shell.has("half"):
		var gap: Vector3 = (place - a).abs() - shell.half
		if gap.x <= 0 and gap.y <= 0 and gap.z <= 0:
			return -maxf(gap.x, maxf(gap.y, gap.z))
		return -gap.max(Vector3.ZERO).length()
	var along: Vector3 = shell.b - a
	var long := along.length_squared()
	var spot := a if long == 0 else a + along * clampf((place - a).dot(along) / long, 0, 1)
	return shell.r - place.distance_to(spot)

## How far a place is from the nearest hull. Below zero it is out in the sea.
func depth(place: Vector3) -> float:
	var best := -1.0
	if place.x < 0 or place.z < 0 or place.x >= WIDE or place.z >= DEEP:
		return best
	for i in near[int(place.z) * WIDE + int(place.x)]:
		best = maxf(best, within(shells[i], place))
	return best

## Whether a place is inside a hull, by more than so much. Quicker than its depth, as one hull is enough.
func holds(place: Vector3, room := 0.0) -> bool:
	if place.x < 0 or place.z < 0 or place.x >= WIDE or place.z >= DEEP:
		return false
	for i in near[int(place.z) * WIDE + int(place.x)]:
		if within(shells[i], place) > room:
			return true
	return false

## Whether there is only air at a place: inside the hull by so much, and in no wall.
func airy(place: Vector3, inside_by := 0.0) -> bool:
	if depth(place) < inside_by:
		return false
	var tile := _tile(place.x, place.z)
	var pieces := solid[tile]
	for i in range(0, pieces.size(), 4):
		var lean := pieces[i + 2] * (place.x - floorf(place.x) - 0.5) + pieces[i + 3] * (place.z - floorf(place.z) - 0.5)
		if place.y > pieces[i] + 0.02 and place.y < pieces[i + 1] + lean - 0.02:
			return false
	return true

## The parts of a line that lie inside the hulls by so much: [[from, to], ...]. With open, no wall may be there either.
func parts(from: Vector3, to: Vector3, inside_by := 0.0, open := false) -> Array:
	var many := maxi(1, ceili(from.distance_to(to) / 0.08))
	if not open and _in_one(from, to, inside_by):
		return [[from, from.lerp(to, 1)]]
	var found := []
	var start := -1
	for i in many + 2:
		var at := from.lerp(to, minf(1, float(i) / many))
		if i <= many and (airy(at, inside_by) if open else depth(at) >= inside_by):
			if start < 0:
				start = i
		elif start >= 0:
			if i - 1 > start:
				found.append([from.lerp(to, float(start) / many), from.lerp(to, float(i - 1) / many)])
			start = -1
	return found

## Whether one hull holds both ends of a line. No hull bends inwards, so then it holds all of it.
func _in_one(from: Vector3, to: Vector3, inside_by: float) -> bool:
	for end: Vector3 in [from, to]:
		if end.x < 0 or end.z < 0 or end.x >= WIDE or end.z >= DEEP:
			return false
	for i in near[int(from.z) * WIDE + int(from.x)]:
		if within(shells[i], from) >= inside_by and within(shells[i], to) >= inside_by:
			return true
	return false

## How far away the nearest hull is, seen from above. Below zero you are over or under one.
func gap(x: float, z: float) -> float:
	var best := INF
	for shell in shells:
		best = minf(best, -within(shell, Vector3(x, shell.a.y, z)))
	return best

## Which hall is around a place, or the nearest one.
func hall_at(place: Vector3) -> int:
	var best := -INF
	var found := 0
	for shell in shells:
		if shell.kind == "hall" and within(shell, place) > best:
			best = within(shell, place)
			found = shell.hall
	return found

func room_at(place: Vector3) -> String:
	return halls[hall_at(place)].name

func hall(name: String) -> Dictionary:
	for each in halls:
		if each.name == name:
			return each
	return {}

## A place in a hall, in the tiles it was drawn in.
func spot_in(name: String, place: Vector3) -> Vector3:
	return hall(name).plot.at(place)

func _roomy(x: float, z: float, feet: float, tall: float, room: float) -> bool:
	return holds(Vector3(x, feet + 0.1, z), room) and holds(Vector3(x, feet + tall, z), room)

# --- The building.

static func look(name: String) -> int:
	return STYLES.find(name)

## Adds a solid piece. A tunnel leaves out what would stand inside a hall.
func raise(box: Rect2i, bottom: float, top: float, looks: String, for_tunnel := false, lean := Vector2.ZERO) -> void:
	var kind := look(looks)
	assert(kind >= 0, looks)
	box = box.intersection(Rect2i(0, 0, WIDE, DEEP))
	for z in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var tile := z * WIDE + x
			if near[tile].is_empty() or (for_tunnel and _in_a_hall(x, z, bottom)):
				continue
			var at := 0
			var pieces := solid[tile]
			# Nothing is added where it is solid already.
			var full := false
			for i in range(0, pieces.size(), 4):
				full = full or (pieces[i] <= bottom + 0.001 and pieces[i + 1] >= top - 0.001 and pieces[i + 2] == 0 and pieces[i + 3] == 0)
			if full:
				continue
			while at < pieces.size() and pieces[at] < bottom:
				at += 4
			for value in [lean.y, lean.x, top, bottom]:
				pieces.insert(at, value)
			solid[tile] = pieces
			var skins := style[tile]
			skins.insert(at / 4, kind)
			style[tile] = skins

func _in_a_hall(x: int, z: int, y: float) -> bool:
	for i in near[z * WIDE + x]:
		if shells[i].kind == "hall" and within(shells[i], Vector3(x + 0.5, y + 1.4, z + 0.5)) > 0.45:
			return true
	return false

## Cuts a hole between two heights.
func cut(box: Rect2i, bottom: float, top: float) -> void:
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

func dig(box: Rect2i, y: float, looks: String) -> void:
	cut(box, y, 0)
	for z in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			if not near[z * WIDE + x].is_empty():
				style[z * WIDE + x][0] = look(looks)

## Gives the floor at one height other looks.
func paint(box: Rect2i, looks: String, y := 0.0) -> void:
	for z in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var tile := z * WIDE + x
			for i in range(0, solid[tile].size(), 4):
				if absf(solid[tile][i + 1] - y) < 0.01 and style[tile][i / 4] != look("hidden"):
					style[tile][i / 4] = look(looks)

## Stairs over a box that climb towards one side, with room to walk under them.
func climb(box: Rect2i, from: float, to: float, way: Vector2i, base := INF) -> void:
	var count := box.size.x if way.x != 0 else box.size.y
	var each := (to - from) / count
	for i in count:
		var along := i if way.x + way.y > 0 else count - 1 - i
		var strip := Rect2i(box.position + Vector2i(along, 0), Vector2i(1, box.size.y)) if way.x != 0 else Rect2i(box.position + Vector2i(0, along), Vector2i(box.size.x, 1))
		var bottom := maxf(from, from + each * i - 0.35)
		if base < bottom:
			raise(strip, base, bottom, "concrete")
		raise(strip, bottom, from + each * (i + 0.5), "stairs", false, Vector2(way) * each)
	flights.append({box = box, from = from, to = to, way = way, thin = base == INF})

func leave_open(box: Rect2i) -> void:
	for z in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			opened[z * WIDE + x] = true

func _build(wanted: Array) -> void:
	solid.resize(WIDE * DEEP)
	style.resize(WIDE * DEEP)
	near.resize(WIDE * DEEP)
	slim.resize(WIDE * DEEP)
	rail_x.resize(WIDE * DEEP)
	rail_z.resize(WIDE * DEEP)
	var plots: Array[Plot] = []
	while not _lay_out(Layout.new(rng, wanted), plots):
		pass
	for z in DEEP:
		for x in WIDE:
			_ground_tile(x, z)
	for plot in plots:
		for each: Callable in plot.waiting:
			each.call()
	# What still waits holds on to its plot, and the plot to this market: nothing would ever be freed.
	for plot in boards:
		plot.waiting.clear()
		plot.city = null
	boards.clear()
	Furnish.fill(self)
	_tidy()
	_set_things()
	for each in columns:
		_round(each[0], each[1], each[2])
	for each in posts:
		stand(each[0], each[1], each[2])
	for each in gates():
		for way in [-1, 1]:
			var foot: Vector3 = each.at + each.side * way * (each.half + 0.12)
			stand(Rect2(foot.x - 0.15, foot.z - 0.15, 0.3, 0.3), foot.y, foot.y + each.high)
	_add_rails()

# --- Things that are not as big as their tiles.

## Something solid over a part of the ground, that need not keep to the tiles.
func stand(area: Rect2, bottom: float, top: float) -> void:
	for z in range(maxi(0, floori(area.position.y)), mini(DEEP, ceili(area.end.y))):
		for x in range(maxi(0, floori(area.position.x)), mini(WIDE, ceili(area.end.x))):
			var there := slim[z * WIDE + x]
			there.append_array([area.position.x, area.position.y, area.end.x, area.end.y, bottom, top])
			slim[z * WIDE + x] = there

## A round thing: whole tiles in the middle, and narrow strips along the edge.
func _round(middle: Vector3, r: float, top: float) -> void:
	const STRIPS := 5
	for z in range(floori(middle.z - r), ceili(middle.z + r)):
		for x in range(floori(middle.x - r), ceili(middle.x + r)):
			var far := Vector2(maxf(absf(x - middle.x), absf(x + 1 - middle.x)), maxf(absf(z - middle.z), absf(z + 1 - middle.z)))
			if far.length() <= r:
				raise(Rect2i(x, z, 1, 1), middle.y, top, "hidden")
				continue
			for i in STRIPS:
				var from := x + float(i) / STRIPS
				var aside := absf(from + 0.5 / STRIPS - middle.x)
				if aside >= r:
					continue
				var half := sqrt(r * r - aside * aside)
				var a := maxf(z, middle.z - half)
				var b := minf(z + 1, middle.z + half)
				if b > a:
					stand(Rect2(from, a, 1.0 / STRIPS, b - a), middle.y, top)

## The square frames where tunnels open into halls: a post on each side, and a beam over them.
func gates() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for tunnel in tunnels:
		for mouth in tunnel.mouths:
			if shells[tunnel.shell].has("half") or mouth.flat:
				var out := Vector3(mouth.out.x, 0, mouth.out.y)
				# On the inner side of a flat wall, whose hole is always as wide. Else as wide as the tunnel.
				found.append({at = mouth.at - out * (0.95 if mouth.flat else 0.2), out = out, side = out.cross(Vector3.UP), half = 3.0 if mouth.flat else mouth.r, high = 4.2 if mouth.flat else 4.4})
	return found

## Whether something thin is in the way of a body of this width.
func squeezed(x: float, z: float, feet: float, wide: float, tall: float) -> bool:
	return _slim(x, z, feet, wide, tall, false) > feet + STEP

## The top of the highest thin thing that a body could stand on, or -10.
func slim_top(x: float, z: float, wide: float, feet: float) -> float:
	return _slim(x, z, feet, wide, 0.1, true)

func _slim(x: float, z: float, feet: float, wide: float, tall: float, low_only: bool) -> float:
	var best := -10.0
	for tz in range(maxi(0, int(z - wide)), mini(DEEP, int(z + wide) + 1)):
		for tx in range(maxi(0, int(x - wide)), mini(WIDE, int(x + wide) + 1)):
			var there := slim[tz * WIDE + tx]
			for i in range(0, there.size(), 6):
				if x + wide > there[i] and x - wide < there[i + 2] and z + wide > there[i + 1] and z - wide < there[i + 3] and there[i + 4] < feet + tall and (not low_only or there[i + 5] <= feet + STEP):
					best = maxf(best, there[i + 5])
	return best

## Whether something of this size can stand here without touching a wall or the hull.
func _free_for(name: String, place: Vector3, turn: int, things_too: bool) -> bool:
	var size: Array = Things.SIZE[name]
	var area := Things.area(size, place, turn).grow(0.02)
	var top: float = place.y + size[4] - 0.05
	for corner in [area.position, area.end, Vector2(area.position.x, area.end.y), Vector2(area.end.x, area.position.y)]:
		if depth(Vector3(corner.x, place.y + 0.1, corner.y)) < 0.02 or depth(Vector3(corner.x, top, corner.y)) < 0.02:
			return false
		# Nothing to use hangs over an edge.
		if things_too and absf(top_under(Vector3(corner.x, place.y + 0.3, corner.y)) - place.y) > 0.08:
			return false
	for z in range(floori(area.position.y), ceili(area.end.y)):
		for x in range(floori(area.position.x), ceili(area.end.x)):
			var tile := z * WIDE + x
			var pieces := solid[tile]
			for i in range(0, pieces.size(), 4):
				if pieces[i] < top and pieces[i + 1] + absf(pieces[i + 2] + pieces[i + 3]) / 2 > place.y + 0.08 and (things_too or style[tile][i / 4] != look("hidden")):
					return false
			if things_too:
				var there := slim[tile]
				for i in range(0, there.size(), 6):
					if there[i + 4] < top and there[i + 5] > place.y + 0.05 and area.intersects(Rect2(there[i], there[i + 1], there[i + 2] - there[i], there[i + 3] - there[i + 1])):
						return false
	return true

## Small steps away from a place, the smallest first.
static func _steps(most: float) -> Array:
	var steps := []
	var many := roundi(most / 0.1)
	for z in range(-many, many + 1):
		for x in range(-many, many + 1):
			steps.append(Vector3(x * 0.1, 0, z * 0.1))
	steps.sort_custom(func(a, b): return a.length_squared() < b.length_squared())
	return steps

## Where something to use can stand near a place, and how it is turned: [place, quarter turns].
## It keeps its back to what is behind it.
func tuck(name: String, place: Vector3) -> Array:
	for step: Vector3 in _steps(1.5):
		var best := -1
		var most := 0.0
		for turn in 4:
			if _free_for(name, place + step, turn, true):
				var out := Vector3.BACK.rotated(Vector3.UP, turn * PI / 2)
				var open: float = ray(place + step + Vector3.UP * 0.6, out, 6).distance - ray(place + step + Vector3.UP * 0.6, -out, 6).distance * 0.5
				if best < 0 or open > most:
					best = turn
					most = open
		if best >= 0:
			return [place + step, best]
	return [place, 0]

## Moves each thing a little if it stands in a wall or in another thing, and makes solid what sticks out of its tiles.
func _set_things() -> void:
	var kept: Array[Array] = []
	var taken := []
	var steps := _steps(0.8)
	wanted_things = props.size()
	for prop in props:
		var parts: Array = Things.SOLID.get(prop[0], [Things.SIZE[prop[0]]])
		var found := false
		for step: Vector3 in steps:
			var place: Vector3 = prop[1] + step
			var covers := parts.map(func(part): return [Things.area(part, place, prop[2]).grow(-0.05), place.y + 0.05, place.y + part[4]])
			if not _free_for(prop[0], place, prop[2], false) or taken.any(func(other): return covers.any(func(mine): return other[0].intersects(mine[0]) and other[1] < mine[2] and other[2] > mine[1])):
				continue
			prop[1] = place
			taken.append_array(covers)
			found = true
			break
		if not found:
			# There is no room for it here. Its tiles are free again.
			for z in range(prop[4].position.y, prop[4].end.y):
				for x in range(prop[4].position.x, prop[4].end.x):
					_lift_out(z * WIDE + x, prop[1].y)
			continue
		kept.append(prop)
		for part: Array in parts:
			var area := Things.area(part, prop[1], prop[2])
			if not Rect2(prop[4]).grow(0.03).encloses(area) or prop[0] in Things.SOLID:
				stand(area, prop[1].y, prop[1].y + part[4])
	props = kept

func _lift_out(tile: int, bottom: float) -> void:
	var pieces := solid[tile]
	for i in range(4, pieces.size(), 4):
		if absf(pieces[i] - bottom) < 0.01 and style[tile][i / 4] == look("hidden") and pieces[i + 1] < 40:
			var skins := style[tile]
			skins.remove_at(i / 4)
			style[tile] = skins
			for w in 4:
				pieces.remove_at(i)
			solid[tile] = pieces
			return

# --- The rest of the building.

## Lays all shapes. Some joints turn out too short for the stairs they need: then another market is tried.
func _lay_out(layout: Layout, plots: Array[Plot]) -> bool:
	for list: Array in [shells, halls, tunnels, props, rooms, flights, lifts, pools, lamps, glows, cables, words, ornaments, beams, posts, columns, plots]:
		list.clear()
	var draw := Halls.new()
	for i in layout.halls.size():
		var each: Dictionary = layout.halls[i]
		var plot := Plot.new(self, each.name, each.origin, each.ax, each.az)
		plot.hall = i
		var from := shells.size()
		draw.call(each.name.to_lower().replace(" ", "_"), plot)
		for k in range(from, shells.size()):
			shells[k].hall = i
		halls.append({name = each.name, cells = each.cells, plot = plot, arena = Halls.ALL[each.name].has("arena")})
		plots.append(plot)
	for link in layout.links:
		var plot: Plot = null
		for choice in link.choices:
			plot = Tunnels.lay(self, choice, rng)
			if plot:
				plots.append(plot)
				break
		if plot == null and not link.spare:
			return false
	tunnel_chests = []
	for plot in plots.slice(halls.size()):
		tunnel_chests.append_array(plot.chests)
	return true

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
		# Most of them are far away.
		if absf(x - (shell.a.x + shell.b.x) / 2) + absf(z - (shell.a.z + shell.b.z) / 2) > 60:
			continue
		var middle := within(shell, Vector3(x + 0.5, shell.a.y, z + 0.5))
		if shell.has("half"):
			if middle < 0.1:
				continue
			roof = maxf(roof, shell.a.y + shell.half.y)
		else:
			if middle < -0.71:
				continue
			var across: float = maxf(0, shell.r - middle - 0.71)
			roof = maxf(roof, shell.a.y + sqrt(maxf(0, shell.r * shell.r - across * across)))
		reach.append(i)
		# Halls lay their floor over the ends of the tunnels.
		var claim := middle + (100.0 if shell.kind == "hall" and middle > 0 else 0.0)
		if claim > most:
			most = claim
			base = shell.floor
			low = shell.low
	near[tile] = reach
	if reach.is_empty():
		solid[tile] = PackedFloat32Array([-12, 60, 0, 0])
		style[tile] = PackedByteArray([look("hidden")])
		return
	solid[tile] = PackedFloat32Array([-12, low, 0, 0, roof, 60, 0, 0])
	style[tile] = PackedByteArray([look(base), look("hidden")])

## Takes away what lies inside something bigger, like the end of a floor in a wall.
func _tidy() -> void:
	for tile in WIDE * DEEP:
		var pieces := solid[tile]
		var i := 4
		while pieces.size() > 12 and i < pieces.size() - 4:
			var swallowed := false
			for k in range(0, pieces.size(), 4):
				swallowed = swallowed or (k != i and pieces[k] <= pieces[i] and pieces[k + 1] >= pieces[i + 1] and pieces[k + 2] == 0 and pieces[k + 3] == 0 and (k < i or pieces[k + 1] > pieces[i + 1]))
			if swallowed:
				for w in 4:
					pieces.remove_at(i)
				solid[tile] = pieces
				var skins := style[tile]
				skins.remove_at(i / 4)
				style[tile] = skins
			else:
				i += 4

## Rails along every edge that you could walk off, stairs and landings too.
func _add_rails() -> void:
	var walked := PackedByteArray()
	for name in STYLES:
		walked.append(int(name in FLOORING))
	for z in range(1, DEEP):
		for x in range(1, WIDE):
			var tile := z * WIDE + x
			if near[tile].is_empty():
				continue
			for w in 2:
				var other := tile - 1 if w == 0 else tile - WIDE
				if near[other].is_empty() or opened.has(tile) or opened.has(other) or _lifted(tile) or _lifted(other):
					continue
				var way := Vector2(1, 0) if w == 0 else Vector2(0, 1)
				var heights := PackedFloat32Array()
				for pair in [[tile, other, -way], [other, tile, way]]:
					var pieces := solid[pair[0]]
					for i in range(0, pieces.size() - 4, 4):
						if not walked[style[pair[0]][i / 4]] or pieces[i + 4] - pieces[i + 1] < HEAD:
							continue
						var lean := Vector2(pieces[i + 2], pieces[i + 3])
						var y: float = pieces[i + 1] + lean.dot(pair[2]) / 2
						if _drop(pair[1], -pair[2], y) and not heights.has(y):
							heights.append(y)
							rails.append({tile = tile, along_x = w == 1, y = y, lean = lean.x + lean.y if lean.dot(way) == 0 else 0.0})
				if heights:
					rail_heights.append(heights)
					if w == 0:
						rail_x[tile] = rail_heights.size() - 1
					else:
						rail_z[tile] = rail_heights.size() - 1

## Whether someone who steps on this tile from that height would fall. way looks back at where they come from.
func _drop(tile: int, way: Vector2, y: float) -> bool:
	var pieces := solid[tile]
	var below := NOWHERE
	for i in range(0, pieces.size(), 4):
		var top := pieces[i + 1] + (pieces[i + 2] * way.x + pieces[i + 3] * way.y) / 2
		if pieces[i] < y + 0.5 and top > y + STEP + 0.1:
			return false
		if top <= y + STEP + 0.1:
			below = top
	return y - below > 1.0

func _lifted(tile: int) -> bool:
	for each in lifts:
		if each.box.has_point(Vector2i(tile % WIDE, tile / WIDE)):
			return true
	return false

# --- Paths. A node is a place to stand: one top on one tile.

func count() -> int:
	return nodes.size()

func _link() -> void:
	first.resize(WIDE * DEEP)
	many.resize(WIDE * DEEP)
	var lean := PackedVector2Array()
	var above := PackedFloat32Array()
	for tile in WIDE * DEEP:
		first[tile] = nodes.size()
		if near[tile].is_empty() or _lifted(tile):
			continue
		var pieces := solid[tile]
		for i in range(0, pieces.size(), 4):
			var free := pieces[i + 4] - pieces[i + 1] if i + 4 < pieces.size() else 9.0
			if free >= HEAD and pieces[i + 1] < ROOF and _roomy(tile % WIDE + 0.5, tile / WIDE + 0.5, pieces[i + 1], 1.8, 0.42) and _upright(tile % WIDE + 0.5, tile / WIDE + 0.5, pieces[i + 1]):
				nodes.append(Vector3(tile % WIDE + 0.5, pieces[i + 1], tile / WIDE + 0.5))
				lean.append(Vector2(pieces[i + 2], pieces[i + 3]))
				above.append(pieces[i + 1] + free)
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
				if absf(nodes[other].y - lean[other].dot(way) / 2 - here) > 0.35:
					continue
				# Off the side of a stair, someone may still stand on the next step with their other foot, and a low deck beside it hits their head.
				var across := way.orthogonal()
				var feet := maxf(nodes[node].y + absf(lean[node].dot(across)) * 0.39, nodes[other].y + absf(lean[other].dot(across)) * 0.39)
				if minf(above[node], above[other]) - feet > 1.8 and _through(nodes[node], nodes[other]):
					links[node * 4 + w] = other
	home.resize(nodes.size())
	home.fill(0)
	home = reach_from(node_at(dock))

## Whether there is room all the way between two neighbouring places. Where two hulls meet there can be a narrow neck.
func _through(from: Vector3, to: Vector3) -> bool:
	if near[_tile(from.x, from.z)].size() == 1 and near[_tile(from.x, from.z)] == near[_tile(to.x, to.z)]:
		return true
	for part: float in [0.2, 0.35, 0.5, 0.65, 0.8]:
		var at := from.lerp(to, part)
		if not _roomy(at.x, at.z, at.y, 1.8, 0.41):
			return false
	return true

## Whether a diver can stand here with both shoulders inside the hull, and nothing thin in the way.
func _upright(x: float, z: float, feet: float) -> bool:
	for corner in [Vector2(0.39, 0.39), Vector2(-0.39, 0.39), Vector2(0.39, -0.39), Vector2(-0.39, -0.39)]:
		if not _roomy(x + corner.x, z + corner.y, feet, 1.8, 0.02):
			return false
	return not squeezed(x, z, feet, 0.39, 1.8)

## Whether a rail stands between two neighbouring tiles at this height.
func _railed(tile: int, other: int, height: float) -> bool:
	var rail := 0
	if other == tile + 1:
		rail = rail_x[other]
	elif other == tile - 1:
		rail = rail_x[tile]
	elif other == tile + WIDE:
		rail = rail_z[other]
	elif other == tile - WIDE:
		rail = rail_z[tile]
	if rail == 0:
		return false
	for y in rail_heights[rail]:
		if height > y - 0.5 and height < y + RAIL - 0.05:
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
		return best if place.y - nodes[best].y < 1.5 else _beside(place, best)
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

## Someone on the rim of a high floor belongs to that floor, not to the one far below. Someone in the air belongs below.
func _beside(place: Vector3, below: int) -> int:
	var height := ground(place.x, place.z, place.y)
	if height == NOWHERE or absf(height - place.y) > 0.3:
		return below
	var best := below
	var nearest := INF
	for z in range(maxi(0, int(place.z) - 1), mini(DEEP, int(place.z) + 2)):
		for x in range(maxi(0, int(place.x) - 1), mini(WIDE, int(place.x) + 2)):
			var tile := z * WIDE + x
			for node in range(first[tile], first[tile] + many[tile]):
				var gap := nodes[node].distance_squared_to(place)
				if home[node] >= 0 and absf(nodes[node].y - place.y) < 1.0 and gap < nearest and walk(place, (nodes[node] - place).limit_length(0.1)) != place:
					nearest = gap
					best = node
	return best

## Whether you can walk home from exactly here. Lifts bring you somewhere by themselves.
func leads_home(place: Vector3) -> bool:
	if lifts and _lifted(_tile(place.x, place.z)):
		return true
	var there := nodes[node_at(place)]
	var gap := Vector2(there.x - place.x, there.z - place.z).length()
	return absf(there.y - place.y) < 0.6 and (gap < 0.6 or (gap < 1.7 and _straight(place, there)))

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
			if height == NOWHERE or _crosses(at, next) or squeezed(next.x, next.z, height, 0.1, 1.8):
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
	if lifts and _lifted(tz * WIDE + tx):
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

func _shuffled(list: Array) -> Array:
	var result := list.duplicate()
	for i in range(result.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var kept = result[i]
		result[i] = result[j]
		result[j] = kept
	return result

## The nearest place that you can walk to, or ZERO when there is none close by.
func _settle(place: Vector3) -> Vector3:
	var best := Vector3.ZERO
	var nearest := 2.6
	for z in range(maxi(0, int(place.z) - 2), mini(DEEP, int(place.z) + 3)):
		for x in range(maxi(0, int(place.x) - 2), mini(WIDE, int(place.x) + 3)):
			for node in range(first[z * WIDE + x], first[z * WIDE + x] + many[z * WIDE + x]):
				if home[node] >= 0 and nodes[node].distance_to(place) < nearest:
					nearest = nodes[node].distance_to(place)
					best = nodes[node]
	return best

func _choose_spots() -> void:
	var used: Array[Vector3] = []
	var take := func(pool: Array, many_of: int, apart: float) -> Array:
		var taken := []
		for spot: Vector3 in pool:
			if taken.size() < many_of and used.all(func(other: Vector3): return other.distance_to(spot) > apart):
				taken.append(spot)
				used.append(spot)
		return taken
	var arena: Dictionary = halls.filter(func(h): return h.arena)[0]
	var home_hall := hall_at(dock)
	spots = {boss = [_settle(arena.plot.boss)]}
	spots.main = take.call(_shuffled(Array(arena.plot.goals)).map(_settle), 1, 0)
	var seconds := []
	for each in _shuffled(halls):
		if each != arena and each != halls[home_hall] and each.plot.goals:
			var there := _settle(each.plot.goals[rng.randi() % each.plot.goals.size()])
			if there != Vector3.ZERO:
				seconds.append(there)
	spots.main += take.call(seconds.filter(func(s: Vector3): return s.distance_to(dock) > 20), 2, 18)
	spots.main += take.call(seconds, 3 - spots.main.size(), 8)
	spots.bench = [_settle(halls[home_hall].plot.bench[0])]
	used.append_array(spots.bench)
	# Each chest stands in one of the places that its hall has for it.
	spots.chest = []
	for each in halls:
		chest_places[each.name] = each.plot.chests.map(func(places): return Array(places).map(_settle))
		for places in chest_places[each.name]:
			spots.chest += take.call(_shuffled(places).filter(func(at): return at != Vector3.ZERO), 1, 2)
	for places in tunnel_chests:
		spots.chest += take.call(_shuffled(Array(places).map(_settle)).filter(func(at): return at != Vector3.ZERO), 1, 2)
	var pools_with := []
	for each in halls:
		pools_with.append_array(Array(each.plot.creatures).map(_settle).filter(func(at): return at != Vector3.ZERO))
	spots.creature = take.call(_shuffled(pools_with), 1, 2)
	var loose := []
	var streets := []
	var high := []
	for round in 14:
		if round > 4 and high.size() > 9:
			break
		for each in _shuffled(halls):
			var spot := _free_in(each)
			if spot == Vector3.ZERO:
				continue
			loose.append(spot)
			if spot.y == 0:
				streets.append(spot)
			if spot.distance_to(dock) > 12 and _tile_ray(spot + Vector3.UP * 1.5, Vector3.UP, 5).distance > 3.4 and depth(spot + Vector3.UP * 4.9) > 0.5:
				high.append(spot)
	# What has to be used never stands in a doorway, if there is another place.
	var clear := loose.filter(_clear_of_doors)
	var clear_high := high.filter(_clear_of_doors)
	spots.extra = take.call(clear, 4, 11)
	spots.extra += take.call(clear, 3 - spots.extra.size(), 5)
	spots.extra += take.call(loose, 3 - spots.extra.size(), 5)
	spots.idol = take.call(clear, 2, 5)
	spots.idol += take.call(loose, 2 - spots.idol.size(), 3)
	spots.camera = take.call(clear_high, 5, 9)
	spots.camera += take.call(clear_high, 3 - spots.camera.size(), 4)
	spots.camera += take.call(high, 3 - spots.camera.size(), 4)
	spots.ghost = take.call(streets.filter(func(s: Vector3): return s.distance_to(dock) > 24) + streets, 1, 3)
	spots.rival = streets.filter(func(spot: Vector3): return spot.distance_to(dock) > 32)
	if spots.rival.is_empty():
		spots.rival = [spots.ghost[0]]

func _clear_of_doors(spot: Vector3) -> bool:
	for tunnel in tunnels:
		for mouth in tunnel.mouths:
			if absf(mouth.at.y - spot.y) < 3 and Vector2(mouth.at.x - spot.x, mouth.at.z - spot.z).length() < 5:
				return false
	return true

## A dry place somewhere in a hall, with room to walk around it.
func _free_in(which: Dictionary) -> Vector3:
	var box := Rect2i(which.cells.position * Layout.CELL, which.cells.size * Layout.CELL)
	for i in 40:
		var tile := (box.position.y + rng.randi() % box.size.y) * WIDE + box.position.x + rng.randi() % box.size.x
		if many[tile] == 0:
			continue
		var node := first[tile] + rng.randi() % many[tile]
		if home[node] < 0 or fmod(nodes[node].y, UP) != 0:
			continue
		var open := 0
		for w in 4:
			open += int(links[node * 4 + w] >= 0)
		if open == 4 and hall_at(nodes[node]) == halls.find(which) and depth(nodes[node] + Vector3.UP) > 1.4:
			return nodes[node]
	return Vector3.ZERO

# --- The lifts.

func send_lift(which: int, level: int) -> void:
	lifts[which].goal = clampi(level, 0, lifts[which].floors.size() - 1)

func lift_middle(which: int) -> Vector3:
	var box := Rect2(lifts[which].box)
	return Vector3(box.get_center().x, lifts[which].at, box.get_center().y)

func lift_waits(which: int) -> bool:
	return lifts[which].at == lifts[which].floors[lifts[which].goal]

## Moves a lift. It stops while anyone is under it. Returns how far it moved.
func tick_lift(which: int, delta: float, bodies: Array) -> float:
	var lift := lifts[which]
	var before: float = lift.at
	var next := move_toward(before, lift.floors[lift.goal], LIFT_SPEED * delta)
	if next == before:
		return 0
	if next < before:
		for body in bodies:
			if body.place.y < before - SLAB - 0.05 and body.place.y + body.tall > next - SLAB - 0.05 and Rect2(lift.box).grow(body.radius).has_point(Vector2(body.place.x, body.place.z)):
				return 0
	lift.at = next
	for z in range(lift.box.position.y, lift.box.end.y):
		for x in range(lift.box.position.x, lift.box.end.x):
			solid[z * WIDE + x][4] = next - SLAB
			solid[z * WIDE + x][5] = next
	return next - before

func on_lift(which: int, place: Vector3) -> bool:
	return Rect2(lifts[which].box).has_point(Vector2(place.x, place.z)) and absf(place.y - lifts[which].at) < 0.7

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

func leaks(place: Vector3) -> bool:
	return leak.has_point(Vector2(place.x, place.z)) and not covered(place)

## Whether there is a floor or a roof overhead. The glass does not count.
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
	var there := slim[tile]
	for i in range(0, there.size(), 6):
		if place.x > there[i] and place.z > there[i + 1] and place.x < there[i + 2] and place.z < there[i + 3] and place.y > there[i + 4] and place.y < there[i + 5]:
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
	var best := -10.0
	if x0 != x1:
		for tz in range(z0, z1 + 1):
			if rail_x[tz * WIDE + x1]:
				for y in rail_heights[rail_x[tz * WIDE + x1]]:
					if reach > y - 0.1:
						best = maxf(best, y + RAIL)
	if z0 != z1:
		for tx in range(x0, x1 + 1):
			if rail_z[z1 * WIDE + tx]:
				for y in rail_heights[rail_z[z1 * WIDE + tx]]:
					if reach > y - 0.1:
						best = maxf(best, y + RAIL)
	return best

## How far a straight line gets, and which way the thing it hit is facing.
func ray(from: Vector3, way: Vector3, most: float) -> Dictionary:
	var hit := _tile_ray(from, way, most)
	var goal: float = hit.distance
	var gone := 0.0
	# From one hull into the next, until one ends with no other around it.
	while true:
		var at := from + way * gone
		if at.x < 0 or at.z < 0 or at.x >= WIDE or at.z >= DEEP:
			break
		var furthest := gone
		var last := -1
		for i in near[int(at.z) * WIDE + int(at.x)]:
			if within(shells[i], at) < 0:
				continue
			if within(shells[i], from + way * goal) >= 0:
				return hit
			var inner := gone
			var outer := goal
			for k in 14:
				var half := (inner + outer) / 2
				if within(shells[i], from + way * half) >= 0:
					inner = half
				else:
					outer = half
			if inner > furthest or last < 0:
				furthest = inner
				last = i
		if last < 0:
			break
		if furthest <= gone + 0.002:
			gone = furthest
			var shell := shells[last]
			at = from + way * gone
			# A hair short of it, so that whatever hit it is still inside.
			return {distance = maxf(0, gone - 0.002), normal = _inward(shell, at)}
		# A hair further, to be in the next one.
		gone = furthest + (0.001 if depth(from + way * (furthest + 0.001)) >= 0 else 0.0)
	return {distance = maxf(0, gone - 0.002), normal = -way}

## The way from a hull to the middle of its room.
func _inward(shell: Dictionary, at: Vector3) -> Vector3:
	if shell.has("half"):
		var away: Vector3 = at - shell.a
		var gap: Vector3 = away.abs() - shell.half
		var axis := gap.max_axis_index()
		var normal := Vector3.ZERO
		normal[axis] = -signf(away[axis])
		return normal
	var along: Vector3 = shell.b - shell.a
	var long := along.length_squared()
	var spot: Vector3 = shell.a if long == 0 else shell.a + along * clampf((at - shell.a).dot(along) / long, 0, 1)
	return (spot - at).normalized()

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
		if slim[tz * WIDE + tx]:
			var thin := _slim_ray(slim[tz * WIDE + tx], from, way, near, minf(far, hit))
			if thin.distance < hit:
				hit = thin.distance
				normal = thin.normal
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

func _slim_ray(there: PackedFloat32Array, from: Vector3, way: Vector3, near: float, far: float) -> Dictionary:
	var best := {distance = INF, normal = -way}
	for i in range(0, there.size(), 6):
		var enter := near
		var leave := far
		var normal := -way
		for axis in 3:
			var low: float = there[i + [0, 4, 1][axis]]
			var high: float = there[i + [2, 5, 3][axis]]
			if absf(way[axis]) < 0.00001:
				if from[axis] <= low or from[axis] >= high:
					leave = -1
				continue
			var a := (low - from[axis]) / way[axis]
			var b := (high - from[axis]) / way[axis]
			if minf(a, b) > enter:
				enter = minf(a, b)
				normal = Vector3.ZERO
				normal[axis] = -signf(way[axis])
			leave = minf(leave, maxf(a, b))
		if enter < leave and enter < best.distance:
			best = {distance = enter, normal = normal}
	return best

func sees(from: Vector3, to: Vector3) -> bool:
	var gap := to - from
	var length := gap.length()
	return length < 0.1 or ray(from, gap / length, length).distance >= length - 0.05
