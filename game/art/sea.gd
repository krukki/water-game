class_name Sea
extends Node3D
## The open sea: floor, plants, fish, bubbles, passing submarines, and the light of the time of day.
## The house, the ride and the market all look out at it.

## Seconds from one sunrise to the next.
const DAY := 480.0
## The same time everywhere, so that a day goes on while you are out.
static var time := DAY * 0.22

const SKY_SHADER := "
shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled;
uniform vec4 deep : source_color;
uniform vec4 high : source_color;
uniform float sun = 1.0;
uniform float ribs = 0.0;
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
	colour += vec3(0.8, 1.0, 0.9) * step(0.9, ripple) * top * 0.55 * sun;
	vec2 grid = vec2(atan(to.z, to.x) * 9.0 / 3.14159, asin(clamp(to.y, -1.0, 1.0)) * 5.5);
	vec2 edge = abs(fract(grid) - 0.5);
	float line = step(0.478, max(edge.x, edge.y)) * ribs;
	ALBEDO = mix(colour, vec3(0.16, 0.2, 0.3), line);
}"
const FISH_SHADER := "
shader_type spatial;
render_mode diffuse_lambert;
uniform sampler2D skin : source_color, filter_nearest_mipmap;
void vertex() {
	float beat = TIME * (7.0 + INSTANCE_CUSTOM.y * 5.0) + INSTANCE_CUSTOM.x * 40.0;
	VERTEX.x += sin(beat + VERTEX.z * 7.0) * 0.07 * (VERTEX.z + 0.3);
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
var ribs := 0.0
## The side that has the windows. Everyone who passes, passes there. Nowhere means all around.
var front := Vector3.ZERO
## How far above the floor they go by.
var pass_high := 9.0

## Everything about the light at one time of day, from 0 to 1. Noon is at a quarter past, midnight at three quarters.
static func light_at(part: float) -> Dictionary:
	var high := sin(part * TAU)
	var day := smoothstep(-0.25, 0.45, high)
	var dusk := maxf(0, 1 - absf(high) * 3.2)
	var top := Color(0.03, 0.06, 0.2).lerp(Color(0.16, 0.78, 0.86), day).lerp(Color(1.0, 0.45, 0.42), dusk * 0.55)
	var deep := Color(0.012, 0.015, 0.07).lerp(Color(0.02, 0.24, 0.42), day).lerp(Color(0.24, 0.08, 0.3), dusk * 0.5)
	return {day = day, dusk = dusk, top = top, deep = deep,
		sun = Color(0.55, 0.65, 1).lerp(Color(1, 0.97, 0.82), day).lerp(Color(1, 0.55, 0.35), dusk * 0.7),
		power = lerpf(0.35, 2.3, day), slant = clampf(part * 2, 0, 1) if part < 0.5 else clampf((part - 0.5) * 2, 0, 1)}

static func hour() -> float:
	return fposmod(time / DAY, 1.0)

## The clock on the wall. The sun comes up at six.
static func clock_text() -> String:
	var minutes := int(fposmod(hour() * 24 + 6, 24) * 60)
	return "%02d:%02d" % [minutes / 60, minutes % 60]

func start(options := {}) -> void:
	rng.seed = options.get("seed", 9)
	floor_at = options.get("floor", floor_at)
	middle = options.get("middle", middle)
	keep_out = options.get("keep_out", keep_out)
	ribs = options.get("ribs", 0.0)
	front = options.get("front", front)
	pass_high = options.get("pass_high", pass_high)
	ground = FastNoiseLite.new()
	ground.seed = rng.seed
	ground.frequency = 0.028
	if options.get("air", true):
		_add_air()
	_add_sky()
	_add_floor(options.get("reach", 110.0))
	_add_plants(options.get("reach", 110.0), options.get("plants", 130))
	_add_fish(options.get("fish", 1.0))
	_add_bubbles(options.get("bubbles", 7))
	_add_shafts()
	light()

func height_at(x: float, z: float) -> float:
	var rough := ground.get_noise_2d(x, z) * 4.5 + ground.get_noise_2d(x * 4, z * 4) * 0.8
	var out := Vector2(x - middle.x, z - middle.z).length()
	return floor_at + rough * clampf((_outside(x, z) - 1) / 14, 0.05, 1) + maxf(0, out - 60) * 0.16

func _outside(x: float, z: float) -> float:
	if keep_out.size == Vector2.ZERO:
		return 99
	var gap := Vector2(maxf(keep_out.position.x - x, x - keep_out.end.x), maxf(keep_out.position.y - z, z - keep_out.end.y))
	return maxf(gap.x, gap.y)

func _add_air() -> void:
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_depth_begin = 14
	environment.fog_depth_end = 125
	environment.fog_density = 0.94
	environment.glow_enabled = true
	environment.glow_intensity = 0.45
	environment.glow_bloom = 0.02
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 1.12
	var holder := WorldEnvironment.new()
	holder.environment = environment
	add_child(holder)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60
	add_child(sun)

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
	sky.set_shader_parameter("ribs", ribs)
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
		paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
		paint.roughness = 0.85
		paint.metallic_specular = 0.2
		Paint.kept[key] = paint
	return Paint.kept[key]

func _add_floor(reach: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var each := 3.0
	var count := int(reach * 2 / each)
	for z in count:
		for x in count:
			var corners := []
			for step in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var px: float = middle.x - reach + (x + step.x) * each
				var pz: float = middle.z - reach + (z + step.y) * each
				corners.append(Vector3(px, height_at(px, pz), pz))
			if _outside(corners[0].x + 1.5, corners[0].z + 1.5) < -4:
				continue
			for i in [0, 1, 2, 0, 2, 3]:
				var p: Vector3 = corners[i]
				tool.set_color(Color.WHITE * (0.78 + 0.35 * ground.get_noise_2d(p.x * 3, p.z * 3 + 500)))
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
		var many := _many(stone, painted(kind, Color(1.2, 1.2, 1.3)), 46)
		for i in 46:
			var at := _spot(reach * 0.8, 4)
			var size := rng.randf_range(0.8, 3.6)
			many.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(rng.randf() * 3, rng.randf() * 6, 0)) * Basis.from_scale(Vector3(size, size * rng.randf_range(0.6, 1.5), size)), at))

func _spot(reach: float, clear: float) -> Vector3:
	for i in 40:
		var angle := rng.randf() * TAU
		var far := reach * sqrt(rng.randf_range(0.02, 1))
		var x := middle.x + cos(angle) * far
		var z := middle.z + sin(angle) * far
		if _outside(x, z) > clear:
			return Vector3(x, height_at(x, z), z)
	return Vector3(middle.x + reach, floor_at, middle.z)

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
		var many := _many(mesh_of(each[0]), paint, each[1])
		var clump := Vector3.ZERO
		for i in int(each[1]):
			if i % 6 == 0:
				clump = _spot(reach * 0.62, 5)
			var at := clump + Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4))
			if _outside(at.x, at.z) < 2.5:
				at = clump
			at.y = height_at(at.x, at.z) - 0.1
			var size := rng.randf_range(each[2], each[3])
			many.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * size), at))

## Drowned towers with their lights still on, somewhere inside this part of the floor.
func add_city(part: Rect2, count: int) -> void:
	var dark := Sheet.new()
	var lit := [Sheet.new(), Sheet.new(), Sheet.new()]
	for i in count:
		var size := Vector3(rng.randf_range(4, 10), rng.randf_range(12, 42), rng.randf_range(4, 8))
		var at := Vector3(rng.randf_range(part.position.x, part.end.x), floor_at - 5 + size.y / 2, rng.randf_range(part.position.y, part.end.y))
		dark.box(at, size, Color(0.5, 0.55, 0.75))
		for k in int(size.y * 0.8):
			var spot := at + Vector3(rng.randf_range(-0.42, 0.42) * size.x, rng.randf_range(-0.3, 0.48) * size.y, size.z / 2 + 0.05)
			lit[(i + k % 2) % 3].box(spot, Vector3(rng.randf_range(0.4, 1.5), rng.randf_range(0.35, 0.8), 0.1), Color.WHITE)
	dark.show(self, painted("wall_concrete"), false)
	for i in 3:
		lit[i].show(self, Paint.glow([Color(1, 0.25, 0.65), Color(0.25, 0.95, 1), Color(1, 0.8, 0.25)][i], 5.0), false)

func _add_fish(share: float) -> void:
	for kind in ["fish_orange", "fish_blue", "fish_silver", "fish_pink"]:
		for i in 2:
			var paint := _shader(FISH_SHADER)
			paint.set_shader_parameter("skin", Paint.picture("plain"))
			var count := int(rng.randi_range(18, 34) * share)
			if count < 1:
				continue
			var many := _many(_whole_fish(kind), paint, count)
			many.custom_aabb = AABB(middle - Vector3.ONE * 120, Vector3.ONE * 240)
			var offsets := PackedVector3Array()
			for k in count:
				offsets.append(Vector3(rng.randfn(0, 1.5), rng.randfn(0, 0.8), rng.randfn(0, 2.6)))
				many.multimesh.set_instance_custom_data(k, Color(rng.randf(), rng.randf(), 0, 0))
			schools.append({many = many, offsets = offsets, wide = rng.randf_range(16, 40), high = rng.randf_range(1.5, 13), speed = rng.randf_range(1.8, 4.2) * (1 if rng.randf() < 0.5 else -1),
				phase = rng.randf() * TAU, size = rng.randf_range(1.2, 2.4)})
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
	fish_meshes[kind] = tool.commit()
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

## Sets every light for the time of day.
func light() -> void:
	var now := light_at(hour())
	sky.set_shader_parameter("high", now.top)
	sky.set_shader_parameter("deep", now.deep)
	sky.set_shader_parameter("sun", clampf(now.power / 2, 0.15, 1.2))
	shafts.set_shader_parameter("colour", now.sun.lerp(now.top, 0.4))
	shafts.set_shader_parameter("power", 0.2 * now.day + 0.1 * now.dusk + 0.015)
	if environment:
		environment.background_color = now.deep
		environment.ambient_light_color = now.top.lerp(Color(0.85, 0.85, 1), 0.45)
		environment.ambient_light_energy = lerpf(0.28, 0.62, now.day) * brightness
		environment.fog_light_color = now.deep.lerp(now.top, 0.42)
		sun.light_color = now.sun
		sun.light_energy = now.power * brightness
		sun.rotation = Vector3(-0.75 - 0.6 * sin(now.slant * PI), lerpf(-1.1, 1.1, now.slant), 0)

func _process(delta: float) -> void:
	time += delta
	light()
	for school in schools:
		var turn: float = school.phase + time * school.speed / school.wide
		var many: MultiMesh = school.many.multimesh
		var way := signf(school.speed)
		var spread: Vector2 = Vector2(keep_out.size.x, keep_out.size.y) / 2 + Vector2.ONE * school.wide
		for i in many.instance_count:
			var off: Vector3 = school.offsets[i]
			var angle: float = turn + off.z / school.wide * way
			var wobble := sin(time * 0.6 + i) * 0.4
			var at := middle + Vector3(cos(angle) * (spread.x + off.x + wobble), floor_at - middle.y + school.high + off.y + sin(angle * 3) * 1.6, sin(angle) * (spread.y + off.x))
			var along := Vector3(-sin(angle) * spread.x, cos(angle * 3) * 1.6, cos(angle) * spread.y) * way
			many.set_instance_transform(i, Transform3D(Basis.looking_at(along) * Basis.from_scale(Vector3.ONE * school.size), at))
	for each in drifters:
		var node: Node3D = each.node
		if each.kind == "jelly":
			var beat := sin(time * 1.6 + each.phase)
			node.position = each.at + Vector3(sin(time * 0.1 + each.phase) * 3, sin(time * 0.23 + each.phase) * 2 + beat * 0.15, cos(time * 0.08 + each.phase) * 3)
			var body: Node3D = node.get_child(0)
			body.scale = Vector3(1 + beat * 0.09, 1 - beat * 0.13, 1 + beat * 0.09)
		else:
			var angle := time * 0.045
			var wide := keep_out.size / 2 + Vector2(24, 24)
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
