class_name Visor
extends ColorRect
## The glass of your helmet. Hits crack it, and its light tells how you are doing.
## It closes by itself when the water comes over your eyes, and opens again in the air.

const CRACKS := 10
const GLASS := "
shader_type canvas_item;
uniform vec2 pixels = vec2(480.0, 270.0);
uniform vec4 mood : source_color = vec4(0.2, 0.95, 1.0, 1.0);
// How far the outer glass has come down, from 0 to 1.
uniform float shut = 0.0;
uniform float hurt = 0.0;
uniform float clock = 0.0;
float rim(vec2 at) {
	vec2 half_size = pixels * 0.5 - vec2(6.0);
	vec2 q = abs(at - pixels * 0.5) - half_size + vec2(58.0);
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - 58.0;
}
void fragment() {
	vec2 at = floor(UV * pixels) + 0.5;
	vec2 part = at / pixels;
	float edge = rim(at);
	vec4 paint = vec4(0.0);
	// The outer glass slides down from the brow, a little blue, with a bright lower edge.
	float brow = shut * 1.08 + 0.03 * (4.0 * (part.x - 0.5) * (part.x - 0.5) - 1.0) * step(0.001, shut);
	if (shut > 0.0 && part.y < brow) {
		paint = vec4(0.1, 0.8, 0.95, 0.05 + 0.10 * smoothstep(-70.0, -4.0, edge));
		if (part.y > brow - 0.012 && shut < 0.999) { paint = vec4(mix(mood.rgb, vec3(1.0), 0.4), 0.9); }
	}
	// Light that slides over the curved glass.
	float shine = step(abs(part.x * 1.6 + part.y - 0.42), 0.012) + step(abs(part.x * 1.6 + part.y - 0.47), 0.004);
	if (paint.a < 0.5) { paint = mix(paint, vec4(0.7, 0.9, 1.0, 0.12), shine * (0.3 + 0.7 * shut) * smoothstep(-90.0, -10.0, edge)); }
	float red = hurt * smoothstep(-70.0, 0.0, edge);
	red = floor(red * 6.0) / 6.0 * 0.6;
	// Where the glass is clear, its own colour must not turn the red grey.
	paint = red > paint.a ? vec4(1.0, 0.04, 0.2, red) : mix(paint, vec4(1.0, 0.04, 0.2, 1.0), red * 0.6);
	// Closed, a second line of light runs around inside the rim.
	if (shut > 0.95 && abs(edge + 5.0) < 0.8) { paint = vec4(0.4, 1.0, 0.9, 0.8); }
	if (edge > -1.0) { paint = vec4(mix(mood.rgb, vec3(1.0), 0.15), 1.0); }
	if (edge > 0.5) {
		float ring = step(4.0, edge) * 0.035;
		float bolt = step(length(mod(at, vec2(48.0, 45.0)) - vec2(24.0, 22.5)), 1.6) * step(5.0, edge);
		paint = vec4(vec3(0.028, 0.03, 0.06) + ring + bolt * 0.10 + mood.rgb * 0.10 * smoothstep(4.0, 0.5, edge), 1.0);
	}
	COLOR = paint;
}"

var shut := 0.0
var under := false
## Seconds that the last drops still run down the glass.
var drops := 0.0
var flinch := 0.0
var clock := 0.0
var part_left := 1.0
var last_hurt := 9.0
## Lines from the rim towards the middle, from 0 to 1 across the screen.
var cracks: Array[PackedVector2Array] = []
var bubbles: Array[Vector3] = []
var glass: Control
var rng := RandomNumberGenerator.new()
## The colour that goes with how you are doing.
var mood := Color(0.2, 0.95, 1)

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	# The code goes in first: a material that is given to a control while it is empty stays white.
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = GLASS
	material = paint
	glass = Control.new()
	glass.mouse_filter = MOUSE_FILTER_IGNORE
	glass.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	glass.draw.connect(_draw_glass)
	add_child(glass)
	rng.seed = 12
	for i in CRACKS:
		cracks.append(_crack(TAU * (i * 0.382 + 0.09)))
	for i in 16:
		bubbles.append(Vector3(rng.randf_range(0.06, 0.94), rng.randf(), rng.randf_range(0.5, 1.2)))

## One jagged line and its branches, joined into one path that goes back on itself.
func _crack(angle: float) -> PackedVector2Array:
	var out := Vector2(cos(angle), sin(angle))
	# From the rim inwards, and never as far as where you aim.
	var from := Vector2(0.5, 0.5) + Vector2(out.x * 0.60, out.y * 0.58).clamp(Vector2(-0.485, -0.475), Vector2(0.485, 0.475))
	var path := PackedVector2Array([from])
	var at := from
	var way := -out
	for step in 5:
		way = (-out).rotated(rng.randf_range(-0.8, 0.8))
		var next := _outside(at + way * Vector2(0.022, 0.036))
		var twig := _outside(next + way.rotated(rng.randf_range(0.7, 1.3) * (1 if rng.randf() < 0.5 else -1)) * Vector2(0.02, 0.034))
		path.append_array([next, twig, next])
		at = next
	return path

func _outside(at: Vector2) -> Vector2:
	var gap := (at - Vector2(0.5, 0.5)) * Vector2(1.6, 1)
	return Vector2(0.5, 0.5) + gap.normalized() * maxf(gap.length(), 0.32) / Vector2(1.6, 1)

func cracks_shown() -> int:
	return clampi(ceili((0.95 - part_left) / 0.95 * CRACKS), 0, CRACKS)

## part is how much health is left, from 0 to 1. since_hurt is in seconds. in_water: the water is over your eyes.
func live(delta: float, part: float, since_hurt: float, _turned := 0.0, in_water := false) -> void:
	clock += delta
	part_left = clampf(part, 0, 1)
	if since_hurt < last_hurt:
		flinch = 1
	last_hurt = since_hurt
	flinch = maxf(0, flinch - delta * 2.6)
	if in_water != under:
		under = in_water
		Sfx.play("helmet_shut" if under else "helmet_open")
		if not under:
			drops = 3.5
	shut = move_toward(shut, 1.0 if under else 0.0, delta * 3.2)
	drops = maxf(0, drops - delta)
	mood = Color(0.2, 0.95, 1).lerp(Color(1, 0.72, 0.2), clampf((1 - part_left) * 2 - 0.4, 0, 1)).lerp(Color(1, 0.12, 0.3), clampf((0.5 - part_left) * 3, 0, 1))
	var low := clampf(1 - part_left * 3, 0, 1) * (0.45 + 0.25 * sin(clock * 6)) if part_left < 0.33 else 0.0
	for pair in [["mood", mood], ["shut", shut], ["hurt", maxf(flinch * 0.9, low)], ["clock", clock]]:
		material.set_shader_parameter(pair[0], pair[1])
	glass.queue_redraw()

func _draw_glass() -> void:
	var dot := maxf(2, roundf(size.y / 270.0))
	for i in cracks_shown():
		var path := PackedVector2Array()
		for point in cracks[i]:
			path.append((point * size / dot).round() * dot)
		glass.draw_polyline(path, Color(0.03, 0.05, 0.12, 0.6), dot * 2)
		glass.draw_polyline(path, Color(0.8, 0.97, 1, 0.9), dot)
	if under:
		# Your own breath, rising past both sides of the glass in bursts.
		for each in bubbles:
			var risen := fmod(each.y + clock * 0.3 * each.z, 1.0)
			var side := 0.05 + 0.10 * absf(sin(each.x * 40))
			var at := Vector2((side if each.x < 0.5 else 1 - side) + sin(clock * 3 + each.y * 20) * 0.005, 0.95 - risen * 0.85)
			var wide := roundf(each.z * 3) * dot
			glass.draw_rect(Rect2((at * size / dot).round() * dot, Vector2(wide, wide)), Color(0.8, 1, 1, 0.6 * (1 - risen)), false, dot)
	elif drops > 0:
		for each in bubbles:
			var gone := (3.5 - drops) * (0.10 + 0.13 * each.z)
			var at := Vector2(each.x, each.y * 0.7 + gone * (0.6 + 0.4 * absf(sin(clock * 2 + each.x * 30))))
			var see := 0.4 * minf(1, drops / 1.5)
			glass.draw_rect(Rect2((at * size / dot).round() * dot, Vector2(dot * 2, dot * 3)), Color(0.75, 0.95, 1, see))
			glass.draw_rect(Rect2((at * size / dot).round() * dot + Vector2(dot * 0.5, -dot * 9), Vector2(dot, dot * 9)), Color(0.75, 0.95, 1, see * 0.35))
