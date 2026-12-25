class_name Card
extends Control
## The boxes that say what something is and does, each with a coin that turns at its left side.
## One floats over every chip, gun and deal near you. What you have just taken flies to the list at the right.

const STAY := 3.4
## With another one waiting, a card leaves sooner.
const LEAST := 1.4
const SPIN := 0.75
## How far away you can read a box in the world, and how far away you still see its name.
const READ := 4.2
const SEEN := 11.0
const INK := Color(0.015, 0.02, 0.045)
const STRIPE := Color(0.25, 1, 0.5)
const WORDS := {chip = "NEW CHIP", black = "BLACK CHIP", deal = "DEAL MADE", power = "NEW POWER", gun = "NEW WEAPON", fusion = "TWO GUNS IN ONE", pet = "CAUGHT"}

var run: Run
## What you have just taken: {kind, id}, or nothing.
var entry := {}
var queue: Array[Dictionary] = []
var age := 0.0
var fade := 0.0
var font: Font
## How far open the box over each thing is, from 0 (only its name) to 1.
var open := {}
var time := 0.0
## Where the list of your chips ends, in points of a screen that is 720 high.
var below := 200.0
## The boxes of this moment, for whoever wants to know: {item, box, open}.
var boxes: Array[Dictionary] = []
## The black chip that wakes up now, and for how long already.
var waking := ""
## Whether something was there a moment ago, that has to be wiped off.
var drawn := false
var woke := 0.0
## How long the two coins fly, and how long you see all of it.
const CRASH := 0.42
const WAKING := 3.6

func watch(which: Run) -> void:
	run = which
	font = Menu.the_font()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	run.got.connect(_on_got)

func _on_got(kind: String, id: String) -> void:
	if kind != "black":
		queue.append({kind = kind, id = id})
		return
	# This one does not wait for the others.
	waking = id
	woke = 0
	Sfx.play("black_fly")

## Everything the card says about a thing.
static func facts(kind: String, id: String) -> Dictionary:
	match kind:
		"chip": return {name = Lang.t(Data.CHIPS[id].name), about = Lang.t(Data.CHIPS[id].about), picture = PICTURES[id], colour = Color(0.3, 1, 0.9)}
		"black": return {name = Lang.t(Data.BLACK[id].name), about = Lang.t(Data.BLACK[id].about), picture = PICTURES[id], colour = Black.WHITE, black = true}
		"deal": return {name = Lang.t(Data.DEALS[id].name), about = Lang.t(Data.DEALS[id].about), picture = PICTURES[id], colour = Color(1, 0.35, 0.7)}
		"power": return {name = Lang.t(Data.POWERS[id].name), about = Lang.t(Data.POWERS[id].about), picture = PICTURES[id], colour = Color(0.75, 0.55, 1)}
		"pet": return {name = Lang.t(Data.PETS[id].name), about = Lang.t(Data.PETS[id].about), picture = PICTURES[id], colour = Color(0.6, 1, 0.55)}
		"fusion": return {name = Lang.t(Data.FUSIONS[id].name), about = Lang.t(Data.FUSIONS[id].about), picture = Hud.SHAPES[id.get_slice("+", 1)], colour = Color(1, 0.5, 0.25)}
	var gun: Dictionary = Data.GUNS[id]
	var damage := "%d x %d" % [gun.pellets, gun.damage] if gun.pellets > 1 else "%d" % gun.damage
	if gun.has("about_it"):
		return {name = Lang.t(gun.name), about = Lang.t(gun.about_it), picture = Hud.SHAPES[id], colour = Color(1, 0.78, 0.3)}
	return {name = Lang.t(gun.name), about = Lang.t("%s damage, %.1f shots a second, %d rounds%s") % [damage, gun.rate, gun.magazine, Lang.t(", keep it pressed") if gun.automatic else ""], picture = Hud.SHAPES[id], colour = Color(1, 0.78, 0.3)}

## The kind of card that a thing in the world has, or nothing.
static func kind_of(item: Item) -> String:
	return {chip = "chip", gun = "gun", idol = "deal"}.get(item.kind, "")

func step(delta: float) -> void:
	time += delta
	age += delta
	if entry and age < (LEAST if queue else STAY):
		pass
	elif queue:
		entry = queue.pop_front()
		age = 0
		fade = minf(fade, 0.3)
	else:
		entry = {}
	fade = move_toward(fade, 1.0 if entry else 0.0, delta * 7)
	if waking:
		var before := woke
		woke += delta
		if before < CRASH and woke >= CRASH:
			Sfx.play("black_crash")
		if woke > WAKING:
			waking = ""
	_step_boxes(delta)
	var busy := waking != "" or not boxes.is_empty() or fade > 0
	if busy or drawn:
		queue_redraw()
	drawn = busy

func _step_boxes(delta: float) -> void:
	boxes.clear()
	if run.over or run.player.puppet:
		return
	var near := []
	for item in run.items:
		if kind_of(item) == "" or item.done or item.flying():
			continue
		var gap := item.position.distance_to(run.player.position)
		if gap < SEEN and not run.eye.is_position_behind(_top(item)) and run.city.sees(run.player.eyes(), item.position + Vector3.UP * 1.1):
			near.append([gap, item])
	near.sort_custom(func(a, b): return a[0] < b[0])
	var now := {}
	for i in near.size():
		var item: Item = near[i][1]
		# Only the one you would take tells you everything.
		var goal := 1.0 if near[i][0] < READ and (run.focus == item or (run.focus is not Item and i == 0)) else 0.0
		now[item] = move_toward(open.get(item, 0.0), goal, delta * 7)
	open = now
	for pair in near:
		var item: Item = pair[1]
		var part := smoothstep(0, 1, open[item])
		# Smaller when it is far away, but never too small to read.
		var scale := clampf(3.4 / maxf(pair[0], 0.1), 0.62, 1.0)
		var wide := box_size(item, part) * scale
		var foot := run.eye.unproject_position(_top(item))
		var box := Rect2(foot - Vector2(wide.x / 2, wide.y + _big(16) * scale), wide)
		if item == run.focus:
			# What you can take now never leaves the screen.
			box.position = box.position.clamp(Vector2(_big(20), _big(118)), size - wide - Vector2(_big(20), _big(150)))
		# The list of your goals and chips stays free.
		var free := size.x - _big(330)
		if box.position.y < _big(below + 8) and box.end.x > free and box.position.x < size.x:
			box.position.x = maxf(_big(20), free - wide.x)
		for tries in 6:
			for other in boxes:
				if other.box.grow(_big(3)).intersects(box):
					box.position.y = other.box.position.y - box.size.y - _big(5)
		boxes.append({item = item, box = box, foot = foot, part = part, scale = scale, seen = clampf((SEEN - pair[0]) / 2, 0, 1)})

static func _top(item: Item) -> Vector3:
	return item.position + Vector3.UP * (2.35 if item.kind == "idol" else 1.5)

## How much of the front of the new coin you see: 1 is all of it, 0 is its edge, and below that you see the back.
func face() -> float:
	return cos(_turn())

func _turn() -> float:
	var rest := 0.42 * sin(maxf(0, age - SPIN) * 2.2)
	# Two whole turns that slow down until the picture looks at you.
	return rest - TAU * 2 * pow(1 - clampf(age / SPIN, 0, 1), 2)

## A coin in the world turns all the time, but lingers on its picture.
func _world_turn() -> float:
	return time * 1.9 - 0.42 * sin(time * 3.8)

func _big(points: float) -> float:
	return points * size.y / 720.0

const WIDE := 316.0
const LINE := 19.0

func box_size(item: Item, part := 1.0) -> Vector2:
	var what := facts(kind_of(item), item.id)
	var small := Vector2(font.get_string_size(what.name.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 62, 38)
	var large := Vector2(WIDE, (50 if item.kind == "idol" else 74) + lines(what.about).size() * LINE)
	var now := small.lerp(large, part)
	return Vector2(_big(now.x), _big(now.y))

## The words of a box, broken into lines.
func lines(text: String, wide := WIDE - 98) -> PackedStringArray:
	var found := PackedStringArray([""])
	for word in text.split(" "):
		var longer := (found[-1] + " " + word) if found[-1] else word
		if font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > wide:
			found.append(word)
		else:
			found[-1] = longer
	return found

## The box of what you have just taken, under the list of your chips.
func box() -> Rect2:
	var what := facts(entry.kind, entry.id) if entry else {about = ""}
	var wide := Vector2(_big(WIDE), _big(72 + lines(what.about).size() * LINE))
	return Rect2(Vector2(size.x - wide.x - _big(66), _big(below + 12)), wide)

func _process(delta: float) -> void:
	if run and run.player:
		step(delta)

## Two coins fly at each other from the sides, and where they meet there is a black one.
func _draw_waking() -> void:
	var what := facts("black", waking)
	var middle := Vector2(size.x / 2, size.y * 0.27)
	var out := clampf((WAKING - woke) / 0.35, 0, 1)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.0, 0.05, 0.42 * out * clampf(woke / 0.15, 0, 1)))
	if woke < CRASH:
		var part := pow(woke / CRASH, 2.2)
		for i in 2:
			var half := facts("chip", Data.BLACK[waking].pair[i])
			var side := -1.0 if i == 0 else 1.0
			for ghost in range(4, -1, -1):
				var late := clampf(part - ghost * 0.05, 0, 1)
				var at := middle + Vector2(side * lerpf(size.x * 0.52, _big(26), late), -sin(late * PI) * _big(46))
				coin(self, at, _big(34) * (1 - 0.1 * ghost), half.picture, Color(half.colour, 1.0 if ghost == 0 else 0.16), side * woke * 13)
		return
	var since := woke - CRASH
	var flash := clampf(1 - since * 4, 0, 1)
	for i in 18:
		# Splinters of light that slow down as they fly.
		var way := Vector2.from_angle(i * TAU / 18 + 0.4 * sin(i * 7.0))
		var far := _big(60 + 190 * (1 - pow(1 - clampf(since * 1.5, 0, 1), 3)) * (0.6 + 0.4 * sin(i * 3.7)))
		var left := clampf(1 - since * 1.2, 0, 1)
		if left > 0:
			draw_line(middle + way * far * 0.75, middle + way * far, Color(Color(0.75, 0.45, 1) if i % 2 else Black.WHITE, left), _big(4) * left + 1)
	for ring in 2:
		var wide := clampf(since * (1.5 - 0.5 * ring), 0, 1)
		draw_arc(middle, _big(40 + 260 * wide), 0, TAU, 56, Color(0.7, 0.4, 1, (1 - wide) * 0.8), _big(7) * (1 - wide) + 1)
	var grown := 1 + 0.55 * clampf(1 - since * 5, 0, 1)
	draw_circle(middle, _big(62), Color(0.6, 0.3, 1, 0.16 * out))
	coin(self, middle, _big(50) * grown, what.picture, Color(what.colour, out), -TAU * 2 * pow(1 - clampf(since / 0.9, 0, 1), 2) + 0.35 * sin(maxf(0, since - 0.9) * 2.2), flash, true, true)
	if flash > 0:
		draw_circle(middle, _big(90) * (1.4 - flash * 0.4), Color(1, 0.95, 1, flash))
	var shown := clampf((since - 0.25) * 5, 0, 1) * out
	var lines_of := lines(what.about, 330)
	var there := Rect2(middle + Vector2(-_big(210), _big(66)), Vector2(_big(420), _big(74 + lines_of.size() * LINE)))
	frame(self, there, Color(0.75, 0.5, 1), shown, _big(1))
	_middle(there.position.y + _big(20), Lang.t(WORDS.black), 12, Color(0.8, 0.55, 1, shown))
	_middle(there.position.y + _big(47), what.name.to_upper(), 26, Color(1, 1, 1, shown))
	var y := there.position.y + _big(70)
	for line in lines_of:
		_middle(y, line, 15, Color(0.86, 0.9, 1, shown))
		y += _big(LINE)

func _middle(y: float, words: String, points: float, colour: Color) -> void:
	var tall := maxi(1, int(_big(points)))
	draw_string(font, Vector2(size.x / 2 - font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x / 2, y), words, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, colour)

func _draw() -> void:
	if waking:
		_draw_waking()
	var screen := Rect2(Vector2.ZERO, size)
	for i in range(boxes.size() - 1, -1, -1):
		if is_instance_valid(boxes[i].item) and screen.intersects(boxes[i].box):
			_draw_box(boxes[i])
	if entry and fade > 0:
		var what := facts(entry.kind, entry.id)
		var there := box()
		there.position.x += _big(60) * (1 - fade)
		var ink: Color = what.colour
		frame(self, there, ink, fade, _big(1))
		_coin(there.position + Vector2(_big(42), there.size.y / 2), _big(27), what, Color(ink, fade), _turn(), age)
		_words(there.position + Vector2(_big(82), _big(22)), Lang.t(WORDS[entry.kind]), 11, Color(STRIPE, fade), there)
		_words(there.position + Vector2(_big(82), _big(43)), what.name.to_upper(), 18, Color(1, 1, 1, fade), there)
		var y := _big(62)
		for line in lines(what.about):
			_words(there.position + Vector2(_big(82), y), line, 14, Color(0.82, 0.92, 1, fade), there)
			y += _big(LINE)

## A black box with two cut corners, a thin edge, and a green stripe down its left side.
static func frame(on: CanvasItem, box: Rect2, ink: Color, much: float, unit: float) -> void:
	var cut := minf(12 * unit, box.size.y * 0.35)
	var shape := PackedVector2Array([box.position, Vector2(box.end.x - cut, box.position.y), Vector2(box.end.x, box.position.y + cut), box.end, Vector2(box.position.x + cut, box.end.y), Vector2(box.position.x, box.end.y - cut)])
	on.draw_colored_polygon(shape, Color(INK, 0.88 * much))
	# Fine lines, like an old screen.
	var y := box.position.y + 5 * unit
	while y < box.end.y - 3 * unit:
		on.draw_rect(Rect2(box.position.x + cut, y, box.size.x - cut * 2, maxf(1, unit)), Color(ink, 0.035 * much))
		y += 4 * unit
	shape.append(shape[0])
	on.draw_polyline(shape, Color(ink, 0.8 * much), maxf(1, 1.4 * unit))
	on.draw_rect(Rect2(box.position, Vector2(4 * unit, box.size.y - cut)), Color(STRIPE, much))
	# Corner marks.
	on.draw_line(box.end - Vector2(20 * unit, 4 * unit), box.end - Vector2(5 * unit, 4 * unit), Color(ink, much), maxf(1, 2 * unit))
	on.draw_line(box.end - Vector2(4 * unit, 20 * unit), box.end - Vector2(4 * unit, 5 * unit), Color(ink, much), maxf(1, 2 * unit))
	for i in 3:
		on.draw_rect(Rect2(Vector2(box.end.x - cut - (i + 1) * 9 * unit, box.position.y + 4 * unit), Vector2(6, 2.5) * unit), Color(STRIPE, (0.9 - 0.3 * i) * much))

func _draw_box(each: Dictionary) -> void:
	var item: Item = each.item
	var there: Rect2 = each.box
	var part: float = each.part
	var seen: float = each.seen
	var scale: float = each.scale
	var what := facts(kind_of(item), item.id)
	var ink: Color = what.colour
	# A thin line down to the thing itself.
	var foot := Vector2(clampf(each.foot.x, there.position.x + 14, there.end.x - 14), there.end.y)
	draw_polyline(PackedVector2Array([foot, foot.lerp(each.foot, 0.4), each.foot]), Color(ink, 0.7 * seen), _big(1.5))
	draw_circle(each.foot, _big(3) * scale, Color(ink, seen))
	frame(self, there, ink, seen, _big(scale))
	var half := lerpf(12, 28, part) * scale
	var middle := there.position + Vector2(_big(lerpf(24, 44, part) * scale), there.size.y / 2 - _big((0 if item.kind == "idol" else 9) * part * scale))
	_coin(middle, _big(half), what, Color(ink, seen), _world_turn(), 9)
	var left := lerpf(44, 86, part) * scale
	_words(there.position + Vector2(_big(left), _big(lerpf(25, 28, part) * scale)), what.name.to_upper(), lerpf(16, 19, part) * scale, Color(1, 1, 1, seen), there)
	if part < 0.6:
		return
	var late := (part - 0.6) / 0.4 * seen
	var y := 48.0
	for line in lines(what.about):
		_words(there.position + Vector2(_big(left), _big(y * scale)), line, 14.5 * scale, Color(0.82, 0.92, 1, late), there)
		y += LINE
	if item.kind == "idol":
		# This one has to be held, and has a bar of its own.
		return
	var press := Lang.t("TAKE IT")
	if item.kind == "chip" and wakes(item.id):
		press = Lang.t("WAKES %s") % Lang.t(Data.BLACK[wakes(item.id)].name).to_upper()
	if item.kind == "gun" and run.has_gun(item.id):
		press = Lang.t("BREAK IT UP FOR SALVAGE")
	elif item.kind == "gun" and run.player.guns.size() >= run.gun_slots():
		press = Lang.t("SWAP FOR %s") % Lang.t(run.player.guns[run.gives_way()].data.name).to_upper()
	var key := Rect2(there.position + Vector2(_big(left), there.size.y - _big(22) * scale), Vector2(_big(18), _big(16)) * scale)
	draw_rect(key, Color(STRIPE, late))
	_words(key.position + Vector2(_big(4.5), _big(13)) * scale, "E", 13 * scale, Color(INK, late), there)
	_words(key.position + Vector2(_big(25), _big(13)) * scale, press, 12.5 * scale, Color(STRIPE, late), there)

## The black chip that would wake up if you took this chip now, or nothing.
func wakes(id: String) -> String:
	return run.wakes(id)

func _words(at: Vector2, words: String, points: float, colour: Color, there: Rect2) -> void:
	# A long name gets smaller letters, so that it stays in its box.
	var wide := there.end.x - _big(10) - at.x
	var tall := _big(points)
	tall *= minf(1, wide / maxf(1, font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(1, roundi(tall))).x))
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(1, int(tall)), colour)

func _coin(middle: Vector2, half: float, what: Dictionary, ink: Color, turn: float, since: float) -> void:
	coin(self, middle, half, what.picture, ink, turn, 0.75 * clampf(1 - (since - SPIN) * 2.5, 0, 1) if since > SPIN else 0.0, since > 8)
	if since > SPIN and since < SPIN + 0.5:
		var gone := (since - SPIN) * 2
		draw_arc(middle, half * (1 + gone * 0.7), 0, TAU, 32, Color(ink, (1 - gone) * ink.a), _big(3) * (1 - gone) + 1)

## A round thing with a thick edge, seen from a side that changes all the time. bright: how much it lights up. both: with its picture on the back too.
static func coin(on: CanvasItem, middle: Vector2, half: float, picture: Array, ink: Color, turn: float, bright := 0.0, both := false, black := false) -> void:
	var face := cos(turn)
	var thick := half * 0.18 * sin(turn)
	var round := func(far: float, shift: float) -> PackedVector2Array:
		var points := PackedVector2Array()
		for i in 16:
			var way := Vector2.from_angle((i + 0.5) * TAU / 16)
			points.append(middle + Vector2(way.x * maxf(far * absf(face), 0.8) + shift, way.y * far))
		return points
	if absf(thick) > 0.4:
		for i in 7:
			on.draw_colored_polygon(round.call(half, lerpf(thick, -thick, i / 6.0) * signf(face if face else 1.0)), Color(Color(0.36, 0.2, 0.5) if black else ink.darkened(0.62 if i % 2 else 0.5), ink.a))
	var front := -thick * signf(face if face else 1.0)
	on.draw_colored_polygon(round.call(half, front), Color(0.62, 0.36, 0.9, ink.a) if black else ink.darkened(0.2))
	on.draw_colored_polygon(round.call(half * 0.9 if black else half * 0.88, front), Color(0.015, 0.01, 0.03, ink.a) if black else Color(ink.darkened(0.86), ink.a))
	var rows: Array = picture if face > 0 or both else PICTURES.chip_back
	var dot := half * 1.22 / maxf(rows[0].length(), rows.size())
	var light := ink.lightened(bright) if face > 0 or both else ink.darkened(0.3)
	var from := Vector2(rows[0].length(), rows.size()) * -dot / 2
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "#":
				var at := from + Vector2(x, y) * dot
				on.draw_rect(Rect2(middle + Vector2(at.x * absf(face) + front, at.y), Vector2(dot * absf(face) + 0.6, dot + 0.6)), light)

const PICTURES := {
	"chain_shock": ["....##.....", "...##......", "..##.......", ".######....", "....##...##", "...##...##.", "..##...####", ".##......##", "##..##..#..", "...##......", "..##......."],
	"leaky_pipes": ["###........", "########...", "#########..", "###...####.", "........##.", ".......####", "...........", "........#..", ".......###.", ".......###.", "########.##"],
	"live_wire": [".....##....", "....##.....", "...#####...", ".....##....", "....##.....", "....#......", "...........", ".##...##...", "#..#.#..#.#", "....#....#.", "###########"],
	"hollow_point": ["....###....", "...#####...", "..##...##..", ".##.....##.", ".#..#.#..#.", ".#.......#.", ".##.###.##.", "..#######..", "..#.#.#.#..", "..#.#.#.#..", "...#####..."],
	"hair_trigger": ["###########", "###########", "..##...#...", "..#..#..#..", "..#..##.#..", "..#...#.#..", "..##.##.#..", "...#####...", "...........", "#.#.#.#.#.#", "#.#.#.#.#.#"],
	"ricochet": ["#..........", "##.........", ".##....####", "..##.....##", "...##...###", "....##.##.#", ".....###...", "......#....", "###########", "#.#.#.#.#.#", ".#.#.#.#.#."],
	"swarm_link": ["##.......##", ".#.......#.", ".#########.", "...#####...", "..##.#.##..", "..#######..", "...#####...", "..#.....#..", ".#.......#.", ".....#.....", "....###...."],
	"overwatch": [".....#.....", "...#####...", "..#..#..#..", ".#.......#.", ".#...#...#.", "###.###.###", ".#...#...#.", ".#.......#.", "..#..#..#..", "...#####...", ".....#....."],
	"scrap_feed": ["...##.##...", "..#######..", ".##.....##.", "###..#..###", ".#...#...#.", ".#.#####.#.", ".#...#...#.", "###..#..###", ".##.....##.", "..#######..", "...##.##..."],
	"backdoor": [".#######...", ".#.....#...", ".#.....#...", ".#.....####", ".#...#..##.", ".#..#####..", ".#...#..##.", ".#.....####", ".#.....#...", ".#.....#...", ".#######..."],
	"contagion": [".....#.....", "..#..#..#..", "...#####...", "..##.####..", ".####.####.", "####.######", ".###.#.###.", "..#######..", "...#####...", "..#..#..#..", ".....#....."],
	"adrenal_pump": [".##...##...", "####.####..", "#########..", "####.####..", "###.#.##...", ".#.###.#...", "...###...##", "....#...##.", "......##.##", ".....##.##.", "......##.##"],
	"holster": ["###########", "#.#.#.#.#.#", "###########", "...######..", "...#....#..", "...#.##.#..", "...#.##.#..", "....#..#...", "....#..#...", "....####...", "...........",],
	"drowned_strength": ["..##.##.##.", ".#########.", ".##.##.###.", ".#########.", "..#######..", "...#####...", "...#####...", "...........", ".#...#...#.", "#.#.#.#.#.#", "...#...#..."],
	"glass_blood": [".....#.....", "....###....", "....#.#....", "...##.##...", "..##.#.##..", "..#..#..#..", ".##.#...##.", ".#...#...#.", ".##.#...##.", "..##...##..", "...#####..."],
	"golden_teeth": [".###...###.", "###########", "##.#####.##", "###########", "###########", ".#########.", ".####.####.", ".###...###.", "..##...##..", "..##...##..", "..#.....#.."],
	"hungry_guns": ["........###", "..#########", "###########", "#.#.#.#.###", "........##.", ".......##..", "#.#.#.###..", "########...", "..####.....", "..###......", "..###......"],
	"loud_heart": [".##.....##.", "####...####", "#####.#####", "###########", "##.###.####", "...#.#...##", ".####.####.", "..#######..", "...#####...", "....###....", ".....#....."],
	"arc": ["#....#....#", ".#...#...#.", "..#.....#..", "....###....", "...#####...", "##.#####.##", "...#####...", "....###....", "..#.....#..", ".#...#...#.", "#....#....#"],
	"swarm": [".#.#...#.#.", "..#.....#..", ".###...###.", "..#.....#..", "...........", "...#...#...", "....###....", "...#####...", "....###....", "...#.#.#...", "....#.#...."],
	"quake": [".....#.....", "....#.#....", ".....#.....", "...#####...", ".....#.....", ".....#.....", "#....#....#", "##...#...##", ".##..#..##.", "..#######..", "....###...."],
	"blink": ["#.#..##....", ".....##....", "#.#.####...", "...#.##.#..", "#.#..##.#..", "....####...", "#.#.#..#...", "...##..##..", "#.#.#...#..", "...#....##.", "#.#........"],
	"lamp_squid": [".....#.....", "....###....", "...#####...", "..#######..", "..#.###.#..", "..#######..", "...#####...", "..#.#.#.#..", ".#..#.#..#.", ".#.#...#.#.", "..##...##.."],
	"coin_crab": ["##.......##", "#.#.....#.#", ".##.#.#.##.", "..#.#.#.#..", "..#######..", ".####.####.", "####.#.####", ".####.####.", "#.#######.#", ".#.#...#.#.", "#..#...#..#"],
	"volt_shrimp": ["........#.#", "...###..##.", "..#####.#..", ".###.####..", ".##..####..", ".##........", ".###..##...", "..###..##..", "...####.##.", ".....####..", "......#...."],
	"dart_ray": [".....#.....", "....###....", "...#####...", "..#.###.#..", ".#########.", "###########", "##..###..##", "#....#....#", ".....#.....", ".....#.....", "......##..."],
	"blackwater_eel": ["..#####....", ".##...##...", ".##.#..#...", ".####.###..", "...#.......", "...##......", "....####...", "......###..", "#......##..", "##....###..", ".#######..."],
	"burst_tank": [".....#.....", ".#..###..#.", "..#.....#..", "....###....", "#..#####..#", "##.##.##.##", "#..#####..#", "....###....", "..#.....#..", ".#..###..#.", ".....#....."],
	"cold_rounds": [".....#.....", "...#.#.#...", "#...###...#", ".##..#..##.", "...#.#.#...", ".####.####.", "...#.#.#...", ".##..#..##.", "#...###...#", "...#.#.#...", ".....#....."],
	"blood_tap": ["######.....", "#########..", "..##..###..", "..##...##..", "...........", ".......#...", "......###..", ".....#####.", ".....#.###.", ".....#####.", "......###.."],
	"last_breath": [".##.....##.", "####...####", "#####.#####", "####.######", "#####.#####", ".###.#####.", "..###.###..", "...#.###...", "....#.#....", ".....#.....", ".....#....."],
	"deep_pockets": ["#.#.#.#.#.#", "#.#.#.#.#.#", "###########", "#.........#", "#.#######.#", "#.........#", "#.#######.#", "#.........#", "#.#######.#", "##.......##", ".#########."],
	"thorn_coat": ["#....#....#", ".#...#...#.", "..#.###.#..", "...#####...", "..##.#.##..", "####.#.####", "..##...##..", "...#####...", "..#.###.#..", ".#...#...#.", "#....#....#"],
	"needle_tip": ["..........#", ".........##", "..#.#...##.", "..#.#..##..", "..#.#.##...", "..#.###....", "..#.##.....", "..###......", "..##.......", ".##........", "##........."],
	"echo": ["##.........", "###..#..#..", "####..#..#.", "#####.#..#.", "#####.##.##", "#####.##.##", "#####.##.##", "#####.#..#.", "####..#..#.", "###..#..#..", "##........."],
	"cold_open": ["...........", "..#######..", ".#.......#.", "#...###...#", "#..#####..#", "#...###...#", ".#.......#.", "..#######..", ".#...#...#.", "#....#....#", ".....#....."],
	"fat_wallet": ["...#####...", "..#.....#..", "###########", "#.........#", "#....######", "#....#..#.#", "#....######", "#.........#", "#.........#", "###########", ".#.#.#.#.#."],
	"power_line": ["......##...", ".....##....", "....#####..", "......##...", ".....##....", "....##.....", "###.#...###", "#.##.#.#..#", ".....#.....", "###..#..###", ".####.####."],
	"smart_round": ["...####....", "..#....#...", ".#..##..#..", ".#..##..#..", ".#......#..", "..#....#...", "...####....", "......#....", "###..#...##", "..###...##.", "...#######."],
	"hive": ["....###....", "...#...#...", ".###...###.", "#...###...#", "#...#.#...#", "#...###...#", ".###...###.", "#...#.#...#", "#...###...#", "#...#.#...#", ".###...###."],
	"plague": ["...#####...", "..#######..", ".##..#..##.", ".##..#..##.", ".####.####.", "..#######..", "...#.#.#...", "#..#####..#", ".##.....##.", "...##.##...", ".##.....##."],
	"overclock": ["...#####...", ".##..#..##.", ".#...#...#.", "#....#....#", "#....#....#", "#....####.#", "#.........#", "#..#...#..#", ".#.##..##..", ".#####.####", "...##...##."],
	"tesla_turret": ["#...###...#", ".#.#####.#.", "..#.###.#..", "#.##...##.#", ".#..###..#.", ".....#.....", "....###....", ".....#.....", "....###....", "...#####...", ".#########."],
	"chip_back": ["..#.#.#.#..", ".#########.", "##.......##", ".#.#####.#.", "##.#...#.##", ".#.#.#.#.#.", "##.#...#.##", ".#.#####.#.", "##.......##", ".#########.", "..#.#.#.#.."],
}
