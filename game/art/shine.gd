class_name Shine
extends Node3D
## The golden light around a closed chest: a glow with slow rays, a pool of light on the floor and glitter that rises.
## All chests share the same few meshes and materials, so they cost next to nothing.

const GOLD := Color(1, 0.72, 0.16)
const GLITTER := 16
## How far away you still see the glitter, and the light on the walls.
const NEAR := 26.0

const GLOW := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 gold : source_color;
instance uniform float power = 1.0;
varying float beat;
varying float close;
void vertex() {
	// Turned to you, and a step closer to you, so that the wall behind the chest does not cut it.
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 to_eye = CAMERA_POSITION_WORLD - at;
	float far = length(to_eye);
	at += to_eye / max(far, 0.01) * min(0.75, far * 0.4);
	vec4 seen = VIEW_MATRIX * vec4(at, 1.0);
	seen.xy += VERTEX.xy * (1.0 - min(0.75, far * 0.4) / max(far, 0.01));
	MODELVIEW_MATRIX = mat4(vec4(1.0, 0.0, 0.0, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(seen.xyz, 1.0));
	VERTEX = vec3(0.0);
	// Up close it would only stand in your way.
	close = mix(0.3, 1.0, smoothstep(1.2, 3.2, far));
	beat = TIME + at.x * 1.7 + at.z * 2.3;
}
void fragment() {
	vec2 at = (floor(UV * 72.0) + 0.5) / 36.0 - 1.0;
	float far = length(at * vec2(1.0, 1.12));
	float turn = atan(at.y, at.x);
	float soft = pow(max(1.0 - far, 0.0), 2.2);
	float rays = max(sin(turn * 7.0 + beat * 0.5), 0.0) * 0.6 + max(sin(turn * 11.0 - beat * 0.33 + 1.0), 0.0) * 0.5;
	rays *= smoothstep(0.12, 0.42, far) * pow(max(1.0 - far, 0.0), 1.3);
	float breath = 0.86 + 0.14 * sin(beat * 2.4);
	ALBEDO = gold.rgb;
	ALPHA = clamp((soft * 0.62 + rays * 0.42) * breath * close * power, 0.0, 1.0);
}
"

const POOL := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 gold : source_color;
instance uniform float power = 1.0;
void fragment() {
	vec2 at = (floor(UV * 40.0) + 0.5) / 20.0 - 1.0;
	ALBEDO = gold.rgb;
	ALPHA = pow(max(1.0 - length(at), 0.0), 1.5) * 0.65 * (0.88 + 0.12 * sin(TIME * 2.4)) * power;
}
"

## One mesh with all the glitter. Each square keeps where it starts in its colour.
const SPARKS := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 gold : source_color;
instance uniform float power = 1.0;
varying float see;
void vertex() {
	float age = fract(TIME * (0.22 + 0.2 * COLOR.g) + COLOR.r * 7.0);
	float turn = COLOR.b * 6.283 + TIME * 0.5 * (COLOR.g - 0.5);
	vec3 at = vec3(cos(turn) * (0.45 + 0.4 * COLOR.r), 0.1 + age * 1.45, sin(turn) * (0.3 + 0.35 * COLOR.g));
	see = smoothstep(0.0, 0.15, age) * (1.0 - smoothstep(0.55, 1.0, age)) * (0.55 + 0.45 * sin(TIME * 9.0 + COLOR.b * 40.0));
	VERTEX = (MODELVIEW_MATRIX * vec4(at, 1.0)).xyz + vec3((UV - 0.5) * (0.025 + 0.03 * COLOR.g), 0.0);
	MODELVIEW_MATRIX = mat4(1.0);
}
void fragment() {
	ALBEDO = gold.rgb * 1.6;
	ALPHA = see * power;
}
"

static var kept := {}

var lamp: OmniLight3D
var sheets: Array[MeshInstance3D] = []

func _init() -> void:
	name = "shine"
	_sheet(_quad(3.0), GLOW, Vector3(0, 0.5, 0), 70)
	_sheet(_floor(), POOL, Vector3(0, 0.025, 0.12), 45)
	_sheet(_sparks(), SPARKS, Vector3.ZERO, NEAR)
	lamp = OmniLight3D.new()
	lamp.light_color = GOLD
	lamp.omni_range = 3.4
	lamp.light_energy = 1.7
	# Without this a wet floor shows it as a bright ball.
	lamp.light_specular = 0.0
	# In front of the chest, so that its own metal shines too.
	lamp.position = Vector3(0, 1.05, 0.75)
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = NEAR * 0.6
	lamp.distance_fade_length = NEAR * 0.4
	add_child(lamp)

func _sheet(mesh: Mesh, code: String, at: Vector3, sight: float) -> void:
	var sheet := MeshInstance3D.new()
	sheet.mesh = mesh
	sheet.position = at
	sheet.material_override = _paint(code)
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.visibility_range_end = sight
	# The shaders move the corners, so the engine has to be told how much room they need.
	sheet.custom_aabb = AABB(Vector3(-1.6, -1.6, -1.6), Vector3(3.2, 3.6, 3.2))
	add_child(sheet)
	sheets.append(sheet)

static func _paint(code: String) -> ShaderMaterial:
	if not kept.has(code):
		var paint := ShaderMaterial.new()
		paint.shader = Shader.new()
		paint.shader.code = code
		paint.set_shader_parameter("gold", GOLD)
		kept[code] = paint
	return kept[code]

static func _quad(wide: float) -> Mesh:
	if not kept.has("quad"):
		kept.quad = QuadMesh.new()
		kept.quad.size = Vector2(wide, wide)
	return kept.quad

static func _floor() -> Mesh:
	if not kept.has("floor"):
		kept.floor = PlaneMesh.new()
		kept.floor.size = Vector2(3.0, 2.6)
	return kept.floor

static func _sparks() -> Mesh:
	if not kept.has("sparks"):
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var made := SurfaceTool.new()
		made.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in GLITTER:
			made.set_color(Color(rng.randf(), rng.randf(), rng.randf()))
			for corner in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				made.set_uv(corner)
				made.add_vertex(Vector3.ZERO)
		kept.sparks = made.commit()
	return kept.sparks

## From 0, dark, to 1, as it is while the chest is closed.
func shine(power: float) -> void:
	for sheet in sheets:
		sheet.set_instance_shader_parameter("power", power)
	lamp.light_energy = 1.7 * power

## The chest is open: one last flash, and then it is gone.
func end() -> void:
	var play := create_tween()
	play.tween_method(shine, 1.0, 1.9, 0.12)
	play.tween_method(shine, 1.9, 0.0, 0.9)
	play.tween_callback(queue_free)
