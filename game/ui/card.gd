class_name Card
extends Control
## The big card of a thing you find or take: it turns like a coin, and then shows its picture and what it does.

const STAY := 2.8
## With another one waiting, or something new at your feet, a card leaves sooner.
const LEAST := 1.2
const SPIN := 0.75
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
	"chip_back": ["..#.#.#.#..", ".#########.", "##.......##", ".#.#####.#.", "##.#...#.##", ".#.#.#.#.#.", "##.#...#.##", ".#.#####.#.", "##.......##", ".#########.", "..#.#.#.#.."],
}
const WORDS := {chip = ["CHIP", "NEW CHIP"], deal = ["A DEAL", "DEAL MADE"], power = ["POWER", "NEW POWER"], gun = ["WEAPON", "NEW WEAPON"], fusion = ["WEAPON", "TWO GUNS IN ONE"], pet = ["CREATURE", "CAUGHT"]}

var run: Run
## What it shows now: {kind, id}, or nothing.
var entry := {}
## Yours already, or still at your feet.
var taken := false
var queue: Array[Dictionary] = []
var age := 0.0
var fade := 0.0
var font: Font

func watch(which: Run) -> void:
	run = which
	font = Menu.the_font()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	run.got.connect(func(kind: String, id: String): queue.append({kind = kind, id = id}))

## Everything the card says about a thing.
static func facts(kind: String, id: String) -> Dictionary:
	match kind:
		"chip": return {name = Data.CHIPS[id].name, about = Data.CHIPS[id].about, picture = PICTURES[id], colour = Color(0.3, 1, 0.9)}
		"deal": return {name = Data.DEALS[id].name, about = Data.DEALS[id].about, picture = PICTURES[id], colour = Color(1, 0.35, 0.7)}
		"power": return {name = Data.POWERS[id].name, about = Data.POWERS[id].about, picture = PICTURES[id], colour = Color(0.75, 0.55, 1)}
		"pet": return {name = Data.PETS[id].name, about = Data.PETS[id].about, picture = PICTURES[id], colour = Color(0.6, 1, 0.55)}
		"fusion": return {name = Data.FUSIONS[id].name, about = Data.FUSIONS[id].about, picture = Hud.SHAPES[id.get_slice("+", 1)], colour = Color(1, 0.5, 0.25)}
	var gun: Dictionary = Data.GUNS[id]
	var damage := "%d x %d" % [gun.pellets, gun.damage] if gun.pellets > 1 else "%d" % gun.damage
	return {name = gun.name, about = "%s damage, %.1f shots a second, %d rounds%s" % [damage, gun.rate, gun.magazine, ", keep it pressed" if gun.automatic else ""], picture = Hud.SHAPES[id], colour = Color(1, 0.78, 0.3)}

## What lies at your feet and has a card.
func _near() -> Dictionary:
	if run.over or not run.focus is Item:
		return {}
	var kind: String = {chip = "chip", gun = "gun", idol = "deal"}.get(run.focus.kind, "")
	return {kind = kind, id = run.focus.id} if kind else {}

func step(delta: float) -> void:
	age += delta
	var next := _near()
	if taken and entry and age < (LEAST if queue or next else STAY):
		pass
	elif queue:
		_show(queue.pop_front(), true)
	elif next != entry or taken:
		_show(next, false)
	fade = move_toward(fade, 1.0 if entry else 0.0, delta * 7)
	queue_redraw()

func _show(what: Dictionary, mine: bool) -> void:
	entry = what
	taken = mine
	age = 0
	if entry:
		fade = minf(fade, 0.4)

## How much of the front you see: 1 is all of it, 0 is its edge, and below that you see the back.
func face() -> float:
	return cos(_turn())

func _turn() -> float:
	var rest := 0.42 * sin(maxf(0, age - SPIN) * 2.2)
	# Two whole turns that slow down until the picture looks at you.
	return rest - TAU * 2 * pow(1 - clampf(age / SPIN, 0, 1), 2)

func box() -> Rect2:
	return Rect2(Vector2(size.x / 2 - _big(236), _big(164)), Vector2(_big(472), _big(168)))

func _big(points: float) -> float:
	return points * size.y / 720.0

func lines(text: String) -> PackedStringArray:
	var wide := box().size.x - _big(190)
	var found := PackedStringArray([""])
	for word in text.split(" "):
		var longer := (found[-1] + " " + word) if found[-1] else word
		if font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(_big(19))).x > wide:
			found.append(word)
		else:
			found[-1] = longer
	return found

func _process(delta: float) -> void:
	if run and run.player:
		step(delta)

func _draw() -> void:
	if entry.is_empty() or fade <= 0:
		return
	var what := facts(entry.kind, entry.id)
	var card := box()
	card.position.y -= _big(26) * (1 - fade)
	var ink: Color = what.colour
	var cut := _big(16)
	var shape := PackedVector2Array([card.position + Vector2(cut, 0), Vector2(card.end.x, card.position.y), card.end - Vector2(0, cut), card.end - Vector2(cut, 0), Vector2(card.position.x, card.end.y), card.position + Vector2(0, cut)])
	draw_colored_polygon(shape, Color(0.02, 0.02, 0.07, 0.86 * fade))
	shape.append(shape[0])
	draw_polyline(shape, Color(ink, fade), _big(2.2 if taken else 1.4))
	draw_rect(Rect2(card.position + Vector2(cut, _big(4)), Vector2(_big(60), _big(4))), Color(ink, fade))
	_coin(card.position + Vector2(_big(86), card.size.y / 2), what, Color(ink, fade))
	var left := card.position.x + _big(172)
	_words(Vector2(left, card.position.y + _big(34)), WORDS[entry.kind][int(taken)], 14, Color(ink, fade))
	_words(Vector2(left, card.position.y + _big(66)), what.name.to_upper(), 27, Color(1, 1, 1, fade))
	var y := card.position.y + _big(98)
	for line in lines(what.about):
		_words(Vector2(left, y), line, 19, Color(0.86, 0.94, 1, fade))
		y += _big(25)

func _words(at: Vector2, words: String, points: float, colour: Color) -> void:
	# A long name gets smaller letters, so that it stays on the card.
	var wide := box().end.x - _big(12) - at.x
	var tall := _big(points)
	tall *= minf(1, wide / font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(tall)).x)
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tall), colour)

## A round thing with a thick edge, seen from a side that changes all the time.
func _coin(middle: Vector2, what: Dictionary, ink: Color) -> void:
	var face := face()
	var side := sin(_turn())
	var half := _big(62)
	var thick := _big(11) * side
	var round := func(far: float, shift: float) -> PackedVector2Array:
		var points := PackedVector2Array()
		for i in 16:
			var way := Vector2.from_angle((i + 0.5) * TAU / 16)
			points.append(middle + Vector2(way.x * far * maxf(absf(face), 0.02) + shift, way.y * far))
		return points
	if fade > 0.9 and age > SPIN and age < SPIN + 0.5 and taken:
		var gone := (age - SPIN) * 2
		draw_arc(middle, half * (1 + gone * 0.7), 0, TAU, 32, Color(ink, 1 - gone), _big(4) * (1 - gone) + 1)
	for i in 9:
		var part := i / 8.0
		draw_colored_polygon(round.call(half, lerpf(thick, -thick, part) * signf(face if face else 1.0)), Color(ink.darkened(0.62 if i % 2 else 0.5), ink.a))
	var front := -thick * signf(face if face else 1.0)
	draw_colored_polygon(round.call(half, front), ink.darkened(0.25))
	draw_colored_polygon(round.call(half * 0.88, front), Color(ink.darkened(0.86), ink.a))
	var picture: Array = what.picture if face > 0 else PICTURES.chip_back
	var dot := half * 1.22 / maxf(picture[0].length(), picture.size())
	# It lights up when it comes to rest.
	var light := ink.lightened(0.75 * clampf(1 - (age - SPIN) * 2.5, 0, 1) if age > SPIN else 0.0) if face > 0 else ink.darkened(0.3)
	var from := Vector2(picture[0].length(), picture.size()) * -dot / 2
	for y in picture.size():
		for x in picture[y].length():
			if picture[y][x] == "#":
				var at := from + Vector2(x, y) * dot
				draw_rect(Rect2(middle + Vector2(at.x * absf(face) + front, at.y), Vector2(dot * absf(face) + 0.6, dot + 0.6)), light)
