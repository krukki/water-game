class_name CityView
extends Node3D
## Draws the city exactly as City describes it, so that what you see is what you touch.

const WATER_SHADER := "
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform vec4 tint : source_color;
uniform vec4 shine : source_color;
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 spot = floor(world.xz * 5.0) / 5.0;
	float wave = sin(spot.x * 1.7 + TIME * 1.1) + sin(spot.y * 2.3 - TIME * 0.9) + sin((spot.x + spot.y) * 3.1 + TIME * 1.7);
	float crest = step(2.05, wave);
	ALBEDO = mix(tint.rgb, shine.rgb, crest * 0.6);
	EMISSION = shine.rgb * crest * 0.25;
	ROUGHNESS = 0.12;
	METALLIC = 0.3;
	ALPHA = 0.72 + crest * 0.2;
}"
const DOME_SHADER := "
shader_type spatial;
render_mode unshaded, cull_front, fog_disabled;
uniform vec4 deep : source_color;
uniform vec4 high : source_color;
uniform vec4 frame : source_color;
void fragment() {
	vec3 way = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
	vec3 colour = mix(deep.rgb, high.rgb, smoothstep(-0.05, 1.0, way.y));
	float rays = sin(atan(way.z, way.x) * 14.0 + TIME * 0.08) * sin(atan(way.z, way.x) * 9.0 - TIME * 0.05);
	colour += high.rgb * max(rays, 0.0) * smoothstep(0.2, 0.9, way.y) * 0.35;
	vec2 grid = vec2(atan(way.z, way.x) * 7.0 / 3.14159, way.y * 7.0);
	vec2 edge = abs(fract(grid) - 0.5);
	float line = step(0.482, max(edge.x, edge.y));
	ALBEDO = mix(colour, frame.rgb, line * 0.7);
}"
const PALETTES := {
	"market": {road = Color(0.3, 0.34, 0.4), wall = Color(0.33, 0.3, 0.42), roof = Color(0.3, 0.38, 0.42), deep = Color(0.008, 0.05, 0.075), high = Color(0.03, 0.2, 0.24), neon = [Color(1, 0.2, 0.7), Color(0.2, 0.95, 1), Color(1, 0.8, 0.25), Color(0.6, 0.35, 1)]},
	"blackwater": {road = Color(0.24, 0.2, 0.3), wall = Color(0.3, 0.2, 0.3), roof = Color(0.34, 0.26, 0.4), deep = Color(0.03, 0.01, 0.05), high = Color(0.14, 0.05, 0.22), neon = [Color(0.6, 0.2, 1), Color(0.3, 1, 0.55), Color(1, 0.3, 0.3)]},
}
const TINTS := {tower = Color(0.75, 0.85, 1.05), laboratory = Color(1.25, 1.3, 1.3), market = Color(1.15, 0.95, 0.8), pump = Color(1.1, 0.85, 0.6), apartments = Color(1.0, 0.75, 0.85), ruin = Color(0.7, 0.75, 0.65)}

var run: Run
var city: City
var palette: Dictionary
var tools := {}
var water: MeshInstance3D
var lamps: Array[OmniLight3D] = []
var beast: Node3D
var rain: GPUParticles3D
var environment: Environment
var rng := RandomNumberGenerator.new()

func build(from: Run) -> void:
	run = from
	city = run.city
	rng.seed = city.number
	palette = PALETTES.get(run.breach.get("district", ""), PALETTES.market)
	for name in ["road", "wall", "roof", "tall"]:
		tools[name] = SurfaceTool.new()
		tools[name].begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in City.WIDE:
		for x in City.WIDE:
			_tile(x, z)
	_finish_meshes()
	_add_signs()
	_add_lamps()
	_add_sky()
	_add_water()
	_add_submarine()
	if run.event == "leviathan":
		_add_beast()
	if run.event == "acid_rain":
		_add_rain()

func _kind_at(x: int, z: int) -> String:
	var bx := (x - City.STREET) / (City.BLOCK + City.STREET)
	var bz := (z - City.STREET) / (City.BLOCK + City.STREET)
	if x < City.STREET or z < City.STREET or bx >= City.BLOCKS or bz >= City.BLOCKS:
		return ""
	if (x - City.STREET) % 16 >= City.BLOCK or (z - City.STREET) % 16 >= City.BLOCK:
		return ""
	return city.kinds[bz * City.BLOCKS + bx]

func _corner_height(tile: int, cx: float, cz: float) -> float:
	return city.low[tile] + city.rise_x[tile] * (cx - 0.5) + city.rise_z[tile] * (cz - 0.5)

func _tile(x: int, z: int) -> void:
	var tile := z * City.WIDE + x
	var kind := _kind_at(x, z)
	var tint: Color = TINTS.get(kind, Color.WHITE)
	var at := Vector3(x, 0, z) * City.TILE
	var t := City.TILE
	var h := [_corner_height(tile, 0, 0), _corner_height(tile, 1, 0), _corner_height(tile, 1, 1), _corner_height(tile, 0, 1)]
	var raised := city.low[tile] > 0.01
	var shade := 0.92 + 0.08 * ((x + z) % 2)
	var top: Color = (palette.roof if raised else palette.road) * tint * shade
	_quad("roof" if raised else "road", [at + Vector3(0, h[0], 0), at + Vector3(t, h[1], 0), at + Vector3(t, h[2], t), at + Vector3(0, h[3], t)], Vector3.UP, top)
	var sides := [[1, 0, 1, 2], [-1, 0, 3, 0], [0, 1, 2, 3], [0, -1, 0, 1]]
	var corner := [Vector3(0, 0, 0), Vector3(t, 0, 0), Vector3(t, 0, t), Vector3(0, 0, t)]
	for side in sides:
		var nx: int = x + side[0]
		var nz: int = z + side[1]
		var inside := nx >= 0 and nz >= 0 and nx < City.WIDE and nz < City.WIDE
		var a: int = side[2]
		var b: int = side[3]
		var out := Vector3(side[0], 0, side[1])
		if raised:
			var under := [0.0, 0.0]
			if inside:
				var other := nz * City.WIDE + nx
				var ca: Vector3 = (corner[a] - out * t) / t
				var cb: Vector3 = (corner[b] - out * t) / t
				under = [_corner_height(other, ca.x, ca.z), _corner_height(other, cb.x, cb.z)]
			if h[a] > under[0] + 0.01 or h[b] > under[1] + 0.01:
				var wall: Color = palette.wall * tint
				var tall: bool = city.low[tile] > 9
				if tall:
					_quad("tall", [at + corner[a] + Vector3.UP * h[a], at + corner[b] + Vector3.UP * h[b], at + corner[b] + Vector3.UP * under[1], at + corner[a] + Vector3.UP * under[0]], out, wall)
				else:
					_quad("wall", [at + corner[a] + Vector3.UP * h[a], at + corner[b] + Vector3.UP * h[b], at + corner[b] + Vector3.UP * minf(under[1], h[b]), at + corner[a] + Vector3.UP * minf(under[0], h[a])], out, wall)
		if city.deck[tile] >= 0:
			var level := city.deck[tile]
			if not inside or city.deck[nz * City.WIDE + nx] < 0:
				var trim: Color = palette.roof * tint * 0.7
				_quad("wall", [at + corner[a] + Vector3.UP * level, at + corner[b] + Vector3.UP * level, at + corner[b] + Vector3.UP * (level - City.SLAB), at + corner[a] + Vector3.UP * (level - City.SLAB)], out, trim)
	if city.deck[tile] >= 0:
		var level := city.deck[tile]
		_quad("roof", [at + Vector3(0, level, 0), at + Vector3(t, level, 0), at + Vector3(t, level, t), at + Vector3(0, level, t)], Vector3.UP, palette.roof * tint * shade)
		var low := level - City.SLAB
		_quad("wall", [at + Vector3(0, low, t), at + Vector3(t, low, t), at + Vector3(t, low, 0), at + Vector3(0, low, 0)], Vector3.DOWN, palette.wall * tint * 0.8)

## Four corners in order, seen from the front.
func _quad(name: String, c: Array, normal: Vector3, colour: Color) -> void:
	var tool: SurfaceTool = tools[name]
	var facing: Vector3 = (c[2] - c[0]).cross(c[1] - c[0])
	var order := [0, 1, 2, 0, 2, 3] if facing.dot(normal) > 0 else [0, 2, 1, 0, 3, 2]
	var size := 8.0 if name == "tall" else City.TILE
	for i in order:
		var p: Vector3 = c[i]
		tool.set_normal(normal)
		tool.set_color(colour)
		tool.set_uv(Vector2(p.x, p.z) / size if absf(normal.y) > 0.5 else Vector2(p.x + p.z, -p.y) / size)
		tool.add_vertex(p)

func _finish_meshes() -> void:
	for name in tools:
		var mesh: ArrayMesh = tools[name].commit()
		if mesh == null or mesh.get_surface_count() == 0:
			continue
		var paint: StandardMaterial3D = Paint.solid(name if name != "tall" else "wall").duplicate()
		if name == "tall":
			paint.emission_enabled = true
			paint.emission_texture = Paint.windows()
			paint.emission_energy_multiplier = 0.15 if run.event == "power_cut" else 1.5
		if name in ["road", "roof"]:
			paint.roughness = 0.35
		mesh.surface_set_material(0, paint)
		var shown := MeshInstance3D.new()
		shown.mesh = mesh
		add_child(shown)

func _neon() -> Color:
	return palette.neon[rng.randi() % palette.neon.size()]

## Neon strips and signs on the walls. Dark during a power cut.
func _add_signs() -> void:
	var groups := {}
	for block in City.BLOCKS * City.BLOCKS:
		var from := Vector3(block % City.BLOCKS * 16 + 5, 0, block / City.BLOCKS * 16 + 5) * City.TILE
		var colour := _neon()
		var kind: String = city.kinds[block]
		if not groups.has(colour):
			groups[colour] = SurfaceTool.new()
			groups[colour].begin(Mesh.PRIMITIVE_TRIANGLES)
		var tool: SurfaceTool = groups[colour]
		if kind != "market":
			for side in 4:
				var middle: Vector3 = from + [Vector3(10, 4.75, -0.06), Vector3(10, 4.75, 20.06), Vector3(-0.06, 4.75, 10), Vector3(20.06, 4.75, 10)][side]
				Looks.box(tool, middle, Vector3(20, 0.12, 0.12) if side < 2 else Vector3(0.12, 0.12, 20), Color.WHITE)
		else:
			for i in 7:
				var spot := from + Vector3(rng.randf_range(2, 18), rng.randf_range(3.6, 4.6), rng.randf_range(2, 18))
				Looks.box(tool, spot, Vector3(rng.randf_range(0.8, 2.2), 0.5, 0.1), Color.WHITE)
		if kind in ["tower", "apartments"]:
			var high := city.low[(block / City.BLOCKS * 16 + 5 + (3 if kind == "tower" else 1)) * City.WIDE + block % City.BLOCKS * 16 + 5 + 4]
			var spots := [Vector3(10, 0, 5.94), Vector3(5.94, 0, 10)] if kind == "tower" else [Vector3(8, 0, -0.08), Vector3(12, 0, 8.08)]
			for spot: Vector3 in spots:
				var tall := rng.randf_range(2, 4)
				Looks.box(tool, from + spot + Vector3.UP * minf(high - 2.5, rng.randf_range(8, 13)), Vector3(1.1, tall, 0.14) if spot.z != 10 else Vector3(0.14, tall, 1.1), Color.WHITE)
	for colour in groups:
		var shown := MeshInstance3D.new()
		shown.mesh = groups[colour].commit()
		shown.material_override = Paint.glow(colour, 0.12 if run.event == "power_cut" else 2.2)
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shown)

func _add_lamps() -> void:
	var power := 0.12 if run.event == "power_cut" else 1.0
	for z in City.BLOCKS + 1:
		for x in City.BLOCKS + 1:
			_lamp(Vector3(x * 32 + 4, 4.2, z * 32 + 4), _neon(), 15, 2.6 * power)
	for block in City.BLOCKS * City.BLOCKS:
		var middle := Vector3(block % City.BLOCKS * 32 + 20, 0, block / City.BLOCKS * 32 + 20)
		_lamp(middle + Vector3(-5, 2.8, 5), Color(1, 0.75, 0.45), 11, 1.7 * power)
		_lamp(middle + Vector3(4, 8.2, 6), _neon(), 14, 1.7 * power)
	_lamp(city.dock + Vector3(0, 3, 0), Color(0.6, 1, 0.9), 10, 2.0)
	for item in run.items:
		if item.goal or item.kind in ["idol", "bench", "vault"]:
			_lamp(item.position + Vector3.UP * 2.5, Color(1, 0.5, 0.35) if item.goal else Color(0.9, 0.5, 0.9), 7, 1.2)

func _lamp(at: Vector3, colour: Color, reach: float, power: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = colour
	lamp.omni_range = reach
	lamp.light_energy = power
	lamp.light_specular = 0.6
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 55
	lamp.distance_fade_length = 15
	add_child(lamp)
	lamps.append(lamp)

func _add_sky() -> void:
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = palette.deep
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = palette.high.lightened(0.45)
	environment.ambient_light_energy = 0.24 if run.event == "power_cut" else 0.42
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.7
	environment.glow_bloom = 0.04
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_depth_begin = 12
	environment.fog_depth_end = 95
	environment.fog_depth_curve = 1.1
	environment.fog_light_color = palette.deep.lerp(palette.high, 0.45)
	environment.fog_density = 0.93
	environment.adjustment_enabled = true
	environment.adjustment_brightness = run.save.data.settings.brightness
	environment.adjustment_saturation = 1.15
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var surface := DirectionalLight3D.new()
	surface.rotation_degrees = Vector3(-68, 35, 0)
	surface.light_color = palette.high.lightened(0.5)
	surface.light_energy = 0.12 if run.event == "power_cut" else 0.4
	surface.shadow_enabled = true
	surface.directional_shadow_max_distance = 70
	add_child(surface)
	var dome := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 150
	ball.height = 300
	dome.mesh = ball
	dome.position = Vector3(City.SPAN / 2, 0, City.SPAN / 2)
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = DOME_SHADER
	paint.set_shader_parameter("deep", palette.deep)
	paint.set_shader_parameter("high", palette.high)
	paint.set_shader_parameter("frame", palette.high.lightened(0.15))
	dome.material_override = paint
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dome)

func _add_water() -> void:
	water = MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE * City.SPAN * 1.6
	water.mesh = sheet
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = WATER_SHADER
	paint.set_shader_parameter("tint", palette.deep.lerp(palette.high, 0.5))
	paint.set_shader_parameter("shine", palette.high.lightened(0.35))
	water.material_override = paint
	water.position = Vector3(City.SPAN / 2, run.water, City.SPAN / 2)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

func _add_submarine() -> void:
	var skin: Dictionary = Data.SKINS[run.save.data.skin]
	var sub := submarine(skin)
	sub.position = city.dock + Vector3(-5.2, 0.4, 0)
	sub.rotation_degrees.y = 90
	add_child(sub)

static func submarine(skin: Dictionary) -> Node3D:
	var hull: Color = skin.hull
	var dark := hull.darkened(0.4)
	var boxes := [
		[Vector3(0, 0, 0), Vector3(2.6, 2.4, 6.4), hull], [Vector3(0, 0, -3.7), Vector3(2.0, 1.8, 1.2), hull.lightened(0.1)], [Vector3(0, 0.1, -4.35), Vector3(1.4, 1.1, 0.14), null],
		[Vector3(0, 0, 3.6), Vector3(1.8, 1.6, 1.0), dark], [Vector3(0, 1.6, 0.3), Vector3(1.2, 1.0, 1.8), dark], [Vector3(0, 2.4, 0.6), Vector3(0.12, 1.0, 0.12), dark],
		[Vector3(1.7, 0, 2.4), Vector3(1.2, 0.16, 1.0), dark], [Vector3(-1.7, 0, 2.4), Vector3(1.2, 0.16, 1.0), dark], [Vector3(0, 0.9, 4.0), Vector3(0.16, 1.6, 1.0), dark],
		[Vector3(1.32, 0.3, 0), Vector3(0.05, 0.14, 5.6), null], [Vector3(-1.32, 0.3, 0), Vector3(0.05, 0.14, 5.6), null], [Vector3(0, 0, 4.25), Vector3(1.4, 0.2, 0.1), null], [Vector3(0, 0, 4.25), Vector3(0.2, 1.4, 0.1), null]]
	if skin.name == "Grinning Shark":
		for i in 6:
			boxes.append([Vector3((i - 2.5) * 0.3, -0.62, -4.34), Vector3(0.16, 0.24, 0.1), Color.WHITE])
	var root := Node3D.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = Looks._mesh("submarine_" + skin.name, boxes, skin.trim)
	root.add_child(mesh)
	return root

func _add_beast() -> void:
	beast = Node3D.new()
	var boxes := []
	for i in 9:
		boxes.append([Vector3(0, sin(i * 0.8) * 2, i * 7.0), Vector3(9 - i * 0.8, 7 - i * 0.6, 6.6), Color(0.1, 0.16, 0.2)])
		boxes.append([Vector3(0, sin(i * 0.8) * 2 + 3.8 - i * 0.3, i * 7.0), Vector3(0.5, 0.5, 4), null])
	boxes.append([Vector3(3.2, 1.5, -3.4), Vector3(0.9, 0.9, 0.3), null])
	boxes.append([Vector3(-3.2, 1.5, -3.4), Vector3(0.9, 0.9, 0.3), null])
	var mesh := MeshInstance3D.new()
	mesh.mesh = Looks._mesh("beast", boxes, Color(1, 0.35, 0.25))
	beast.add_child(mesh)
	add_child(beast)

func _add_rain() -> void:
	rain = GPUParticles3D.new()
	rain.amount = 700
	rain.lifetime = 1.1
	var fall := ParticleProcessMaterial.new()
	fall.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fall.emission_box_extents = Vector3(16, 1, 16)
	fall.direction = Vector3.DOWN
	fall.spread = 2
	fall.initial_velocity_min = 16
	fall.initial_velocity_max = 20
	rain.process_material = fall
	var drop := BoxMesh.new()
	drop.size = Vector3(0.03, 0.6, 0.03)
	drop.material = Paint.glow(Color(0.55, 1, 0.25), 1.3)
	rain.draw_pass_1 = drop
	rain.emitting = false
	add_child(rain)

func _process(delta: float) -> void:
	water.position.y = run.water
	for item in run.items:
		if item.kind in ["chip", "gun", "health", "creature"]:
			item.look.rotation.y += delta * 1.6
			item.look.position.y = sin(run.clock.elapsed() * 2 + item.position.x) * 0.08 + maxf(0, run.water - item.position.y - 0.4)
		if item.kind in ["prisoner", "reactor", "valve", "seal", "terminal"]:
			continue
	if beast:
		var angle := run.clock.elapsed() * 0.09
		beast.position = Vector3(City.SPAN / 2 + cos(angle) * 96, 46 + sin(angle * 3) * 8, City.SPAN / 2 + sin(angle) * 96)
		beast.rotation.y = -angle + PI
	if rain:
		rain.emitting = run.acid
		rain.position = run.eye.position + Vector3.UP * 13
	if run.clock.broken():
		environment.fog_light_color = environment.fog_light_color.lerp(Color(0.25, 0.03, 0.04), delta * 0.2)
	if run.player.blind > 0:
		environment.fog_depth_end = 9
	else:
		environment.fog_depth_end = move_toward(environment.fog_depth_end, 95, 60 * delta)
