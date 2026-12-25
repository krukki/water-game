class_name Bowl
extends ColorRect
## Your health is a round fish bowl. Hits crack its glass, and the water runs out of the cracks.
## Healing mends the glass and fills it up again. There is no number: this is all that tells you how you are doing.

const CRACKS := 9
## The bowl is this much of the drawing. The rest is room for the water that sprays out.
const ROOM := 1.75
const FISH := [
	["..###..#", ".######.", "##.####.", ".######.", "..###..#"],
	["..###.##", ".#####..", "##.###..", ".#####..", "..###.##"],
]
const GLASS := "
shader_type canvas_item;
uniform float dots = 120.0;
uniform float room = 1.75;
// How high the water stands, how it leans, and how wild it is.
uniform float level = -0.5;
uniform float lean = 0.0;
uniform float wild = 0.0;
uniform float low = 0.0;
uniform float flash = 0.0;
uniform float clock = 0.0;
float hash(vec2 at) { return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 cell = floor(UV * dots) + 0.5;
	vec2 at = (cell / dots * 2.0 - 1.0) * room;
	float far = length(at);
	vec4 paint = vec4(0.0);
	bool inside = far < 0.93 && at.y > -0.78 && at.y < 0.86;
	vec3 tone = mix(vec3(0.02, 0.42, 0.95), vec3(0.85, 0.05, 0.3), low);
	vec3 light = mix(vec3(0.25, 0.95, 1.0), vec3(1.0, 0.45, 0.6), low);
	if (inside) {
		paint = vec4(0.015, 0.025, 0.08, 0.66);
		float wide = sqrt(max(0.0, 0.865 - level * level));
		// You look down on the water a little, so its surface is a flat round.
		float wave = lean * at.x + wild * 0.07 * sin(at.x * 7.0 + clock * 9.0) + 0.012 * sin(at.x * 5.0 - clock * 2.2);
		float top = level + wave;
		float bend = 0.13 * sqrt(max(0.0, 1.0 - (at.x * at.x) / max(0.001, wide * wide)));
		if (at.y > top - bend) {
			float deep = clamp((at.y - top) / 1.3, 0.0, 1.0);
			paint = vec4(mix(tone * 1.25, tone * 0.38, deep), 0.92);
			// Light that swims on the walls.
			float net = sin(at.x * 9.0 + clock * 1.3 + sin(at.y * 8.0 - clock)) * sin(at.y * 10.0 - clock * 0.9);
			paint.rgb += light * 0.13 * step(0.72, net);
			if (at.y < top + bend) { paint = vec4(mix(tone, light, 0.55), 0.95); }
			if (abs(at.y - (top + bend)) < 0.022) { paint = vec4(light * 1.1, 1.0); }
		}
		// Gravel on the bottom.
		float heap = 0.70 + 0.04 * sin(at.x * 6.0 + 1.0) + 0.05 * abs(at.x);
		if (at.y > heap) {
			float stone = hash(floor(cell / 2.0));
			paint = vec4(mix(vec3(0.55, 0.12, 0.62), vec3(1.0, 0.42, 0.72), stone) * (at.y > level ? 0.85 : 0.6), 1.0);
		}
	}
	// The wall, thicker towards the bottom, with two glints on its left shoulder.
	bool wall = far < 1.0 && far >= 0.93 && at.y > -0.76 && at.y < 0.90 || at.y >= 0.86 && at.y < 0.94 && abs(at.x) < 0.5;
	if (wall) { paint = vec4(mix(vec3(0.35, 0.75, 0.9), vec3(1.0), 0.25 + 0.5 * step(0.4, -at.x - at.y)), 0.95); paint.rgb = mix(paint.rgb, vec3(1.0, 0.12, 0.3), low * 0.75); }
	float turn = atan(at.y, at.x);
	if (abs(far - 0.78) < 0.035 && (abs(turn + 2.55) < 0.33 || abs(turn + 2.02) < 0.06)) { paint = mix(paint, vec4(1.0), 0.75); }
	if (abs(far - 0.80) < 0.022 && abs(turn - 0.45) < 0.28) { paint = mix(paint, vec4(1.0), 0.35); }
	// The open mouth with its lip.
	float lip = length(vec2(at.x / 0.70, (at.y + 0.78) / 0.15));
	if (lip < 1.0) { paint = lip < 0.80 ? vec4(0.03, 0.06, 0.14, 0.85) : vec4(mix(vec3(0.45, 0.85, 1.0), vec3(1.0), step(at.y, -0.80) * 0.5), 1.0); }
	if (paint.a > 0.0) { paint.rgb = mix(paint.rgb, vec3(1.0), flash * 0.6); }
	COLOR = paint;
}"

## Holes in the glass: {at: from the middle of the bowl, 1 is its wall, lines, side, deep}. The first ones break first.
var cracks: Array[Dictionary] = []
## How much is left, from 0 to 1, and how much the bowl shows right now.
var part_left := 1.0
var shown := 1.0
var open := 0
## Drops in the air: {at, way, left}.
var drops: Array[Dictionary] = []
var spray := 0.0
var flash := 0.0
var lean := 0.0
var lean_speed := 0.0
var wild := 0.0
var clock := 0.0
var fish := Vector2(0.1, 0.2)
var fish_way := 1.0
var front: Control
var rng := RandomNumberGenerator.new()
var owing := 0.0
## How much larger than usual it is shown, with larger dots.
var zoom := 1.0

## Where the water stands with so much health: from -0.56 near the mouth to 0.68 just over the gravel.
static func level(part: float) -> float:
	return lerpf(0.68, -0.56, clampf(part, 0, 1))

## How much health is left when a crack breaks open.
static func breaks_at(i: int) -> float:
	return 1 - (i + 0.35) / CRACKS

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = GLASS
	paint.set_shader_parameter("room", ROOM)
	material = paint
	front = Control.new()
	front.mouse_filter = MOUSE_FILTER_IGNORE
	front.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	front.draw.connect(_draw_front)
	add_child(front)
	rng.seed = 5
	for i in CRACKS:
		# Just under the water that is left by then, so that it has something to let out.
		var y := minf(level(breaks_at(i)) + 0.16, 0.74)
		var side := -1.0 if i % 2 else 1.0
		var wide := sqrt(1 - y * y)
		var at := Vector2(side * wide * ([0.86, 0.80, 0.30][i % 3]), y)
		cracks.append({at = at, side = side, lines = _star(at), deep = y})

## Jagged lines that run away from a hole, and stay on the glass.
func _star(from: Vector2) -> Array[PackedVector2Array]:
	var lines: Array[PackedVector2Array] = []
	var start := rng.randf() * TAU
	for i in 5:
		var way := Vector2.from_angle(start + i * TAU / 5 + rng.randf_range(-0.35, 0.35))
		var path := PackedVector2Array([from])
		var at := from
		for step in rng.randi_range(2, 4):
			at += way.rotated(rng.randf_range(-0.7, 0.7)) * rng.randf_range(0.09, 0.17)
			if at.length() > 0.95 or at.y < -0.62 or at.y > 0.88:
				break
			path.append(at)
		if path.size() > 1:
			lines.append(path)
	return lines

## How many cracks there are with so much health left.
static func cracks_at(part: float) -> int:
	var many := 0
	while many < CRACKS and part < breaks_at(many):
		many += 1
	return many

## The cracks that let water out right now: open, and with water over them.
func leaks() -> Array:
	return cracks.slice(0, open).filter(func(one): return one.deep > level(shown) + 0.03)

## part is how much health is left, turned how fast you look around.
func live(delta: float, part: float, turned := 0.0) -> void:
	clock += delta
	part = clampf(part, 0, 1)
	if part < part_left - 0.004:
		var hit := clampf((part_left - part) * 6, 0.25, 1)
		flash = 1
		spray = maxf(spray, hit)
		wild = maxf(wild, hit)
		lean_speed += hit * 5 * (1 if rng.randf() < 0.5 else -1)
	part_left = part
	var before := open
	open = cracks_at(part)
	for i in range(before, open):
		Sfx.play("bowl_crack")
		_splinter(cracks[i])
	# The water needs a moment to run out, and to come back.
	shown = move_toward(shown, part, delta * (0.12 + 1.6 * absf(shown - part)))
	flash = maxf(0, flash - delta * 6)
	spray = maxf(0, spray - delta * 0.7)
	wild = maxf(0.0, wild - delta * 0.8)
	# It swings to the other side when you look around, and calms down again.
	lean_speed += (-lean * 60 - lean_speed * 3.2 - clampf(turned, -6, 6) * 0.9) * minf(delta, 0.05)
	lean = clampf(lean + lean_speed * minf(delta, 0.05), -0.35, 0.35)
	_swim(delta)
	_spill(delta)
	owing += delta
	if owing > 1 / 40.0:
		owing = 0
		material.set_shader_parameter("dots", _dots())
		material.set_shader_parameter("level", level(shown))
		material.set_shader_parameter("lean", lean)
		material.set_shader_parameter("wild", wild)
		material.set_shader_parameter("clock", fmod(clock, 628.0))
		material.set_shader_parameter("flash", flash)
		material.set_shader_parameter("low", danger())
		front.queue_redraw()

## The water turns red when there is not much of it left, and beats like a heart.
func danger() -> float:
	return clampf((0.36 - shown) / 0.12, 0, 1) * (0.72 + 0.28 * sin(clock * 6))

func _splinter(crack: Dictionary) -> void:
	for i in 9:
		drops.append({at = crack.at, way = Vector2(crack.side * rng.randf_range(0.4, 2.2), rng.randf_range(-1.8, 0.4)), left = rng.randf_range(0.5, 0.9), glass = true})

func _swim(delta: float) -> void:
	var top := level(shown) + 0.24
	var lowest := 0.60
	var want := clampf(0.12 + 0.28 * sin(clock * 0.7), minf(top, lowest), lowest)
	fish.y = lerpf(fish.y, want, minf(1, 3 * delta))
	var pace := 0.32 + 0.9 * wild + 0.5 * danger()
	fish.x += fish_way * pace * delta
	var wall := sqrt(maxf(0.05, 1 - fish.y * fish.y)) - 0.36
	if absf(fish.x) > wall:
		fish.x = clampf(fish.x, -wall, wall)
		fish_way = -signf(fish.x) if fish.x else 1.0

func _spill(delta: float) -> void:
	for crack in leaks():
		var push := _push(crack)
		if drops.size() < 90 and rng.randf() < delta * (14 + 60 * spray):
			drops.append({at = crack.at, way = Vector2(crack.side * push, -0.25) + Vector2(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.3, 0.2)), left = rng.randf_range(0.7, 1.1), glass = false})
	for drop in drops:
		drop.way.y += 4.6 * delta
		drop.at += drop.way * delta
		drop.left -= delta
	drops = drops.filter(func(one): return one.left > 0 and one.at.y < ROOM)

## How hard the water comes out: the more of it stands over the hole, and right after a hit.
func _push(crack: Dictionary) -> float:
	return 0.55 + 0.8 * sqrt(clampf(crack.deep - level(shown), 0, 1)) + 1.1 * spray

func _dots() -> float:
	return roundf(size.y / _dot())

## How large one point of the drawing is on the screen.
func _dot() -> float:
	return maxf(1, roundf((maxf(2, roundf(get_viewport_rect().size.y / 480.0)) if is_inside_tree() else 2.0) * zoom))

func _at(spot: Vector2) -> Vector2:
	var dot := _dot()
	return ((spot / ROOM + Vector2.ONE) / 2 * size / dot).round() * dot

func _draw_front() -> void:
	var dot := _dot()
	# Who lives here.
	if level(shown) < 0.62 or part_left > 0:
		var shape: Array = FISH[int(clock * (4 + 8 * wild)) % 2]
		var from := _at(fish) - Vector2(4, 2.5) * dot
		for y in shape.size():
			for x in shape[y].length():
				if shape[y][x] == "#" or x == 2 and y == 2:
					var there: int = x if fish_way < 0 else 7 - x
					var ink := Color(0.05, 0.03, 0.08) if x == 2 and y == 2 else (Color(1, 0.85, 0.35) if x > 5 else Color(1, 0.55, 0.12))
					front.draw_rect(Rect2(from + Vector2(there, y) * dot, Vector2(dot, dot)), ink)
	for i in 3:
		# Bubbles, only where there is water.
		var risen := fmod(clock * (0.35 + 0.1 * i) + i * 0.37, 1.0)
		var at := Vector2(-0.35 + 0.3 * i + 0.04 * sin(clock * 4 + i), lerpf(0.62, level(shown) + 0.12, risen))
		if level(shown) < 0.45:
			front.draw_rect(Rect2(_at(at), Vector2(dot, dot)), Color(0.8, 1, 1, 0.8))
	for i in open:
		for line in cracks[i].lines:
			var path := PackedVector2Array()
			for point in line:
				path.append(_at(point))
			front.draw_polyline(path, Color(0.02, 0.04, 0.12, 0.8), dot * 2)
			front.draw_polyline(path, Color(0.93, 1, 1), dot)
		front.draw_rect(Rect2(_at(cracks[i].at) - Vector2(dot, dot), Vector2(dot, dot) * 2), Color(0.02, 0.04, 0.12))
	var wet := Color(0.45, 0.9, 1).lerp(Color(1, 0.5, 0.65), danger())
	for crack in leaks():
		# A jet that bends down, and gets thinner on its way.
		var way := Vector2(crack.side * _push(crack), -0.2)
		var last := _at(crack.at)
		for step in range(1, 9):
			var t := step * 0.075
			var next := _at(crack.at + way * t + Vector2(0.015 * sin(clock * 21 + step), 2.3 * t * t))
			if crack.at.y + way.y * t + 2.3 * t * t > ROOM - 0.1:
				break
			front.draw_line(last, next, Color(wet, 1.0 - step * 0.07), dot * (3 if step < 3 or spray > 0.3 else 2))
			last = next
	for drop in drops:
		var seen := clampf(drop.left * 3, 0, 1)
		front.draw_rect(Rect2(_at(drop.at), Vector2(dot, dot) * (1 if drop.glass else 2)), Color(0.95, 1, 1, seen) if drop.glass else Color(wet, 0.9 * seen))
