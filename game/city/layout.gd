class_name Layout
## Decides which halls a market has, where they lie, how they are turned, and which of them are joined.
## Halls lie on a board of cells. Some fill two of them. A few cells stay empty.

const CELL := 28
const COLUMNS := 5
const ROWS := 3
const WAYS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const SIDES := "NESW"
const TRIES := 6

var rng: RandomNumberGenerator
## {name, cells: which cells it fills, origin, ax, az, ports}
var halls: Array[Dictionary] = []
## {choices: [{a, b, cell_a, cell_b, way: from a to b, level_a, level_b, both}], spare: whether all can be reached without it}
var links: Array[Dictionary] = []

func _init(from: RandomNumberGenerator, wanted: Array) -> void:
	rng = from
	# Out of a few that work, the one with the most ways between upper floors.
	var best := -1
	var found := 0
	var best_halls: Array[Dictionary] = []
	var best_links: Array[Dictionary] = []
	for i in 400:
		if not _try(wanted):
			continue
		var high := links.filter(func(l): return l.choices[0].level_a + l.choices[0].level_b > 0).size()
		if high > best:
			best = high
			best_halls = halls.duplicate()
			best_links = links.duplicate()
		found += 1
		if found == (1 if wanted else TRIES):
			halls = best_halls
			links = best_links
			return
	# Fewer than wanted still are a market.
	assert(found > 0, "no market fits")
	halls = best_halls
	links = best_links

func _pick(list: Array) -> Variant:
	return list[rng.randi() % list.size()]

func _mix(list: Array) -> Array:
	var result := list.duplicate()
	for i in range(result.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var kept = result[i]
		result[i] = result[j]
		result[j] = kept
	return result

func _names(test: Callable) -> Array:
	return Halls.ALL.keys().filter(func(name): return test.call(Halls.ALL[name]))

## One market, or false when something in it cannot be reached.
func _try(wanted: Array) -> bool:
	halls.clear()
	links.clear()
	var free := {}
	for z in ROWS:
		for x in COLUMNS:
			free[Vector2i(x, z)] = true
	var must := wanted.duplicate()
	var next := func(test: Callable) -> String:
		for name in must:
			if test.call(Halls.ALL[name]):
				must.erase(name)
				return name
		return _pick(_names(test).filter(func(name): return not halls.any(func(h): return h.name == name)))
	# The submarine docks in the west, and the boss waits in the east.
	_place(next.call(func(h): return h.has("dock")), Vector2i(0, rng.randi() % ROWS), free, wanted)
	var arena: String = next.call(func(h): return h.has("arena"))
	_place(arena, Vector2i(COLUMNS - _wide(arena), rng.randi() % ROWS), free, wanted)
	# One square, twice as big as the rest, somewhere between them.
	var square: String = next.call(func(h): return h.has("square"))
	var fits := _mix([1, 2]).filter(func(x): return range(ROWS).any(func(z): return free.has(Vector2i(x, z)) and free.has(Vector2i(x + 1, z))))
	if fits.is_empty():
		return false
	_place(square, Vector2i(fits[0], _pick(range(ROWS).filter(func(z): return free.has(Vector2i(fits[0], z)) and free.has(Vector2i(fits[0] + 1, z))))), free, wanted)
	# There is always deep water somewhere, and something that goes up.
	var others: Array = must.filter(func(name): return true)
	for kind in ["wet", "tower"]:
		if not others.any(func(name): return Halls.ALL[name].has(kind)):
			others.append(_pick(_names(func(h): return h.has(kind) and not h.has("dock") and not h.has("arena") and not h.has("square"))))
	var rest := _mix(_names(func(h): return not h.has("dock") and not h.has("arena") and not h.has("square")).filter(func(name): return name not in others))
	var empty: int = 1 + rng.randi() % 3
	while others.size() < free.size() - empty:
		others.append(rest.pop_back())
	if others.size() > free.size():
		return false
	var cells := _mix(free.keys())
	for name in others:
		_place(name, cells.pop_back(), free, wanted)
	return _join()

static func _wide(name: String) -> int:
	return Halls.ALL[name].get("wide", 1)

func _place(name: String, cell: Vector2i, free: Dictionary, wanted: Array) -> void:
	var facts: Dictionary = Halls.ALL[name]
	var wide := _wide(name)
	var size := Vector2i(wide, 1) * CELL
	var x_way := Vector2i.RIGHT
	var z_way := Vector2i.DOWN
	if name not in wanted:
		# The submarine is always on the same side. All others lie any way round.
		if rng.randf() < 0.5:
			z_way = Vector2i.UP
		if rng.randf() < 0.5 and not facts.has("dock"):
			x_way = Vector2i.LEFT
		if wide == 1 and rng.randf() < 0.5 and not facts.has("dock"):
			var kept := x_way
			x_way = Vector2i(0, z_way.y)
			z_way = Vector2i(kept.x, 0)
	var origin := cell * CELL
	if x_way.x < 0 or z_way.x < 0:
		origin.x += size.x
	if x_way.y < 0 or z_way.y < 0:
		origin.y += CELL
	var ports := []
	for level in 2:
		for side: String in facts.get(["low", "high"][level], "").split(" ", false):
			var out: Vector2i = WAYS[SIDES.find(side[0])]
			var inner := int(side.substr(1)) if side.length() > 1 else (wide - 1 if out.x > 0 else 0)
			var turned := x_way * out.x + z_way * out.y
			var there := Vector2i(wide - 1 - inner if x_way.x < 0 else inner, 0)
			ports.append({cell = cell + there, way = turned, level = level})
	halls.append({name = name, cells = Rect2i(cell, Vector2i(wide, 1)), origin = origin, ax = x_way, az = z_way, ports = ports})
	for i in wide:
		free.erase(cell + Vector2i(i, 0))

## Joins neighbours until everyone can be reached, and then some more, for ways around.
func _join() -> bool:
	var pairs := []
	for a in halls.size():
		for b in range(a + 1, halls.size()):
			var between := []
			for one in halls[a].ports:
				for two in halls[b].ports:
					if one.cell + one.way == two.cell and one.way == -two.way:
						between.append({a = a, b = b, cell_a = one.cell, cell_b = two.cell, way = one.way, level_a = one.level, level_b = two.level})
			# Two halls side by side can meet in more than one place.
			var spots := {}
			for each in between:
				var key: Vector2i = each.cell_a
				if not spots.has(key):
					spots[key] = []
				spots[key].append(each)
			for key in spots:
				pairs.append(spots[key])
	pairs = _mix(pairs)
	var group := range(halls.size())
	var spare := []
	for choices in pairs:
		var a: int = group[choices[0].a]
		var b: int = group[choices[0].b]
		if a == b:
			spare.append(choices)
			continue
		for i in group.size():
			if group[i] == b:
				group[i] = a
		_link(choices)
	if group.any(func(g): return g != group[0]):
		return false
	for choices in spare:
		if rng.randf() < 0.72:
			_link(choices, true)
	return true

func _link(choices: Array, spare := false) -> void:
	var both := choices.any(func(c): return c.level_a == 0 and c.level_b == 0) and choices.any(func(c): return c.level_a == 1 and c.level_b == 1)
	for each in choices:
		each.both = both
	var mixed := _mix(choices)
	# Ways between the upper floors are rare enough: where there can be one, there mostly is.
	if rng.randf() < 0.7:
		mixed = mixed.filter(func(c): return c.level_a + c.level_b > 0) + mixed.filter(func(c): return c.level_a + c.level_b == 0)
	links.append({choices = mixed, spare = spare})
