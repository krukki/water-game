class_name Ride
extends Node3D
## On the way to a Breach: close beside your submarine, in water so thick that you see little else.
## It passes the camera from its lamps to its screw, and is lost in the dark.

const LONG := 6.4
const SPEED := 8.0
const START := Vector3(0, 0, 14)
## Where the camera is and what it looks at, measured from the submarine. The time between two of them is the same.
const SHOTS := [
	[Vector3(2.6, -0.3, -5.9), Vector3(0.1, -0.2, -2.5)],
	[Vector3(3.5, 0.1, -4.0), Vector3(0.2, 0.0, -1.7)],
	[Vector3(3.9, 0.5, -0.6), Vector3(0.3, 0.2, 0.0)],
	[Vector3(3.7, 0.9, 4.0), Vector3(0.2, 0.2, 2.0)],
	[Vector3(2.4, 1.1, 8.8), Vector3(0.0, 0.0, 2.0)],
]
## The same water as behind the windows at home and in the market, right in front of the eye.
const WATER := "
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never, depth_test_disabled, cull_disabled;
" + Sea.MURK + "
void fragment() {
	ALBEDO = murk_colour(VERTEX, INV_VIEW_MATRIX);
	ALPHA = murk_to(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX);
}"
## Light that hangs in the water before the lamps. It is lost in the water as well.
const BEAM := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float reach = 5.5;
void fragment() {
	float soft = pow(max(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0), 1.6);
	float dust = 0.8 + 0.2 * sin(UV.x * 40.0 + TIME) * sin(UV.y * 23.0 - TIME * 3.0);
	ALBEDO = vec3(1.0, 0.92, 0.68) * soft * dust * pow(max(1.0 - UV.y, 0.0), 2.0) * exp(-length(VERTEX) / reach) * 0.55;
	ALPHA = 1.0;
}"

var sea: Sea
var sub: Node3D
var eye: Camera3D
var pane: ShaderMaterial
var beam: ShaderMaterial
var snow: GPUParticles3D
var time := 0.0
var dives := false
## The water that you leave and the water that you go to: {colour, reach}.
var from := {}
var to := {}

## What the water is like behind the windows there. Depth 0 is home.
static func water(district: String, depth: int) -> Dictionary:
	if depth < 1:
		return {colour = HomeView.WATER, reach = Sea.THIN}
	return {colour = CityView.colours(district, depth).water * 1.15, reach = Sea.THICK}

func start(offer: Dictionary, skin: Dictionary) -> void:
	var depth: int = offer.get("depth", 1)
	dives = depth > 1
	from = water("market", depth - 1)
	to = water(offer.get("district", ""), depth)
	_add_sea(depth)
	_add_submarine(skin)
	eye = Camera3D.new()
	eye.name = "eye"
	eye.fov = 52
	add_child(eye)
	_add_water()
	_add_snow()
	tick(0)

func _add_sea(depth: int) -> void:
	sea = Sea.new()
	# Free water on the side of the camera. On the other one things come out of the dark and go again.
	sea.start({seed = 21, floor = -4.4, middle = Vector3(0, 0, -14), keep_out = Rect2(-4.6, -70, 14, 100), reach = 48.0, plants = 260, bubbles = 5, fish = 0,
		near_fish = [[Vector3(-4.5, 0.6, -6), 2.6], [Vector3(-5, -0.4, -26), 3.0]]})
	# Nobody else is out here.
	sea.wait = 99
	sea.down = clampf(0.45 * (depth - 1), 0, 1)
	for i in 4:
		var lamp := Models.make("sea_lamp")
		lamp.position = Vector3(-5.6, sea.height_at(-5.6, 5.0 - i * 13), 5.0 - i * 13)
		lamp.scale = Vector3.ONE * 1.3
		sea.add_child(lamp)
	add_child(sea)

func _add_submarine(skin: Dictionary) -> void:
	sub = CityView.submarine(skin)
	add_child(sub)
	beam = ShaderMaterial.new()
	beam.shader = Shader.new()
	beam.shader.code = BEAM
	beam.render_priority = 1
	for side in [-0.55, 0.55]:
		var lamp := SpotLight3D.new()
		lamp.position = Vector3(side, -0.95, -2.7)
		lamp.rotation_degrees.x = -7
		lamp.spot_range = 24
		lamp.spot_angle = 24
		lamp.light_energy = 8
		lamp.light_color = Color(1, 0.95, 0.75)
		sub.add_child(lamp)
		var cone := MeshInstance3D.new()
		var shape := CylinderMesh.new()
		shape.top_radius = 0.17
		shape.bottom_radius = 1.9
		shape.height = 7.5
		shape.radial_segments = 28
		shape.cap_top = false
		shape.cap_bottom = false
		cone.mesh = shape
		cone.material_override = beam
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Its narrow end lies on the lamp, and it opens towards the bow.
		var way := Basis.from_euler(Vector3(deg_to_rad(-7), 0, 0)) * Vector3.FORWARD
		cone.position = lamp.position + way * (0.12 + shape.height / 2)
		cone.rotation_degrees.x = 90 - 7
		sub.add_child(cone)
	# One light from the side of the camera, and a cold one from above and behind, so that its outline shows.
	for each in [[Vector3(4.6, 2.6, -1), Color(0.8, 1, 0.97), 3.2], [Vector3(-2.6, 4.4, 1.5), Color(0.25, 0.75, 1), 3.4]]:
		var lamp := OmniLight3D.new()
		lamp.position = each[0]
		lamp.light_color = each[1]
		lamp.light_energy = each[2]
		lamp.omni_range = 11
		lamp.light_specular = 0.4
		sub.add_child(lamp)
	var wash := GPUParticles3D.new()
	wash.amount = 90
	wash.lifetime = 1.5
	wash.preprocess = 1.5
	wash.local_coords = false
	wash.visibility_aabb = AABB(Vector3(-4, -4, -2), Vector3(8, 9, 18))
	var churn := ParticleProcessMaterial.new()
	churn.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	churn.emission_sphere_radius = 0.55
	churn.direction = Vector3(0, 0.25, 1)
	churn.spread = 16
	churn.initial_velocity_min = 0.5
	churn.initial_velocity_max = 2.4
	churn.gravity = Vector3(0, 0.9, 0)
	churn.scale_min = 0.3
	churn.scale_max = 1.1
	wash.process_material = churn
	wash.draw_pass_1 = Sea.bubble()
	wash.position = Vector3(0, 0, 3.8)
	sub.add_child(wash)

func _add_water() -> void:
	pane = Sea.pane(WATER, from.colour, from.reach)
	var sheet := MeshInstance3D.new()
	var shape := QuadMesh.new()
	# Wide enough for every screen.
	shape.size = Vector2(3, 1.5)
	sheet.mesh = shape
	sheet.material_override = pane
	sheet.position.z = -0.2
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eye.add_child(sheet)

## Dirt in the water. It stands still while you go by, and so you see how fast you are.
func _add_snow() -> void:
	snow = GPUParticles3D.new()
	snow.amount = 420
	snow.lifetime = 5
	snow.preprocess = 5
	snow.local_coords = false
	snow.visibility_aabb = AABB(Vector3(-14, -8, -14), Vector3(28, 16, 60))
	var drift := ParticleProcessMaterial.new()
	drift.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	drift.emission_box_extents = Vector3(6, 3.6, 12)
	drift.spread = 180
	drift.initial_velocity_min = 0.02
	drift.initial_velocity_max = 0.25
	drift.gravity = Vector3(0, -0.05, 0)
	drift.scale_min = 0.4
	drift.scale_max = 1.5
	snow.process_material = drift
	var speck := QuadMesh.new()
	speck.size = Vector2(0.035, 0.035)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.albedo_color = Color(0.6, 0.85, 0.85, 0.5)
	paint.disable_fog = true
	# The water hides the far ones.
	paint.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	paint.distance_fade_min_distance = 8
	paint.distance_fade_max_distance = 1.5
	speck.material = paint
	snow.draw_pass_1 = speck
	add_child(snow)

## Where the camera is and what it looks at after so many seconds, measured from the submarine.
static func shot(at: float) -> Array:
	var part := clampf(at / LONG, 0, 1) * (SHOTS.size() - 1)
	var i := mini(int(part), SHOTS.size() - 2)
	var found := []
	for k in 2:
		found.append(SHOTS[i][k].cubic_interpolate(SHOTS[i + 1][k], SHOTS[maxi(i - 1, 0)][k], SHOTS[mini(i + 2, SHOTS.size() - 1)][k], part - i))
	return found

## How much of the screen is only water, so that you glide in and out of it.
func veil() -> float:
	return maxf(1 - time / 0.7, smoothstep(LONG - 0.8, LONG, time))

func colour() -> Color:
	return from.colour.lerp(to.colour, _along())

## How far you are from the one water to the other.
func _along() -> float:
	return smoothstep(0.5, 3.6, time)

func tick(delta: float) -> void:
	time += delta
	var dip := smoothstep(1, LONG, time) if dives else 0.0
	sub.position = START + Vector3(0.05 * sin(time * 0.9), 0.10 * sin(time * 1.3) - 2.2 * dip, -SPEED * time)
	sub.rotation = Vector3(-0.13 * smoothstep(0, 2, time) if dives else 0.012 * sin(time * 1.1), 0, 0.03 * sin(time * 0.8))
	sub.find_child("screw", true, false).rotation.z += delta * 14
	var now := shot(time)
	# The camera swims as well.
	var sway := Vector3(sin(time * 1.7), sin(time * 2.3 + 1), 0) * 0.035
	eye.position = sub.position + now[0] + sway
	eye.basis = Basis.looking_at(sub.position + now[1] - eye.position)
	snow.position = eye.position + Vector3(-3, 0, -5)
	var water_now := colour()
	pane.set_shader_parameter("murk_low", water_now * 0.35)
	pane.set_shader_parameter("murk_high", water_now)
	var reach := lerpf(from.reach, to.reach, _along())
	pane.set_shader_parameter("reach", reach)
	beam.set_shader_parameter("reach", reach)
