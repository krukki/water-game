class_name City
## A district made from a number. Heights are kept on a grid of tiles with two layers:
## "low" is the ground, a ramp or a solid top; "deck" is a floor above it, or -1.

const TILE := 2.0
const BLOCKS := 4
const STREET := 4
const BLOCK := 12
const WIDE := BLOCKS * (BLOCK + STREET) + STREET
const SPAN := WIDE * TILE
const DECK := 5.0
const STEP := 0.6
const KINDS := ["tower", "laboratory", "market", "pump", "apartments", "ruin"]

var number: int
var low := PackedFloat32Array()
var rise_x := PackedFloat32Array()
var rise_z := PackedFloat32Array()
var deck := PackedFloat32Array()
var links := PackedInt32Array()
var kinds: Array[String] = []
var dock: Vector3
## Places by use: main, extra, chest, bench, idol, creature, camera, rival, ghost.
var spots := {}
var rng := RandomNumberGenerator.new()

func _init(from: int) -> void:
	number = from
	for attempt in 50:
		rng.seed = hash([from, attempt])
		if _lay_out():
			return
	push_error("No valid map for %d" % from)

func _lay_out() -> bool:
	for heights in [low, rise_x, rise_z, deck]:
		heights.resize(WIDE * WIDE)
	low.fill(0)
	rise_x.fill(0)
	rise_z.fill(0)
	deck.fill(-1)
	kinds.assign(_shuffled(KINDS + KINDS + [KINDS[rng.randi() % 6], KINDS[rng.randi() % 6], "tower", "pump"]))
	for block in BLOCKS * BLOCKS:
		_build(kinds[block], _corner(block))
	_add_dock()
	_add_bridges()
	_link()
	return _choose_spots()

func _corner(block: int) -> Vector2i:
	return Vector2i(block % BLOCKS, block / BLOCKS) * (BLOCK + STREET) + Vector2i.ONE * (STREET + 1)

func _shuffled(list: Array) -> Array:
	var result := list.duplicate()
	for i in range(result.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var kept = result[i]
		result[i] = result[j]
		result[j] = kept
	return result

func _fill(at: Vector2i, size: Vector2i, ground: float, floor_above: float) -> void:
	for z in size.y:
		for x in size.x:
			var i := (at.y + z) * WIDE + at.x + x
			low[i] = ground
			deck[i] = floor_above

func _build(kind: String, at: Vector2i) -> void:
	var full := Vector2i(10, 10)
	match kind:
		"market":
			for row in 4:
				for x in range(1, 9):
					if rng.randf() < 0.55 and x != 4:
						_fill(at + Vector2i(x, 1 + row * 2 + row / 2), Vector2i.ONE, 1.2, -1)
			return
		"pump":
			_fill(at, full, 0, DECK)
			for tank in [Vector2i(1, 1), Vector2i(7, 1), Vector2i(1, 7), Vector2i(7, 7)]:
				if rng.randf() < 0.7:
					_fill(at + tank, Vector2i(2, 2), 7.5, -1)
		"ruin":
			_fill(at, full, 0, DECK)
			for i in 34:
				var spot := at + Vector2i(rng.randi() % 10, rng.randi() % 10)
				_fill(spot, Vector2i.ONE, rng.randf_range(0.3, 1.2), -1)
			for side in 4:
				_fill(at + Vector2i(rng.randi() % 2 * 9, rng.randi() % 9), Vector2i(1, 2), DECK, -1)
		_:
			_fill(at, full, DECK, -1)
			_fill(at + Vector2i.ONE, Vector2i(8, 8), 0, DECK)
			if kind == "tower":
				_fill(at + Vector2i(3, 3), Vector2i(4, 4), rng.randf_range(18, 30), -1)
			elif kind == "apartments":
				_fill(at, Vector2i(10, 4), rng.randf_range(11, 17), -1)
			else:
				_fill(at + Vector2i(1, 5), Vector2i(3, 1), DECK, -1)
				_fill(at + Vector2i(6, 5), Vector2i(3, 1), DECK, -1)
	_add_ramps(at)
	if kind in ["tower", "laboratory", "apartments"]:
		_add_doors(at)

## The tile outside a building's side, and the building's own tile beside it.
func _beside(at: Vector2i, side: int, along: int) -> Array[Vector2i]:
	match side:
		0: return [at + Vector2i(along, -1), at + Vector2i(along, 0)]
		1: return [at + Vector2i(along, 10), at + Vector2i(along, 9)]
		2: return [at + Vector2i(-1, along), at + Vector2i(0, along)]
	return [at + Vector2i(10, along), at + Vector2i(9, along)]

func _add_ramps(at: Vector2i) -> void:
	var made := 0
	for side in _shuffled([0, 1, 2, 3]):
		for up in _shuffled([1, -1]):
			var landing := 7 if up == 1 else 2
			var top := _beside(at, side, landing)
			if _top(top[1]) != DECK:
				continue
			for i in 6:
				var tile := _index(_beside(at, side, landing - up * (6 - i))[0])
				low[tile] = DECK * (i + 0.5) / 6
				(rise_x if side < 2 else rise_z)[tile] = up * DECK / 6
			low[_index(top[0])] = DECK
			made += 1
			break
		if made == 2:
			return

func _add_doors(at: Vector2i) -> void:
	var made := 0
	for side in _shuffled([0, 1, 2, 3, 0, 1, 2, 3]):
		for along in _shuffled(range(1, 8)):
			var fits := true
			for i in 2:
				var pair := _beside(at, side, along + i)
				var inside := pair[1] * 2 - pair[0]
				fits = fits and low[_index(pair[0])] == 0 and low[_index(inside)] == 0 and low[_index(pair[1])] == DECK
			if fits:
				for i in 2:
					_fill(_beside(at, side, along + i)[1], Vector2i.ONE, 0, DECK)
				made += 1
				break
		if made == 3:
			return

func _add_dock() -> void:
	var z := rng.randi_range(12, WIDE - 14)
	_fill(Vector2i(0, z - 2), Vector2i(2, 4), DECK, -1)
	for i in 6:
		for x in 2:
			var tile := (z + 2 + i) * WIDE + x
			low[tile] = DECK * (5.5 - i) / 6
			rise_z[tile] = -DECK / 6
	dock = Vector3(2, DECK, z * TILE)

func _add_bridges() -> void:
	for block in BLOCKS * BLOCKS:
		for across in 2:
			if (block % BLOCKS if across == 0 else block / BLOCKS) == BLOCKS - 1 or rng.randf() > 0.8:
				continue
			var from := _corner(block)
			var way := Vector2i(1, 0) if across == 0 else Vector2i(0, 1)
			var side := Vector2i(way.y, way.x)
			for along in _shuffled(range(9)):
				var fits := true
				for lane in 2:
					var start: Vector2i = from + side * (along + lane)
					fits = fits and _top(start + way * 9) == DECK and _top(start + way * 16) == DECK
					for i in range(10, 16):
						fits = fits and low[_index(start + way * i)] < 1.5 and deck[_index(start + way * i)] < 0
				if fits:
					for lane in 2:
						for i in range(10, 16):
							deck[_index(from + side * (along + lane) + way * i)] = DECK
					break

func _index(tile: Vector2i) -> int:
	return tile.y * WIDE + tile.x

func _top(tile: Vector2i) -> float:
	var i := _index(tile)
	return maxf(low[i], deck[i])

# --- Paths. A node is a tile on one of the two layers.

func _edge(node: int, way: Vector2i) -> float:
	if node >= WIDE * WIDE:
		return deck[node - WIDE * WIDE]
	return low[node] + (rise_x[node] * way.x + rise_z[node] * way.y) / 2

func _link() -> void:
	var tiles := WIDE * WIDE
	links.resize(tiles * 2 * 4)
	links.fill(-1)
	var ways: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for node in tiles * 2:
		var tile := node % tiles
		if node >= tiles and deck[tile] < 0:
			continue
		for w in 4:
			var x := tile % WIDE + ways[w].x
			var z := tile / WIDE + ways[w].y
			if x < 0 or z < 0 or x >= WIDE or z >= WIDE:
				continue
			var here := _edge(node, ways[w])
			for other in [z * WIDE + x, z * WIDE + x + tiles]:
				if other >= tiles and deck[other - tiles] < 0:
					continue
				if absf(_edge(other, -ways[w]) - here) <= STEP:
					links[node * 4 + w] = other

func node_at(place: Vector3) -> int:
	var x := clampi(int(place.x / TILE), 0, WIDE - 1)
	var z := clampi(int(place.z / TILE), 0, WIDE - 1)
	var tile := z * WIDE + x
	if deck[tile] >= 0 and deck[tile] <= place.y + 0.7:
		return tile + WIDE * WIDE
	return tile

func node_position(node: int) -> Vector3:
	var tile := node % (WIDE * WIDE)
	var height := deck[tile] if node >= WIDE * WIDE else low[tile]
	return Vector3((tile % WIDE + 0.5) * TILE, height, (tile / WIDE + 0.5) * TILE)

## Steps to walk from every node to the goal, or -1 where there is no way.
func reach_from(goal: int) -> PackedInt32Array:
	var steps := PackedInt32Array()
	steps.resize(WIDE * WIDE * 2)
	steps.fill(-1)
	steps[goal] = 0
	var queue := PackedInt32Array([goal])
	var head := 0
	while head < queue.size():
		var node := queue[head]
		head += 1
		for w in 4:
			var next := links[node * 4 + w]
			if next >= 0 and steps[next] < 0:
				steps[next] = steps[node] + 1
				queue.append(next)
	return steps

func next_step(steps: PackedInt32Array, node: int) -> int:
	var best := node
	for w in 4:
		var next := links[node * 4 + w]
		if next >= 0 and steps[next] >= 0 and (steps[best] < 0 or steps[next] < steps[best]):
			best = next
	return best

## The height underfoot at a place, or -1 if a walker at that height cannot stand there.
func ground(x: float, z: float, from_height: float) -> float:
	if x < 0.3 or z < 0.3 or x > SPAN - 0.3 or z > SPAN - 0.3:
		return -1
	var tx := int(x / TILE)
	var tz := int(z / TILE)
	var tile := tz * WIDE + tx
	if deck[tile] >= 0 and absf(deck[tile] - from_height) <= STEP + 0.1:
		return deck[tile]
	var height := low[tile] + rise_x[tile] * (x / TILE - tx - 0.5) + rise_z[tile] * (z / TILE - tz - 0.5)
	return height if absf(height - from_height) <= STEP + 0.1 else -1.0

## Moves a walker, sliding along anything it cannot climb.
func walk(place: Vector3, by: Vector3) -> Vector3:
	for step in [by, Vector3(by.x, 0, 0), Vector3(0, 0, by.z)]:
		var height := ground(place.x + step.x, place.z + step.z, place.y)
		if height >= 0:
			return Vector3(place.x + step.x, height, place.z + step.z)
	return place

# --- Where things go.

func _choose_spots() -> bool:
	var reach := reach_from(node_at(dock))
	var roofs := []
	var rooms := []
	var streets := []
	for block in BLOCKS * BLOCKS:
		var at := _corner(block)
		var roof := []
		var room := []
		for z in range(1, 9):
			for x in range(1, 9):
				var tile := _index(at + Vector2i(x, z))
				if deck[tile] == DECK and reach[tile + WIDE * WIDE] >= 0:
					roof.append(tile + WIDE * WIDE)
				if low[tile] < 1.3 and reach[tile] >= 0:
					room.append(tile)
		if roof:
			roofs.append(node_position(roof[rng.randi() % roof.size()]))
			roofs.append(node_position(roof[rng.randi() % roof.size()]))
		if room:
			rooms.append(node_position(room[rng.randi() % room.size()]))
			rooms.append(node_position(room[rng.randi() % room.size()]))
	for i in 60:
		var tile := _index(Vector2i(rng.randi() % BLOCKS * 16 + 1 + rng.randi() % 2, 4 + rng.randi() % (WIDE - 8)))
		if low[tile] == 0 and reach[tile] >= 0:
			streets.append(node_position(tile))
	roofs = _shuffled(roofs)
	rooms = _shuffled(rooms)
	var far := roofs.filter(func(spot: Vector3): return spot.distance_to(dock) > SPAN / 2 + 4)
	if far.is_empty() or roofs.size() < 16 or rooms.size() < 14 or streets.size() < 12:
		return false
	var used := []
	var take := func(pool: Array, count: int, apart: float) -> Array:
		var taken := []
		for spot: Vector3 in pool:
			if taken.size() == count:
				break
			if used.all(func(other: Vector3): return other.distance_to(spot) > apart) and spot.distance_to(dock) > 12:
				taken.append(spot)
				used.append(spot)
		return taken
	spots = {main = take.call(far, 1, 0)}
	spots.main += take.call(roofs, 2, 14)
	spots.extra = take.call(roofs + rooms, 4, 5)
	spots.chest = take.call(rooms + roofs, 9, 4)
	spots.bench = take.call(roofs, 1, 3)
	spots.idol = take.call(rooms + streets, 2, 3)
	spots.creature = take.call(rooms + streets, 1, 3)
	spots.ghost = take.call(streets, 1, 3)
	spots.camera = take.call(roofs, 4, 3)
	spots.rival = streets.filter(func(spot: Vector3): return spot.distance_to(dock) > 50)
	return spots.main.size() == 3 and spots.extra.size() >= 3 and spots.chest.size() >= 6 and spots.bench.size() == 1 \
		and spots.idol.size() == 2 and spots.creature.size() == 1 and spots.ghost.size() == 1 and spots.rival.size() >= 3

# --- Solid things, for bullets, sight and the player.

const SLAB := 0.4

func _low_at(tile: int, x: float, z: float) -> float:
	return low[tile] + rise_x[tile] * (x / TILE - tile % WIDE - 0.5) + rise_z[tile] * (z / TILE - tile / WIDE - 0.5)

func _tile(x: float, z: float) -> int:
	return clampi(int(z / TILE), 0, WIDE - 1) * WIDE + clampi(int(x / TILE), 0, WIDE - 1)

## The highest solid top that something at this height could rest on.
func top_under(place: Vector3) -> float:
	var tile := _tile(place.x, place.z)
	if deck[tile] >= 0 and place.y >= deck[tile] - SLAB:
		return deck[tile]
	return _low_at(tile, place.x, place.z)

func covered(place: Vector3) -> bool:
	return deck[_tile(place.x, place.z)] > place.y + 1

## Whether a body of this height would be inside something solid.
func blocks(x: float, z: float, feet: float, tall: float) -> bool:
	if x < 0.1 or z < 0.1 or x > SPAN - 0.1 or z > SPAN - 0.1:
		return true
	var tile := _tile(x, z)
	if _low_at(tile, x, z) > feet + STEP:
		return true
	return deck[tile] > feet + STEP and deck[tile] - SLAB < feet + tall

## How far a straight line gets, and which way the thing it hit is facing.
func ray(from: Vector3, way: Vector3, most: float) -> Dictionary:
	var tx := clampi(int(from.x / TILE), 0, WIDE - 1)
	var tz := clampi(int(from.z / TILE), 0, WIDE - 1)
	var sx := 1 if way.x > 0 else -1
	var sz := 1 if way.z > 0 else -1
	var step_x := absf(TILE / way.x) if way.x != 0 else INF
	var step_z := absf(TILE / way.z) if way.z != 0 else INF
	var next_x := ((tx + (1 if sx > 0 else 0)) * TILE - from.x) / way.x if way.x != 0 else INF
	var next_z := ((tz + (1 if sz > 0 else 0)) * TILE - from.z) / way.z if way.z != 0 else INF
	var near := 0.0
	var side := -way
	while near < most:
		var far := minf(minf(next_x, next_z), most)
		var tile := tz * WIDE + tx
		var y0 := from.y + way.y * near
		var y1 := from.y + way.y * far
		var ground0 := low[tile]
		var ground1 := ground0
		if rise_x[tile] != 0 or rise_z[tile] != 0:
			ground0 = _low_at(tile, from.x + way.x * near, from.z + way.z * near)
			ground1 = _low_at(tile, from.x + way.x * far, from.z + way.z * far)
		var floor_above := deck[tile]
		if floor_above >= 0:
			var under := floor_above - SLAB
			if y0 < floor_above and y0 > under:
				return {distance = near, normal = side}
			if y0 >= floor_above and y1 < floor_above:
				return {distance = near + (floor_above - y0) / way.y, normal = Vector3.UP}
			if y0 <= under and y1 > under:
				return {distance = near + (under - y0) / way.y, normal = Vector3.DOWN}
		if y0 < ground0 - 0.001:
			return {distance = near, normal = side}
		if y1 < ground1:
			var part := (y0 - ground0) / maxf((y0 - ground0) + (ground1 - y1), 0.0001)
			return {distance = near + (far - near) * part, normal = Vector3.UP}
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
		if tx < 0 or tz < 0 or tx >= WIDE or tz >= WIDE:
			return {distance = near, normal = side}
	return {distance = most, normal = Vector3.ZERO}

func sees(from: Vector3, to: Vector3) -> bool:
	var gap := to - from
	var length := gap.length()
	return length < 0.1 or ray(from, gap / length, length).distance >= length - 0.05
