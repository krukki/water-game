class_name Tunnels
## What joins two halls: tubes, corridors, alleys, bridges in the sea, stairs from one floor to the next.
## Each is drawn along x, from the wall of one hall to the wall of the next, with its middle at z = 0.
## least is how long it has to be. fit says which floors it joins: low, high, deck (both), or ramp (one to the other).

const R := 3.3
const ALL := {
	"tube": {fit = "low"}, "glass tube": {fit = "low"}, "ringed tube": {fit = "low"}, "wide tube": {fit = "low", least = 6}, "bubble": {fit = "low", least = 9}, "garden tube": {fit = "low", least = 5},
	"corridor": {fit = "low"}, "shutter alley": {fit = "low"}, "stall alley": {fit = "low", least = 7}, "pillar hall": {fit = "low", least = 5}, "zigzag": {fit = "low", least = 8}, "airlock": {fit = "low"},
	"side rooms": {fit = "low", least = 9}, "flooded way": {fit = "low", least = 9}, "hump": {fit = "low", least = 11}, "carpet lounge": {fit = "low", least = 5}, "washing lane": {fit = "low", least = 4}, "container run": {fit = "low", least = 7}, "fish gallery": {fit = "low", least = 5},
	"neon arches": {fit = "low", least = 4}, "checkpoint": {fit = "low", least = 7}, "van tunnel": {fit = "low", least = 8}, "pipe works": {fit = "low", least = 5},
	"sky bar": {fit = "high", least = 6}, "atrium": {fit = "deck", least = 6}, "escalator": {fit = "ramp", least = 9},
	"sky tube": {fit = "high"}, "glass sky tube": {fit = "high"}, "sky bridge": {fit = "high"}, "sky garden": {fit = "high", least = 5},
	"double deck": {fit = "deck"}, "stacked shops": {fit = "deck", least = 5}, "stair hall": {fit = "ramp", least = 9}, "twin stairs": {fit = "ramp", least = 9},
}


## Picks one that fits, and lays it.
static func lay(city: City, link: Dictionary, rng: RandomNumberGenerator) -> Plot:
	var way: Vector2i = link.way
	var side := Vector2i(-way.y, way.x) * (1 if rng.randf() < 0.5 else -1)
	var near := _wall(city, link.a, link.cell_a, way, link.level_a)
	var far := _wall(city, link.b, link.cell_b, -way, link.level_b)
	# Measured from the middle of the first cell: where it starts inside one hall, and ends inside the other.
	var start: int = near[0] - 1 if near[1] else floori(near[3]) - 2
	var end: int = Layout.CELL - (int(far[0]) - 1 if far[1] else floori(far[3]) - 2)
	var middle: Vector2i = link.cell_a * Layout.CELL + Vector2i.ONE * Layout.CELL / 2
	var plot := Plot.new(city, "tunnel %d" % city.shells.size(), middle + way * start, way, side)
	var long := end - start
	var gap: float = Layout.CELL - far[2] - near[2]
	var one := Tunnels.new()
	one.p = plot
	one.long = long
	one.rng = rng
	one.i0 = ceili(near[2] - 0.05) - start
	one.i1 = floori(Layout.CELL - far[2] + 0.05) - start
	one.low = link.level_a * City.UP
	one.up_first = link.level_a == 1
	one.ends = [near[0] - start - (0.5 if near[1] else 2.5), Layout.CELL - far[0] - start + (0.5 if far[1] else 2.5)]
	var fit: String = "ramp" if link.level_a != link.level_b else ["low", "high"][link.level_a]
	var kinds := ALL.keys().filter(func(k): return ALL[k].get("least", 0) <= gap and (ALL[k].fit == fit or (ALL[k].fit == "deck" and link.get("both", false))))
	if kinds.is_empty():
		# Too short for stairs: one floor of both has to do.
		return null
	# What this market has least of comes first.
	var used := func(k): return city.tunnels.filter(func(t): return t.kind == k).size()
	var least: int = kinds.map(used).min()
	kinds = kinds.filter(func(k): return used.call(k) == least)
	var kind: String = kinds[rng.randi() % kinds.size()]
	var shell := city.shells.size()
	one.call(kind.replace(" ", "_"))
	# The walls of a block have to open for it.
	var levels := [[link.level_a], [link.level_b]]
	if ALL[kind].fit == "deck":
		levels = [[0, 1], [0, 1]]
	var mouths := []
	for i in 2:
		var end_of: Array = [near, far][i]
		var edge: float = near[0] - start if i == 0 else Layout.CELL - far[0] - start
		for level: int in levels[i]:
			if end_of[1]:
				plot.cut(0 if i == 0 else long - 1, -3, 1, 6, level * City.UP, level * City.UP + 4.2)
			mouths.append({at = plot.at(Vector3(edge, level * City.UP, 0)), out = way if i == 0 else -way, hall = [link.a, link.b][i], other = [link.b, link.a][i], level = level, flat = end_of[1], r = one.wide})
	city.tunnels.append({kind = kind, shell = shell, a = link.a, b = link.b, mouths = mouths, middle = plot.at(Vector3(long / 2.0, one.low, 0))})
	return plot

## How far the wall of a hall is from the middle of one of its cells, and whether it is flat. Then how far
## the hall reaches across the width of a tunnel, at most and at least: a long round hall reaches further
## on one side, and a ball further at the floor than at the eyes.
static func _wall(city: City, hall: int, cell: Vector2i, way: Vector2i, level: int) -> Array:
	var out := Vector3(way.x, 0, way.y)
	var middle := 0.0
	var flat := false
	var most := 0.0
	var least := 100.0
	for look: Vector2 in [Vector2(0, 1.4), Vector2(0, 0.1), Vector2(-2.9, 0.1), Vector2(2.9, 0.1), Vector2(-2.9, 1.4), Vector2(2.9, 1.4)]:
		var from := Vector3((cell.x + 0.5) * Layout.CELL, level * City.UP + look.y, (cell.y + 0.5) * Layout.CELL) + Vector3(way.y, 0, way.x) * look.x
		var far := 0.0
		for shell in city.shells:
			if shell.get("hall", -1) != hall:
				continue
			var gone := 3.0
			while City.within(shell, from + out * (gone + 0.05)) >= -0.001 and gone < 20:
				gone += 0.05
			if gone > far:
				far = gone
				if look == Vector2(0, 1.4):
					middle = gone
					flat = shell.has("half")
		most = maxf(most, far)
		least = minf(least, far)
	return [roundf(middle), true, roundf(middle), roundf(middle)] if flat else [middle, false, most, least]

# --- One being laid.

var p: Plot
var rng: RandomNumberGenerator
## Its whole length, and the tiles between which it lies outside both halls.
var long := 0
var i0 := 0
var i1 := 0
var low := 0.0
var up_first := false
## Where the middle line of a tube starts and ends.
var ends := []
var wide := R

func _tube(floor: String, r := R, more := {}) -> void:
	var all := {kind = "tunnel", y = low + 1.4, low = low}
	all.merge(more, true)
	p.capsule(Vector2(ends[0], 0), Vector2(ends[1], 0), r, floor, all)
	wide = r
	if low > 0:
		p.deck(0, -3, long, 6, floor, low)
	p.lamp(long / 2.0, low + 3.7, 0, rng.randi() % 5, 10, 2.6)

func _corridor(walls: String, floor: String, half := 4, tall := 4.4) -> void:
	p.room(0, -half, long, half * 2, tall, walls, floor, {kind = "tunnel", low = low, under = low - 1.2})
	if low > 0:
		p.deck(0, -3, long, 6, floor, low)
	wide = half - 1.0
	for x in range(i0 + 1, i1, 6):
		p.lamp(x + 1.0, low + tall - 0.7, 0, rng.randi() % 5, 10, 2.6)
		p.glow(Vector3(x, low + tall - 0.06, 0), Vector3(x + 2, low + tall - 0.06, 0), rng.randi() % 5)

## Every so many tiles along the way.
func _along(every: int, from := 0) -> Array:
	return range(i0 + from, i1, every)

func tube() -> void:
	_tube("grate")

func glass_tube() -> void:
	_tube("grate", R, {glass = true})

func ringed_tube() -> void:
	_tube("octagon")
	for x in _along(2):
		var colour := rng.randi() % 5
		for i in 11:
			var turn := func(k: int) -> Vector3: return Vector3(x + 0.5, low + 1.4 + sin(PI * k / 11) * (R - 0.12), cos(PI * k / 11) * (R - 0.12))
			p.glow(turn.call(i), turn.call(i + 1), colour)

func wide_tube() -> void:
	_tube("octagon", 4.4, {glass = true})
	for x in _along(3, 1):
		p.many("planter", [[x, -1], [x, 0]])

func bubble() -> void:
	_tube("grate")
	var middle := (i0 + i1) / 2
	p.capsule(Vector2(middle, 0), Vector2(middle, 0), 6.2, "marble", {kind = "tunnel", glass = true})
	p.put("jukebox", middle - 1, 0, 3, Vector2i(0, -1), Vector2i.ONE, 1.6)
	p.many("table", [[middle + 1, -4], [middle - 2, -4]])
	p.chest([[middle, 0, 4], [middle + 2, 0, 3], [middle - 3, 0, 3], [middle, 0, -5], [middle + 3, 0, -4]])
	p.lamp(middle, 5.5, 0, 1, 12, 3)

func garden_tube() -> void:
	_tube("wood", R, {glass = true})
	var side := -3
	for x in _along(2):
		p.many("planter", [[x, side]])
		side = 2 if side < 0 else -3

func corridor() -> void:
	_corridor("concrete", "octagon")
	if i1 - i0 > 3:
		p.many("crate", [[i0 + 1, -3], [i1 - 2, 2]])

func shutter_alley() -> void:
	_corridor("shutter", "street")
	for x in _along(4, 1):
		var side := 1 if rng.randf() < 0.5 else -1
		p.many("vending", [[x, 2 if side > 0 else -3]], Vector2i(0, -side))
		p.words(["OPEN", "24H", "CASH ONLY", "NO DIVING", "EXIT?"][rng.randi() % 5], Vector3(x + 0.5, 3.1, -side * 2.9), Vector2i(0, side))

func stall_alley() -> void:
	_corridor("brick", "street", 5, 5.2)
	p.stall(i0 + 1, 2)
	if i1 - i0 > 10:
		p.stall(i0 + 6, -3)

func pillar_hall() -> void:
	_corridor("scales", "marble", 5, 5.4)
	for x in _along(3, 1):
		p.pillars([[x, -3], [x, 2]], 0, 5.4, "lilac")

func zigzag() -> void:
	_corridor("concrete", "octagon_hot")
	p.block(i0 + 1, -3, 1, 4, 0, 3, "shutter")
	p.block(i0 + 4, -1, 1, 4, 0, 3, "shutter")
	if i1 - i0 > 9:
		p.block(i0 + 7, -3, 1, 4, 0, 3, "shutter")

func airlock() -> void:
	_corridor("metal", "grate", 4, 3.9)
	for x in [i0, i1 - 1]:
		p.block(x, -3, 1, 1, 0, 3.9, "scales")
		p.block(x, 2, 1, 1, 0, 3.9, "scales")
		p.block(x, -2, 1, 4, 3.1, 3.9, "scales")
		p.glow(Vector3(x - 0.02, 3.05, -2), Vector3(x - 0.02, 3.05, 2), 2)
		p.glow(Vector3(x + 1.02, 3.05, -2), Vector3(x + 1.02, 3.05, 2), 2)

func side_rooms() -> void:
	_corridor("concrete", "octagon")
	var from := i0 + 1
	var many := mini(7, i1 - i0 - 2)
	for side in [-1, 1]:
		var z := 3 if side > 0 else -9
		p.room(from, z, many, 6, 4.4, "brick" if side > 0 else "flesh", "carpet", {kind = "tunnel", under = -1.2})
		p.cut(from + 2, 3 if side > 0 else -4, 2, 1, 0, 3)
		p.lamp(from + many / 2.0, 3.6, side * 6, 2 + side, 8, 2.4)
	p.many("bed", [[from + 1, 7]], Vector2i(0, -1))
	p.many("shelf", [[from + 1, -8]])
	p.chest([[from + 1, 0, 5], [from + many - 2, 0, 7], [from + many - 2, 0, 5], [from + 1, 0, -6], [from + many - 2, 0, -7]])

func flooded_way() -> void:
	_corridor("scales", "marble")
	p.pit(i0 + 1, -3, i1 - i0 - 2, 3, -0.95)
	p.pool(Vector2(long / 2.0, -1.5), 3)
	p.many("planter", [[i0 + 2, 2], [i1 - 3, 2]])

func hump() -> void:
	_corridor("shutter", "street", 4, 6.6)
	var middle := (i0 + i1) / 2
	p.stairs(middle - 5, -3, 4, 6, Vector2i(1, 0), 0, 2)
	p.block(middle - 1, -3, 2, 6, 0, 2, "octagon")
	p.stairs(middle + 1, -3, 4, 6, Vector2i(-1, 0), 0, 2)
	for z in [-2.97, 2.97]:
		p.glow(Vector3(middle - 1, 2.04, z), Vector3(middle + 1, 2.04, z), 1)

func carpet_lounge() -> void:
	_corridor("flesh", "carpet", 5, 4.6)
	for x in _along(4, 1):
		p.many("sofa", [[x, 3]], Vector2i(0, -1))
		p.many("table", [[x, -4]])
	p.words("PLEASE WAIT", Vector3(long / 2.0, 3.2, -3.9), Vector2i(0, 1))

func washing_lane() -> void:
	_corridor("lilac", "octagon")
	for x in range(i0 + 1, i1 - 1):
		p.many("washer", [[x, -3]])
	p.cable(Vector3(i0, 3.9, 1.5), Vector3(i1, 3.9, 1.5), true)

func container_run() -> void:
	_corridor("shutter", "grate", 5, 5.4)
	var side := 1
	for x in _along(4, 1):
		p.container(x, 1 if side > 0 else -4, 2, 3, 0, ["orange", "lime", "brick"][rng.randi() % 3], 2.6)
		side = -side

func fish_gallery() -> void:
	_corridor("scales", "wood", 5, 4.4)
	for x in range(i0 + 1, i1 - 2, 4):
		p.many("fish_tank", [[x, -4]])
		p.many("fish_tank", [[x, 3]], Vector2i(0, -1))

func sky_tube() -> void:
	_tube("grate")

func glass_sky_tube() -> void:
	_tube("octagon", R, {glass = true})

func sky_bridge() -> void:
	_corridor("metal", "grate")

func sky_garden() -> void:
	_tube("wood", R, {glass = true})
	for x in _along(3, 1):
		p.many("planter", [[x, -3, low], [x, 2, low]])

func double_deck() -> void:
	low = 0.0
	_corridor("concrete", "street", 4, 9.6)
	p.deck(0, -3, long, 6, "grate")
	p.lamp(long / 2.0, 3.6, 0, rng.randi() % 5, 10, 2.6)

func stacked_shops() -> void:
	low = 0.0
	_corridor("brick", "street", 5, 9.6)
	p.deck(0, -4, long, 2, "wood")
	p.deck(0, 2, long, 2, "wood")
	p.deck(0, -2, i0 + 1, 4, "wood")
	p.deck(i1 - 1, -2, long - i1 + 1, 4, "wood")
	p.many("vending", [[i0 + 2, -4], [i0 + 5, -4, City.UP]])
	p.many("arcade", [[i0 + 3, 3], [i0 + 2, 3, City.UP]], Vector2i(0, -1))
	p.words("UP: EELS  DOWN: ALSO EELS", Vector3(long / 2.0, 7.9, -3.9), Vector2i(0, 1))
	p.lamp(long / 2.0, 3.6, 0, rng.randi() % 5, 10, 2.6)

func _climb(narrow: bool) -> void:
	low = 0.0
	_corridor("shutter" if narrow else "scales", "octagon", 4, 9.6)
	# The flight lies as near to the lower end as it can.
	var up := Vector2i(-1, 0) if up_first else Vector2i(1, 0)
	var from := (i1 - 8) if up_first else i0
	if narrow:
		p.stairs(from, -3, 8, 2, up, 0, City.UP, 0)
		p.stairs(from, 1, 8, 2, up, 0, City.UP, 0)
		# Between them runs a bank to slide down, too steep for a rail.
		for i in 8:
			p.block(from + (i if not up_first else 7 - i), -1, 1, 2, 0, 0.62 * i + 0.9, "lilac")
	else:
		p.stairs(from, -3, 8, 6, up, 0, City.UP, 0)
	# What lies behind the flight is solid, up to the wall of the hall.
	var rest := [0, from] if up_first else [from + 8, long - from - 8]
	p.deck(rest[0], -3, rest[1], 6, "octagon")
	p.later(func(): p.city.raise(p.box(rest[0], -3, rest[1], 6), 0, City.UP - City.SLAB, "scales", true))

func stair_hall() -> void:
	_climb(false)

func twin_stairs() -> void:
	_climb(true)

# --- Newer ones.

## Square frames of light, one behind the other, as if the way went on for ever.
func neon_arches() -> void:
	_corridor("metal", "octagon", 4, 4.6)
	var tone := rng.randi() % 5
	for x in _along(2):
		for each in [[Vector3(x + 0.5, 0.05, -2.95), Vector3(x + 0.5, 4.1, -2.95)], [Vector3(x + 0.5, 0.05, 2.95), Vector3(x + 0.5, 4.1, 2.95)], [Vector3(x + 0.5, 4.1, -2.95), Vector3(x + 0.5, 4.1, 2.95)]]:
			p.glow(each[0], each[1], (tone + x / 2 % 2) % 5)

## Barriers from the left and from the right, and a booth where nobody asks for papers any more.
func checkpoint() -> void:
	_corridor("concrete", "street", 5, 5.0)
	p.many("barrier", [[i0 + 1, -3], [i0 + 1, -1]], Vector2i(1, 0))
	p.many("barrier", [[i0 + 4, 1], [i0 + 4, -1]], Vector2i(1, 0))
	if i1 - i0 > 9:
		p.many("barrier", [[i0 + 8, -4], [i0 + 8, -2]], Vector2i(1, 0))
	p.block(i0 + 2, 3, 2, 1, 0, 2.4, "shutter")
	p.words("STOP. PAY. SMILE", Vector3(long / 2.0, 3.5, -3.9), Vector2i(0, 1))

## Somebody parked. For good.
func van_tunnel() -> void:
	_corridor("scales", "street", 5, 5.2)
	var side := 1 if rng.randf() < 0.5 else -1
	var middle := (i0 + i1) / 2
	p.many("van", [[middle - 2, 2 if side > 0 else -4]])
	p.many("scooter", [[middle - 4, -4 if side > 0 else 3]])
	p.many("barrier", [[middle + 1, -3 if side > 0 else 2]])
	for z in [-3.95, 3.95]:
		p.glow(Vector3(i0, 1.2, z), Vector3(i1, 1.2, z), 3)

## All that keeps the market warm runs through here.
func pipe_works() -> void:
	_corridor("concrete", "grate", 4, 4.6)
	for each in [[-2.7, 3.9, 0.36], [-2.75, 3.4, 0.24], [2.65, 3.8, 0.46], [2.8, 0.35, 0.3], [-2.8, 0.3, 0.26]]:
		p.beam(Vector3(i0, each[1], each[0]), Vector3(i1, each[1], each[0]), each[2], true)
	for x in _along(3, 1):
		p.beam(Vector3(x, 4.15, -2.9), Vector3(x, 4.15, 2.9), 0.2, true)
	p.many("tank_tall", [[(i0 + i1) / 2, -3]])

## One for the way.
func sky_bar() -> void:
	_tube("carpet", 4.0, {glass = true})
	for x in _along(3, 1):
		if x + 2 < i1:
			p.many("table", [[x, -3, low]])
	p.many("jukebox", [[(i0 + i1) / 2, 2, low]], Vector2i(0, -1))

## Two floors with a hole between them, and a way up on the side.
func atrium() -> void:
	low = 0.0
	_corridor("lilac", "marble", 6, 9.8)
	p.deck(0, -5, long, 3, "marble")
	p.deck(0, 2, long, 3, "marble")
	for each in [[0, i0 + 1], [i1 - 1, long - i1 + 1]]:
		p.deck(each[0], -2, each[1], 4, "marble")
	for z in [-1.97, 1.97]:
		p.glow(Vector3(i0 + 1, City.UP - 0.15, z), Vector3(i1 - 1, City.UP - 0.15, z), 1)
	p.many("planter", [[i0 + 2, -5], [i1 - 3, 4], [i0 + 2, 4, City.UP], [i1 - 3, -5, City.UP]])
	p.many("sofa", [[(i0 + i1) / 2, -5, City.UP]])
	p.cable(Vector3(i0 + 1, 8.6, -3), Vector3(i1 - 1, 8.6, 3))
	p.lamp(long / 2.0, 3.6, -3.5, rng.randi() % 5, 10, 2.6)
	p.lamp(long / 2.0, 3.6, 3.5, rng.randi() % 5, 10, 2.6)

## It stopped years ago, which makes it stairs. Steps of green on both sides.
func escalator() -> void:
	low = 0.0
	_corridor("metal", "octagon", 4, 9.6)
	var up := Vector2i(-1, 0) if up_first else Vector2i(1, 0)
	var from := (i1 - 8) if up_first else i0
	p.stairs(from, -2, 8, 4, up, 0, City.UP, 0)
	for i in 8:
		var x := from + (i if not up_first else 7 - i)
		var high := minf(City.UP, 0.625 * (i + 1) + 0.5)
		for z in [-3, 2]:
			p.block(x, z, 1, 1, 0, high, "metal")
	var foot := Vector3(from if not up_first else from + 8, 0.7, 0)
	var head := Vector3(from + 8 if not up_first else from, City.UP + 0.7, 0)
	for z in [-2.04, 2.04]:
		p.glow(foot + Vector3(0, 0, z), head + Vector3(0, 0, z), 0 if z < 0 else 1)
	var rest := [0, from] if up_first else [from + 8, long - from - 8]
	p.deck(rest[0], -3, rest[1], 6, "octagon")
	p.later(func(): p.city.raise(p.box(rest[0], -3, rest[1], 6), 0, City.UP - City.SLAB, "scales", true))
