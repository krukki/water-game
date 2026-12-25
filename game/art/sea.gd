class_name Sea
extends Node3D
## The open sea at night: floor, plants, fish, bubbles, passing submarines, and the glow of the city.
## The house, the ride and the market all look out at it.

## Seconds in a day on the clock.
const DAY := 480.0
## The same time everywhere, so that a day goes on while you are out.
static var time := DAY * 0.22

const SKY_SHADER := "
shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled;
uniform vec4 deep : source_color;
uniform vec4 high : source_color;
uniform float sun = 1.0;
varying vec3 way;
void vertex() { way = VERTEX; }
void fragment() {
	vec3 to = normalize(way);
	float turn = floor(atan(to.z, to.x) * 90.0) / 90.0;
	float up = floor(to.y * 70.0) / 70.0;
	vec3 colour = mix(deep.rgb, high.rgb, smoothstep(-0.15, 0.95, up));
	float rays = sin(turn * 13.0 + TIME * 0.11) * sin(turn * 7.0 - TIME * 0.07) * sin(turn * 29.0 + TIME * 0.05);
	colour += high.rgb * max(rays, 0.0) * smoothstep(0.05, 0.8, up) * 0.9 * sun;
	float top = smoothstep(0.72, 1.0, up);
	float ripple = sin(to.x * 34.0 + TIME * 0.8) * sin(to.z * 29.0 - TIME * 0.6) + sin((to.x + to.z) * 47.0 + TIME);
	colour += vec3(0.8, 1.0, 0.9) * smoothstep(0.7, 1.9, ripple) * top * 0.3 * sun;
	ALBEDO = colour;
}"
const FISH_SHADER := "
shader_type spatial;
render_mode diffuse_lambert, skip_vertex_transform;
uniform sampler2D skin : source_color, filter_nearest_mipmap;
uniform vec3 centre;
uniform vec2 spread = vec2(1.0);
uniform float wide = 1.0;
// Which way they swim around, 1 or -1, and how far they climb on the way.
uniform float way = 1.0;
uniform float climb = 0.0;
uniform float size = 1.0;
uniform float turn = 0.0;
uniform float wave = 0.0;
// The same sums as fish_at. An instance holds only its place in the school.
void vertex() {
	float beat = TIME * (7.0 + INSTANCE_CUSTOM.y * 5.0) + INSTANCE_CUSTOM.x * 40.0;
	VERTEX.x += sin(beat + VERTEX.z * 7.0) * 0.07 * (VERTEX.z + 0.3);
	vec3 off = MODEL_MATRIX[3].xyz;
	float angle = turn + off.z / wide * way;
	vec2 far = spread + off.x + sin(wave + INSTANCE_CUSTOM.z) * 0.4;
	vec3 at = centre + vec3(cos(angle) * far.x, off.y + sin(angle * 3.0) * climb, sin(angle) * far.y);
	vec3 back = -normalize(vec3(-sin(angle) * spread.x, cos(angle * 3.0) * 1.2 * climb, cos(angle) * spread.y) * way);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), back));
	mat3 turned = mat3(side, cross(back, side), back);
	VERTEX = (VIEW_MATRIX * vec4(at + turned * VERTEX * size, 1.0)).xyz;
	NORMAL = normalize(mat3(VIEW_MATRIX) * (turned * NORMAL));
}
void fragment() {
	ALBEDO = COLOR.rgb * (0.7 + 0.5 * texture(skin, UV * 2.0).r);
	ROUGHNESS = 0.4;
}"
const PLANT_SHADER := "
shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
uniform sampler2D skin : source_color, filter_nearest_mipmap;
void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float bend = VERTEX.y * VERTEX.y * 0.012;
	VERTEX.x += sin(TIME * 0.9 + at.x * 0.4 + VERTEX.y * 0.5) * bend;
	VERTEX.z += cos(TIME * 0.7 + at.z * 0.4 + VERTEX.y * 0.4) * bend;
}
void fragment() {
	ALBEDO = COLOR.rgb * (0.65 + 0.5 * texture(skin, UV * 1.5).r);
	ROUGHNESS = 0.8;
}"
const SHAFT_SHADER := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 colour : source_color;
uniform float power = 1.0;
varying float seed;
void vertex() { seed = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).x; }
void fragment() {
	float side = 1.0 - abs(UV.x * 2.0 - 1.0);
	float bands = 0.6 + 0.4 * sin(UV.x * 23.0 + seed + TIME * 0.3);
	ALBEDO = colour.rgb * side * bands * (1.0 - UV.y) * power * (0.75 + 0.25 * sin(TIME * 0.5 + seed));
	ALPHA = 1.0;
}"

## How many metres of water hide two thirds of what is behind them: around the market, and around the house.
const THICK := 5.5
const THIN := 9.0
## For the panes. The rooms stay clear: a pane measures the water between itself and what is behind it.
const MURK := "
uniform sampler2D behind : hint_depth_texture, repeat_disable, filter_nearest;
uniform float reach = 5.5;
uniform vec3 murk_low : source_color;
uniform vec3 murk_high : source_color;
float murk_to(vec2 screen, vec3 pane, mat4 from_screen) {
	vec4 there = from_screen * vec4(screen * 2.0 - 1.0, texture(behind, screen).r, 1.0);
	return 1.0 - exp(-max(distance(there.xyz / there.w, pane), 0.0) / reach);
}
vec3 murk_colour(vec3 pane, mat4 to_world) {
	float up = normalize(mat3(to_world) * pane).y;
	return mix(murk_low, murk_high, smoothstep(-0.35, 0.9, floor(up * 40.0) / 40.0));
}
"

var environment: Environment
var sun: DirectionalLight3D
var sky: ShaderMaterial
var shafts: ShaderMaterial
var schools: Array[Dictionary] = []
var drifters: Array[Dictionary] = []
var passing: Array[Dictionary] = []
var wait := 4.0
var rng := RandomNumberGenerator.new()
var floor_at := -6.0
var middle := Vector3.ZERO
var keep_out := Rect2()
var ground: FastNoiseLite
## How bright it gets, for places with their own lamps.
var brightness := 1.0
## How far a spot on the floor is from the nearest wall, for buildings that are not a box.
var nearest := Callable()
## The side that has the windows. Everyone who passes, passes there. Nowhere means all around.
var front := Vector3.ZERO
## How far above the floor they go by.
var pass_high := 9.0
## Behind panes with thick water you see nothing that is further out than this. It is not made at all.
var sight := INF

## How much of what lies this far behind a pane is lost in the water, from 0 to 1.
static func murk(far: float, reach: float) -> float:
	return 1 - exp(-far / reach)

## A material for a pane, from a shader that has MURK in it.
static func pane(code: String, water: Color, reach: float) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = code
	paint.set_shader_parameter("reach", reach)
	paint.set_shader_parameter("murk_low", water * 0.35)
	paint.set_shader_parameter("murk_high", water)
	# Behind everything see-through indoors, and in front of the light in the water.
	paint.render_priority = -1
	return paint

static func hour() -> float:
	return fposmod(time / DAY, 1.0)

## The clock on the wall.
static func clock_text() -> String:
	var minutes := int(fposmod(hour() * 24 + 6, 24) * 60)
	return "%02d:%02d" % [minutes / 60, minutes % 60]

func start(options := {}) -> void:
	rng.seed = options.get("seed", 9)
	floor_at = options.get("floor", floor_at)
	middle = options.get("middle", middle)
	keep_out = options.get("keep_out", keep_out)
	nearest = options.get("nearest", nearest)
	front = options.get("front", front)
	pass_high = options.get("pass_high", pass_high)
	sight = options.get("sight", sight)
	ground = FastNoiseLite.new()
	ground.seed = rng.seed
	ground.frequency = 0.028
	if options.get("air", true):
		_add_air()
	_add_sky()
	_add_floor(options.get("reach", 110.0))
	_add_plants(options.get("reach", 110.0), options.get("plants", 130))
	_add_fish(options.get("fish", 1.0))
	# Theirs is a path that the market has checked.
	for each in options.get("near_fish", []):
		_add_near_fish(each[0], each[1])
	_add_bubbles(options.get("bubbles", 7))
	_add_shafts()
	light()

func height_at(x: float, z: float) -> float:
	var rough := ground.get_noise_2d(x, z) * 4.5 + ground.get_noise_2d(x * 4, z * 4) * 0.8
	var out := Vector2(x - middle.x, z - middle.z).length()
	return floor_at + rough * clampf((_outside(x, z) - 1) / 14, 0.05, 1) + maxf(0, out - 60) * 0.16

func _outside(x: float, z: float) -> float:
	if nearest.is_valid():
		return nearest.call(x, z)
	if keep_out.size == Vector2.ZERO:
		return 99
	var gap := Vector2(maxf(keep_out.position.x - x, x - keep_out.end.x), maxf(keep_out.position.y - z, z - keep_out.end.y))
	return maxf(gap.x, gap.y)

func _add_air() -> void:
	environment = Night.air(Color(0.09, 0.05, 0.26), Color(0.4, 0.42, 0.95))
	environment.fog_depth_begin = 14
	environment.fog_depth_end = 125
	environment.fog_density = 0.94
	var holder := WorldEnvironment.new()
	holder.environment = environment
	add_child(holder)
	sun = DirectionalLight3D.new()
	sun.directional_shadow_max_distance = 60
	add_child(sun)
	add_to_group("video")
	on_video()

## The video settings have changed.
func on_video() -> void:
	if sun:
		sun.shadow_enabled = Video.now.shadows

func _shader(code: String) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = code
	return paint

func _add_sky() -> void:
	var dome := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 190
	ball.height = 380
	dome.mesh = ball
	dome.position = middle
	sky = _shader(SKY_SHADER)
	dome.material_override = sky
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dome)

static func painted(texture: String, tint := Color.WHITE) -> StandardMaterial3D:
	var key := "painted_%s_%s" % [texture, tint.to_html()]
	if not Paint.kept.has(key):
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = Paint.picture(texture)
		paint.albedo_color = tint
		paint.vertex_color_use_as_albedo = true
		paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		# Floors are wet, and show the neon again.
		var wet := texture.begins_with("floor_") and texture not in ["floor_carpet", "floor_grate"]
		paint.roughness = 0.14 if wet else 0.8
		paint.metallic_specular = 0.8 if wet else 0.25
		paint.metallic = 0.2 if wet else 0.0
		Paint.kept[key] = paint
	return Paint.kept[key]

func _add_floor(reach: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var each := 3.0
	var count := int(reach * 2 / each)
	# Four squares share a corner, and finding its height is slow.
	var known := {}
	for z in count:
		for x in count:
			var px: float = middle.x - reach + x * each
			var pz: float = middle.z - reach + z * each
			var out := _outside(px + 1.5, pz + 1.5)
			if out < -4 or out > sight + 6:
				continue
			for i: int in [0, 1, 2, 0, 2, 3]:
				var step := Vector2i(x + int(i in [1, 2]), z + int(i > 1))
				if not known.has(step):
					var at := Vector3(middle.x - reach + step.x * each, 0, middle.z - reach + step.y * each)
					at.y = height_at(at.x, at.z)
					known[step] = [at, Color.WHITE * (0.78 + 0.35 * ground.get_noise_2d(at.x * 3, at.z * 3 + 500))]
				var p: Vector3 = known[step][0]
				tool.set_color(known[step][1])
				tool.set_uv(Vector2(p.x, p.z) / 4)
				tool.add_vertex(p)
	tool.generate_normals()
	var shown := MeshInstance3D.new()
	shown.mesh = tool.commit()
	shown.material_override = painted("sand", Color(0.9, 0.84, 0.74))
	add_child(shown)
	# Boulders, some of them mossy.
	for kind in ["rock", "moss"]:
		var stone := SphereMesh.new()
		stone.radial_segments = 7
		stone.rings = 4
		var spots := []
		for i in 46:
			var at := _spot(reach * 0.8, 4)
			var size := rng.randf_range(0.8, 3.6)
			spots.append(Transform3D(Basis.from_euler(Vector3(rng.randf() * 3, rng.randf() * 6, 0)) * Basis.from_scale(Vector3(size, size * rng.randf_range(0.6, 1.5), size)), at))
		_grow(stone, spots, painted(kind, Color(1.2, 1.2, 1.3)))

func _spot(reach: float, clear: float) -> Vector3:
	for i in 40:
		var angle := rng.randf() * TAU
		var far := reach * sqrt(rng.randf_range(0.02, 1))
		var x := middle.x + cos(angle) * far
		var z := middle.z + sin(angle) * far
		var out := _outside(x, z)
		if out > clear and out < maxf(sight, clear + 6):
			return Vector3(x, height_at(x, z), z)
	return Vector3(middle.x + reach, floor_at, middle.z)

## In groups, so that what is behind you or far away costs little.
func _grow(mesh: Mesh, spots: Array, paint: Material) -> void:
	for group in Thin.groups(spots, 36):
		var shown := Thin.many(mesh, group, paint)
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# They bend a little further than they reach.
		shown.extra_cull_margin = 1
		if sight < INF:
			# As far as a hall is long, and then the water.
			shown.visibility_range_end = 45 + sight
		add_child(shown)

func _many(mesh: Mesh, paint: Material, count: int) -> MultiMeshInstance3D:
	var many := MultiMeshInstance3D.new()
	many.multimesh = MultiMesh.new()
	many.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	many.multimesh.use_custom_data = true
	many.multimesh.mesh = mesh
	many.multimesh.instance_count = count
	many.material_override = paint
	many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(many)
	return many

## The first mesh inside one of the Blender models.
static func mesh_of(name: String) -> Mesh:
	var made := Models.make(name)
	var found: Mesh = made.find_children("*", "MeshInstance3D", true, false)[0].mesh
	made.free()
	return found

func _add_plants(reach: float, count: int) -> void:
	for each in [["kelp", count, 0.7, 2.6], ["coral", count / 2, 0.8, 2.0]]:
		var paint := _shader(PLANT_SHADER)
		paint.set_shader_parameter("skin", Paint.picture("plain"))
		var spots := []
		var clump := Vector3.ZERO
		for i in int(each[1]):
			if i % 6 == 0:
				clump = _spot(reach * 0.62, 5)
			var at := clump + Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4))
			if _outside(at.x, at.z) < 2.5:
				at = clump
			at.y = height_at(at.x, at.z) - 0.1
			var size := rng.randf_range(each[2], each[3])
			spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * size), at))
		_grow(mesh_of(each[0]), spots, paint)

## Drowned towers with their lights still on, somewhere inside this part of the floor.
func add_city(part: Rect2, count: int) -> void:
	var dark := Sheet.new()
	var lit := [Sheet.new(), Sheet.new(), Sheet.new()]
	for i in count:
		var size := Vector3(rng.randf_range(4, 10), rng.randf_range(12, 42), rng.randf_range(4, 8))
		var at := Vector3(rng.randf_range(part.position.x, part.end.x), floor_at - 5 + size.y / 2, rng.randf_range(part.position.y, part.end.y))
		dark.box(at, size, Color(0.5, 0.55, 0.75))
		for k in int(size.y * 0.8):
			# Only the sides that somebody can see have windows.
			var up := rng.randf_range(-0.3, 0.48) * size.y
			var long := rng.randf_range(0.4, 1.5)
			var tall := rng.randf_range(0.35, 0.8)
			if absf(at.x - middle.x) > absf(at.z - middle.z):
				lit[(i + k % 2) % 3].box(at + Vector3(signf(middle.x - at.x) * (size.x / 2 + 0.05), up, rng.randf_range(-0.42, 0.42) * size.z), Vector3(0.1, tall, long), Color.WHITE)
			else:
				lit[(i + k % 2) % 3].box(at + Vector3(rng.randf_range(-0.42, 0.42) * size.x, up, signf(middle.z - at.z) * (size.z / 2 + 0.05)), Vector3(long, tall, 0.1), Color.WHITE)
	dark.show(self, painted("wall_concrete"), false)
	for i in 3:
		lit[i].show(self, Paint.glow(Night.NEON[i], 5.0), false)

func _add_fish(share: float) -> void:
	for kind in ["fish_orange", "fish_blue", "fish_silver", "fish_pink"]:
		for i in 2:
			var paint := _shader(FISH_SHADER)
			paint.set_shader_parameter("skin", Paint.picture("plain"))
			var count := int(rng.randi_range(18, 34) * share)
			if count < 1:
				continue
			# They stay far out, where nobody counts their faces.
			var many := _many(Thin.coarse(kind, _whole_fish(kind), 0.3), paint, count)
			many.custom_aabb = AABB(middle - Vector3.ONE * 120, Vector3.ONE * 240)
			var offsets := PackedVector3Array()
			for k in count:
				offsets.append(Vector3(rng.randfn(0, 1.5), rng.randfn(0, 0.8), rng.randfn(0, 2.6)))
				_put_fish(many, k, offsets[k])
			schools.append({many = many, offsets = offsets, wide = rng.randf_range(16, 40), high = rng.randf_range(1.5, 13), speed = rng.randf_range(1.8, 4.2) * (1 if rng.randf() < 0.5 else -1),
				phase = rng.randf() * TAU, size = rng.randf_range(1.2, 2.4)})
			_teach(schools[-1])
	for i in 7:
		var jelly := Models.make("jelly", [Color(1, 0.35, 0.85), Color(0.35, 0.95, 1), Color(1, 0.8, 0.3)][i % 3])
		jelly.scale = Vector3.ONE * rng.randf_range(0.8, 2.2)
		add_child(jelly)
		var at := _spot(42, 5)
		drifters.append({node = jelly, at = Vector3(at.x, floor_at + rng.randf_range(4, 15), at.z), phase = rng.randf() * 9, kind = "jelly"})
	var angler := Models.make("angler", Color(1, 0.95, 0.5))
	angler.scale = Vector3.ONE * 1.7
	add_child(angler)
	drifters.append({node = angler, at = middle, phase = 0.0, kind = "angler"})

func _put_fish(many: MultiMeshInstance3D, i: int, off: Vector3) -> void:
	many.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, off))
	many.multimesh.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), i, 0))

## Tells the shader of a school everything about its way that stays the same.
func _teach(school: Dictionary) -> void:
	var paint: ShaderMaterial = school.many.material_override
	for part in [["centre", _centre(school)], ["spread", _spread(school)], ["wide", school.wide], ["way", signf(school.speed)], ["climb", _climb(school)], ["size", school.size]]:
		paint.set_shader_parameter(part[0], part[1])

## A small school that keeps circling one place, right outside its windows.
func _add_near_fish(around: Vector3, wide: float) -> void:
	var paint := _shader(FISH_SHADER)
	paint.set_shader_parameter("skin", Paint.picture("plain"))
	var many := _many(_whole_fish(["fish_orange", "fish_blue", "fish_silver", "fish_pink"][rng.randi() % 4]), paint, 14)
	many.custom_aabb = AABB(around - Vector3.ONE * (wide + 8), Vector3.ONE * (wide + 8) * 2)
	var offsets := PackedVector3Array()
	for k in 14:
		offsets.append(Vector3(clampf(rng.randfn(0, 0.5), -1, 1), clampf(rng.randfn(0, 0.5), -1, 1), rng.randfn(0, 2.0)))
		_put_fish(many, k, offsets[k])
	schools.append({many = many, offsets = offsets, wide = wide, around = around, high = 0.0, speed = rng.randf_range(1.6, 2.8) * (1 if rng.randf() < 0.5 else -1), phase = rng.randf() * TAU, size = rng.randf_range(0.9, 1.4)})
	_teach(schools[-1])

static var fish_meshes := {}

## Body and tail as one mesh, so that a whole school is one draw.
static func _whole_fish(kind: String) -> Mesh:
	if fish_meshes.has(kind):
		return fish_meshes[kind]
	var made := Models.make(kind)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: MeshInstance3D in made.find_children("*", "MeshInstance3D", true, false):
		var at := part.transform
		var above := part.get_parent()
		while above is Node3D and above != made:
			at = above.transform * at
			above = above.get_parent()
		for i in part.mesh.get_surface_count():
			tool.append_from(part.mesh, i, at)
	made.free()
	fish_meshes[kind] = Thin.steps(kind, tool.commit())
	return fish_meshes[kind]

func _add_bubbles(count: int) -> void:
	for i in count:
		var column := GPUParticles3D.new()
		column.amount = 26
		column.lifetime = 9
		column.preprocess = 9
		column.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 34, 8))
		var rise := ParticleProcessMaterial.new()
		rise.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		rise.emission_sphere_radius = 0.5
		rise.direction = Vector3.UP
		rise.spread = 5
		rise.initial_velocity_min = 1.6
		rise.initial_velocity_max = 3.0
		rise.gravity = Vector3.ZERO
		rise.scale_min = 0.4
		rise.scale_max = 1.6
		rise.turbulence_enabled = true
		rise.turbulence_noise_strength = 0.6
		rise.turbulence_noise_scale = 3
		column.process_material = rise
		column.draw_pass_1 = bubble()
		var at := _spot(26 if i < count - 2 else 50, 1.5)
		column.position = at
		add_child(column)

static func bubble() -> Mesh:
	if not Paint.kept.has("bubble"):
		var ball := SphereMesh.new()
		ball.radius = 0.09
		ball.height = 0.18
		ball.radial_segments = 8
		ball.rings = 4
		var paint := StandardMaterial3D.new()
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.albedo_color = Color(0.75, 1, 1, 0.42)
		paint.rim_enabled = true
		paint.roughness = 0.1
		paint.emission_enabled = true
		paint.emission = Color(0.25, 0.4, 0.42)
		ball.material = paint
		Paint.kept.bubble = ball
	return Paint.kept.bubble

func _add_shafts() -> void:
	shafts = _shader(SHAFT_SHADER)
	shafts.render_priority = -2
	var sheet := QuadMesh.new()
	sheet.size = Vector2(7, 46)
	for i in 12:
		var shaft := MeshInstance3D.new()
		shaft.mesh = sheet
		shaft.material_override = shafts
		var at := _spot(48, 7)
		shaft.position = Vector3(at.x, floor_at + 21, at.z)
		shaft.rotation = Vector3(0, rng.randf() * PI, rng.randf_range(0.18, 0.4))
		shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shaft)

## How far down this is, from 0 to 1. Deep water is darker, and green.
var down := 0.0

## The sun never reaches down here. What light there is comes from the city, and breathes slowly.
func light() -> void:
	var breath := 0.5 + 0.5 * sin(time * 0.11)
	var high := Color(0.05, 0.1, 0.34).lerp(Color(0.16, 0.05, 0.36), breath)
	sky.set_shader_parameter("high", high.lerp(Color(0.01, 0.12, 0.085), down))
	sky.set_shader_parameter("deep", Color(0.012, 0.01, 0.045).lerp(Color(0.002, 0.02, 0.016), down))
	sky.set_shader_parameter("sun", 0.3)
	shafts.set_shader_parameter("colour", Color(0.1, 0.75, 1).lerp(Color(1, 0.15, 0.7), breath))
	shafts.set_shader_parameter("power", 0.05 * (1 - 0.7 * down))
	if environment:
		environment.background_color = Color(0.012, 0.01, 0.045).lerp(Color(0.002, 0.02, 0.016), down)
		environment.ambient_light_energy = 0.34 * brightness
		sun.light_color = Color(0.4, 0.5, 1).lerp(Color(0.25, 0.9, 0.6), down)
		sun.light_energy = 0.45 * brightness
		sun.rotation = Vector3(-1.1, 0.5, 0)

## Half the width of an oval that goes around everything, corners too, with some water to spare.
func _around_all(spare: float) -> Vector2:
	return keep_out.size * 0.63 + Vector2.ONE * spare

func _centre(school: Dictionary) -> Vector3:
	return school.around if school.has("around") else middle + Vector3(0, floor_at - middle.y + school.high, 0)

func _spread(school: Dictionary) -> Vector2:
	return Vector2.ONE * school.wide if school.has("around") else _around_all(school.wide)

func _climb(school: Dictionary) -> float:
	return 0.4 if school.has("around") else 1.6

## Where one fish of a school is, once the school has turned this far around its middle.
## The shader does the same sums for the ones you see.
func fish_at(school: Dictionary, i: int, turn: float) -> Transform3D:
	var way := signf(school.speed)
	var centre := _centre(school)
	var spread := _spread(school)
	var climb := _climb(school)
	var off: Vector3 = school.offsets[i]
	var angle: float = turn + off.z / school.wide * way
	var wobble := sin(time * 0.6 + i) * 0.4
	var at := centre + Vector3(cos(angle) * (spread.x + off.x + wobble), off.y + sin(angle * 3) * climb, sin(angle) * (spread.y + off.x + wobble))
	var along := Vector3(-sin(angle) * spread.x, cos(angle * 3) * 3 * climb * 0.4, cos(angle) * spread.y) * way
	return Transform3D(Basis.looking_at(along) * Basis.from_scale(Vector3.ONE * school.size), at)

func _process(delta: float) -> void:
	time += delta
	light()
	for school in schools:
		var paint: ShaderMaterial = school.many.material_override
		paint.set_shader_parameter("turn", fposmod(school.phase + time * school.speed / school.wide, TAU))
		paint.set_shader_parameter("wave", fposmod(time * 0.6, TAU))
	for each in drifters:
		var node: Node3D = each.node
		if each.kind == "jelly":
			var beat := sin(time * 1.6 + each.phase)
			node.position = each.at + Vector3(sin(time * 0.1 + each.phase) * 3, sin(time * 0.23 + each.phase) * 2 + beat * 0.15, cos(time * 0.08 + each.phase) * 3)
			var body: Node3D = node.get_child(0)
			body.scale = Vector3(1 + beat * 0.09, 1 - beat * 0.13, 1 + beat * 0.09)
		else:
			var angle := time * 0.045
			var wide := _around_all(20)
			node.position = middle + Vector3(cos(angle) * wide.x, floor_at - middle.y + 7 + sin(angle * 4) * 2, sin(angle) * wide.y)
			node.rotation.y = -angle + PI
			var tail := node.find_child("tail", true, false)
			if tail:
				tail.rotation.y = sin(time * 2) * 0.4
	_tick_passing(delta)

## Every so often someone goes by.
func _tick_passing(delta: float) -> void:
	wait -= delta
	if wait <= 0:
		wait = rng.randf_range(12, 24)
		send_past(["submarine", "submarine", "freighter", "whale"][rng.randi() % 4])
	for each in passing.duplicate():
		each.node.position += each.way * delta
		each.node.position.y += sin(time * 0.7) * delta * 0.25
		if each.screw:
			each.screw.rotation.z += delta * 9
		if each.tail:
			each.tail.rotation.x = sin(time * 1.5) * 0.28
			each.node.rotation.x = sin(time * 1.5 + 1) * 0.03
		each.left -= delta
		if each.left <= 0:
			each.node.queue_free()
			passing.erase(each)

func send_past(kind: String) -> void:
	var node := Models.make(kind, Color(1, 0.9, 0.6), [Color(0.95, 0.35, 0.3), Color(0.35, 0.75, 0.4), Color(0.95, 0.75, 0.25), Color(0.6, 0.4, 0.85)][rng.randi() % 4])
	var angle := rng.randf() * TAU
	var way := Vector3(sin(angle), 0, cos(angle))
	var gap := rng.randf_range(14, 30) if kind == "submarine" else rng.randf_range(24, 38)
	var side := way.cross(Vector3.UP) * (maxf(keep_out.size.x, keep_out.size.y) / 2 + gap) * (1 if rng.randf() < 0.5 else -1)
	if front:
		way = front.cross(Vector3.UP) * (1 if rng.randf() < 0.5 else -1)
		side = front * (keep_out.size.y / 2 + gap * 0.8)
	node.position = middle - way * 110 + side
	node.position.y = floor_at + pass_high + rng.randf_range(0, 8)
	add_child(node)
	node.look_at_from_position(node.position, node.position + way)
	if kind != "whale":
		for i in 2 if kind == "submarine" else 1:
			var beam := SpotLight3D.new()
			beam.position = Vector3((i - 0.5) * 1.1, -0.9, -2.6) if kind == "submarine" else Vector3(0, -0.9, -8.9)
			beam.spot_range = 34
			beam.spot_angle = 20
			beam.light_energy = 5
			beam.light_color = Color(1, 0.95, 0.75)
			node.add_child(beam)
	elif front:
		Sfx.play("whale")
	var speed: float = {submarine = 9.0, freighter = 5.5, whale = 4.5}[kind]
	passing.append({node = node, way = way * speed, left = 220 / speed, screw = node.find_child("screw", true, false), tail = node.find_child("tail", true, false)})
