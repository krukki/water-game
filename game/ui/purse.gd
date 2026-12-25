class_name Purse
extends Control
## What you own and who you are, at home: a plate like those in a submarine. A cog of salvage turns behind a brass window,
## and a needle shows what other divers think of you.

const GOLD := Color(1, 0.8, 0.33)
const BRASS := Color(0.79, 0.63, 0.29)
const INK := Color(0.02, 0.035, 0.085, 0.86)
const EDGE := Color(0.2, 0.95, 1)
const SOFT := Color(0.66, 0.79, 0.84)
const GOOD := Color(0.4, 1, 0.62)
const BAD := Color(1, 0.33, 0.45)
const SUB := [".....##......", ".....#.......", "....####.....", ".##########.#", "############.", "##.##.##.###.", "############.", ".##########.#"]
const SKULL := ["..#####..", ".#######.", "#########", "#..###..#", "#..###..#", "####.####", ".#######.", "..#.#.#..", "..#.#.#.."]
## The size of the plate on a screen of 720 points, and where it lies.
const SIZE := Vector2(352, 136)
const REST := Vector2(18, 16)
const MOST := 10

var salvage := 0
var escapes := 0
var deaths := 0
var reputation := 0
## What the plate shows right now. It runs after the numbers above.
var counted := 0.0
var needle := 0.0
## How far the cog has turned, and how fast it does.
var turn := 0.0
var haste := 0.0
## The last thing you got or paid, and how long you still see it.
var change := 0
var change_left := 0.0
## 0 lies at the left. A menu needs that place, so with one open it goes to the right, up to 1.
var aside := 0.0
var font: Font
var started := false

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	font = Menu.the_font()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func tell(data: Dictionary) -> void:
	if started and data.salvage != salvage:
		change = data.salvage - salvage
		change_left = 1.8
		haste = 9
	salvage = data.salvage
	escapes = data.escapes
	deaths = data.deaths
	reputation = data.reputation
	if not started:
		started = true
		counted = salvage
		needle = reputation
	queue_redraw()

func live(delta: float, menu_open := false) -> void:
	var before := [roundi(counted), snappedf(needle, 0.02), snappedf(turn, 0.05), snappedf(aside, 0.002), change_left > 0]
	counted = move_toward(counted, salvage, delta * maxf(30, absf(salvage - counted) * 5))
	needle = lerpf(needle, reputation, minf(1, delta * 5))
	haste = maxf(0, haste - delta * 6)
	turn = fposmod(turn + (0.25 + haste) * delta, TAU)
	change_left = maxf(0, change_left - delta)
	aside = move_toward(aside, 1.0 if menu_open else 0.0, delta * 4)
	if change_left > 0 or before != [roundi(counted), snappedf(needle, 0.02), snappedf(turn, 0.05), snappedf(aside, 0.002), false]:
		queue_redraw()

## What the other divers call you.
static func fame(value: int) -> String:
	if value <= -6:
		return "Feared"
	if value <= -2:
		return "Distrusted"
	if value < 2:
		return "Unknown"
	return "Trusted" if value < 6 else "Legend"

static func tone(value: float) -> Color:
	return SOFT.lerp(GOOD if value > 0 else BAD, clampf(absf(value) / 5, 0, 1))

func _draw() -> void:
	paint(self, size)

## on: whatever can be drawn on, so that a test can look at it as well.
func paint(on: Object, screen: Vector2) -> void:
	var one := screen.y / 720.0
	var from := (REST * one).lerp(Vector2(screen.x - (REST.x + SIZE.x) * one, REST.y * one), smoothstep(0, 1, aside))
	var at := func(x: float, y: float) -> Vector2: return from + Vector2(x, y) * one
	var points := func(all: Array) -> PackedVector2Array: return PackedVector2Array(all.map(func(p): return at.call(p[0], p[1])))
	# The plate starts behind the window. Its corners are cut like steel.
	var plate := [[46, 6], [338, 6], [352, 20], [352, 122], [338, 136], [30, 136], [16, 122], [16, 46]]
	on.draw_colored_polygon(points.call(plate), INK)
	on.draw_polyline(points.call(plate + [plate[0]]), Color(EDGE, 0.35), maxf(1, 1.5 * one))
	_window(on, at.call(44, 44), one)
	var wide := _say(on, at.call(98, 47), "%d" % roundi(counted), 36, one, GOLD)
	_say(on, at.call(98, 47) + Vector2(wide + 9 * one, 0), "Salvage", 15, one, SOFT)
	if change_left > 0:
		var part := change_left / 1.8
		_say(on, at.call(338, 47 - 12 * (1 - part)), "%+d" % change, 17, one, Color(GOOD if change > 0 else BAD, minf(1, part * 2)), 2)
	shape(on, SUB, at.call(100, 62), 2 * one, EDGE)
	_say(on, at.call(134, 78), "%d" % escapes, 20, one, Color.WHITE)
	var after := 134 + _wide("%d" % escapes, 20, one) / one + 6
	_say(on, at.call(after, 78), "Escapes", 13, one, SOFT)
	# Someone with many escapes needs more room for them.
	var next := maxf(226, after + _wide("Escapes", 13, one) / one + 12)
	shape(on, SKULL, at.call(next, 61), 2 * one, BAD)
	_say(on, at.call(next + 26, 78), "%d" % deaths, 20, one, Color.WHITE)
	_say(on, at.call(next + 32, 78) + Vector2(_wide("%d" % deaths, 20, one), 0), "Deaths", 13, one, SOFT)
	# What they think of you: red at the left, green at the right, and a needle in between.
	var name := fame(reputation)
	_say(on, at.call(32, 109), "Reputation", 14, one, SOFT)
	_say(on, at.call(338, 109), "%s  %+d" % [Lang.t(name), reputation] if reputation else Lang.t(name), 14, one, tone(reputation), 2)
	const LEFT := 32.0
	const STEP := 306.0 / (MOST * 2 + 1)
	for i in MOST * 2 + 1:
		var value := i - MOST
		var lit := value == 0 or (value > 0 and value <= roundi(needle)) or (value < 0 and value >= roundi(needle))
		var ink := SOFT if value == 0 else (GOOD if value > 0 else BAD)
		on.draw_rect(Rect2(at.call(LEFT + i * STEP + 1.5, 118 if value else 115), Vector2(STEP - 3, 7 if value else 13) * one), Color(ink, 1.0 if lit else 0.2))
	var tip := LEFT + (needle + MOST + 0.5) * STEP
	on.draw_colored_polygon(points.call([[tip - 5, 130], [tip + 5, 130], [tip, 123]]), Color.WHITE)

## A round window with rivets, and the cog behind it.
func _window(on: Object, middle: Vector2, one: float) -> void:
	on.draw_circle(middle, 41 * one, Color(0.02, 0.03, 0.07))
	on.draw_circle(middle, 38 * one, BRASS)
	on.draw_circle(middle, 30 * one, Color(0.36, 0.26, 0.1))
	on.draw_circle(middle, 28 * one, Color(0.02, 0.10, 0.15))
	for i in 8:
		var way := Vector2.from_angle((i + 0.5) * TAU / 8)
		on.draw_circle(middle + way * 34 * one, 2.4 * one, Color(0.98, 0.88, 0.56))
	cog(on, middle, 21 * one, turn)
	on.draw_arc(middle, 24 * one, PI * 1.08, PI * 1.42, 10, Color(1, 1, 1, 0.55), 2.5 * one)

## A cog made of dots, turned that far.
static func cog(on: Object, middle: Vector2, far: float, turned := 0.0, colour := GOLD) -> void:
	const DOTS := 19
	var dot := far * 2 / DOTS
	for y in DOTS:
		for x in DOTS:
			var to := (Vector2(x, y) + Vector2.ONE * 0.5) / DOTS * 2 - Vector2.ONE
			var way := to.length()
			var tooth := cos((to.angle() + turned) * 8) > -0.1
			if way > 0.98 or way < 0.3 or (way > 0.72 and not tooth):
				continue
			var light := 1.0 if way > 0.62 or way < 0.42 else 0.72
			light *= 1.12 - 0.3 * clampf(to.y * 0.5 + 0.5, 0, 1)
			on.draw_rect(Rect2(middle - Vector2.ONE * far + Vector2(x, y) * dot, Vector2.ONE * dot * 1.04), Color(colour.r * light, colour.g * light, colour.b * light, colour.a))

static func shape(on: Object, rows: Array, from: Vector2, dot: float, colour: Color) -> void:
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "#":
				on.draw_rect(Rect2(from + Vector2(x, y) * dot, Vector2.ONE * dot * 1.04), colour)

func _wide(words: String, points: float, one: float) -> float:
	return font.get_string_size(Lang.t(words), HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(points * one)).x

func _say(on: Object, at: Vector2, words: String, points: float, one: float, colour: Color, align := 0) -> float:
	var wide := _wide(words, points, one)
	at.x -= wide * align / 2.0
	on.draw_string_outline(font, at, Lang.t(words), HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(points * one), maxi(3, roundi(4 * one)), Color(0.03, 0.02, 0.08, 0.9 * colour.a))
	on.draw_string(font, at, Lang.t(words), HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(points * one), colour)
	return wide
