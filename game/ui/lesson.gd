class_name Lesson
extends Control
## The first time in a Breach the world waits, and your fishbowl shows in the middle of the screen what it is:
## your health. Then it swims to its corner. This draws the words. The bowl itself is the one of the display.

## words, more words, how long it stays, and how full the bowl is after so many seconds.
const STEPS := [
	{say = "This fishbowl is your life", more = "The more water, the more health. There is no number.", stay = 4.6, parts = [[0.0, 1.0]]},
	{say = "Every hit cracks the glass", more = "The water runs out until it stands as high as your health.", stay = 6.0, parts = [[0.0, 1.0], [0.7, 0.86], [1.7, 0.68], [2.7, 0.46]]},
	{say = "Red water means you are nearly dead", more = "Hide for a few seconds, and you catch your breath.", stay = 5.2, parts = [[0.0, 0.46], [0.5, 0.17]]},
	{say = "Healing mends it", more = "Kills, chests and medicine fill the bowl again.", stay = 5.0, parts = [[0.0, 0.17], [0.4, 0.5], [1.4, 0.78], [2.4, 1.0]]},
	{say = "It stays in this corner", more = "Look at it when you are hit. Keep the fish swimming.", stay = 4.4, parts = [[0.0, 1.0]]},
]
const MIDDLE := Vector2(640, 300)
const LARGE := 150.0
const FLIGHT := 1.1
## A click right after the last one does nothing, so that nobody skips by accident.
const LEAST := 0.35

var step := 0
var age := 0.0
var over := false
var font: Font

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	font = Menu.the_font()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func live(delta: float) -> void:
	if over:
		return
	age += delta
	if age > STEPS[step].stay:
		_go_on()
	queue_redraw()

func next() -> void:
	if age > LEAST:
		_go_on()

func _go_on() -> void:
	age = 0
	step += 1
	if step >= STEPS.size():
		step = STEPS.size() - 1
		over = true

## How full the bowl is right now.
func part() -> float:
	var found := 1.0
	for each in STEPS[step].parts:
		if age >= each[0]:
			found = each[1]
	return found

## How far the bowl is on its way to the corner.
func flown() -> float:
	if over:
		return 1.0
	return smoothstep(0, 1, clampf(age / FLIGHT, 0, 1)) if step == STEPS.size() - 1 else 0.0

## The middle of the bowl on a screen of 1280 by 720, and half its size.
func place() -> Array:
	var way := flown()
	var grown := smoothstep(0, 1, clampf(age / 0.6, 0, 1)) if step == 0 else 1.0
	return [MIDDLE.lerp(Hud.BOWL, way) - Vector2(0, 60 * sin(way * PI)), maxf(1, lerpf(LARGE, Hud.BOWL_SIZE, way) * grown)]

func _draw() -> void:
	paint(self, size)

func paint(on: Object, screen: Vector2) -> void:
	if over:
		return
	var one := screen.y / 720.0
	var last := step == STEPS.size() - 1
	# The world comes back while the bowl swims to its place.
	on.draw_rect(Rect2(Vector2.ZERO, screen), Color(0.005, 0.012, 0.04, lerpf(0.84, 0.5, flown()) * (minf(1, age * 3) if step == 0 else 1.0)))
	var see := clampf((age - (0.4 if step == 0 or last else 0.0)) * 4, 0, 1) * clampf((STEPS[step].stay - age) * 4, 0, 1)
	var middle := screen.x / 2
	_say(on, Vector2(middle, 566 * one), STEPS[step].say, 34, one, Color(Purse.GOLD, see))
	_say(on, Vector2(middle, 602 * one), STEPS[step].more, 19, one, Color(0.86, 0.95, 0.97, see))
	if last:
		# A ring that shows where it is now.
		var corner := Vector2(Hud.BOWL.x * screen.x / 1280.0, Hud.BOWL.y * one)
		for i in 2:
			var ring := fposmod(age * 0.8 + i * 0.5, 1.0)
			on.draw_arc(corner, (Hud.BOWL_SIZE + 10 + 34 * ring) * one, 0, TAU, 48, Color(Purse.GOLD, (1 - ring) * flown()), 3 * one)
	# One drop for each step. The full ones are behind you.
	for i in STEPS.size():
		var at := Vector2(middle + (i - (STEPS.size() - 1) / 2.0) * 24 * one, 646 * one)
		on.draw_circle(at, (6 if i == step else 4) * one, Purse.EDGE if i <= step else Color(Purse.SOFT, 0.35))
	_say(on, Vector2(middle, 682 * one), "Click to go on", 14, one, Color(Purse.SOFT, 0.75))

func _say(on: Object, at: Vector2, words: String, points: float, one: float, colour: Color) -> void:
	words = Lang.t(words)
	var tall := roundi(points * one)
	at.x -= font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x / 2
	on.draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, maxi(4, roundi(6 * one)), Color(0.03, 0.02, 0.08, 0.9 * colour.a))
	on.draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, colour)
