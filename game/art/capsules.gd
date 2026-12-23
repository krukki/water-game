class_name Capsules
extends Node3D
## The hulls of the market: round metal with round windows, exactly where City says the glass is.

const MOST_WINDOWS := 110
const MOST_NEIGHBOURS := 10
## A hull lets you through where another one joins it, and has holes for its windows.
const HULL := "
shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
uniform sampler2D skin : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec4 tint : source_color;
uniform int windows = 0;
uniform vec4 window[110];
uniform int others = 0;
uniform vec4 other_a[10];
uniform vec4 other_b[10];
varying vec3 world;
varying vec3 out_way;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	for (int i = 0; i < others; i++) {
		vec3 along = other_b[i].xyz - other_a[i].xyz;
		float part = clamp(dot(world - other_a[i].xyz, along) / max(dot(along, along), 0.0001), 0.0, 1.0);
		if (distance(world, other_a[i].xyz + along * part) < other_a[i].w) { discard; }
	}
	for (int i = 0; i < windows; i++) {
		if (distance(world, window[i].xyz) < window[i].w) { discard; }
	}
	vec3 flat_way = abs(out_way);
	vec2 at = flat_way.y > max(flat_way.x, flat_way.z) ? world.xz : (flat_way.x > flat_way.z ? world.zy : world.xy);
	vec3 paint = texture(skin, at / 3.0).rgb;
	ALBEDO = paint * tint.rgb;
	ROUGHNESS = 0.45;
	METALLIC = 0.35;
	SPECULAR = 0.6;
}"
## Hardly there, except where it shines: two slanted streaks, and brighter towards the rim.
const PANE := "
shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, specular_schlick_ggx;
varying vec3 spot;
void vertex() { spot = VERTEX; }
void fragment() {
	// Two short glints near the edge, and nothing over the view.
	float far = length(spot.xz);
	float turn = atan(spot.z, spot.x);
	float shine = step(abs(far - 0.76), 0.022) * (step(abs(turn - 0.8), 0.42) + step(abs(turn - 1.42), 0.07));
	float rim = smoothstep(0.8, 1.0, far);
	ALBEDO = vec3(0.55, 0.9, 1.0);
	EMISSION = vec3(0.25, 0.6, 0.8) * (shine * 0.55 + rim * 0.08);
	ROUGHNESS = 0.06;
	ALPHA = 0.03 + shine * 0.25 + rim * 0.10;
}"

var city: City
var palette: Dictionary
var dark := false
## Every round window: {at, out, wide, shell}
var windows: Array[Dictionary] = []

func build(from: City, colours: Dictionary, no_power: bool) -> void:
	city = from
	palette = colours
	dark = no_power
	for i in city.shells.size():
		_add_windows(i)
	for i in city.shells.size():
		_add_hull(i)
	_add_rings()
	_add_mouths()
	_add_belts()
	_add_legs()

## Rows of windows: height above the middle, radius, and the least room between two of them.
func _rows(shell: Dictionary) -> Array:
	if shell.name == "drain":
		return [[0.1, 0.75, 1.0]]
	if shell.kind == "tunnel":
		return [[0.6, 1.0, 0.7]]
	var rows := []
	if shell.r < 8:
		return [[0.8, 1.15, 0.9], [4.2, 1.1, 0.8]]
	if shell.glass:
		# Above the galleries there is more glass than metal.
		var next: float = asin(6.1 / shell.r) + 4.6 / shell.r + 0.03
		rows = [[1.25, 1.5, 0.3], [6.1, 2.3, 0.22], [shell.r * sin(next), 2.3, 0.22]]
	else:
		rows = [[1.0, 1.3, 1.1], [5.6, 1.45, 0.9], [shell.r * 0.87, 1.4, 0.8]]
	if shell.name in ["THE SINK", "CLINIC"]:
		rows.append([-3.0, 0.95, 0.8])
	return rows

func _add_windows(i: int) -> void:
	var shell := city.shells[i]
	var along: Vector3 = shell.b - shell.a
	var long := along.length()
	var way := along.normalized() if long > 0 else Vector3.RIGHT
	var side := way.cross(Vector3.UP).normalized()
	for row in _rows(shell):
		var across: float = sqrt(shell.r * shell.r - row[0] * row[0])
		# Walk around the capsule at this height: along one side, around the end, and back.
		var around: float = long * 2 + TAU * across
		var many := int(around / (row[1] * 2 + row[2]))
		for k in many:
			var gone := (k + 0.5) * around / many
			var spot: Vector3
			var out: Vector3
			if gone < long:
				spot = shell.a + way * gone
				out = side
			elif gone < long + PI * across:
				spot = shell.b
				out = side.rotated(Vector3.UP, (gone - long) / across)
				if out.dot(way) < -0.01:
					out = side.rotated(Vector3.UP, -(gone - long) / across)
			elif gone < long * 2 + PI * across:
				spot = shell.b - way * (gone - long - PI * across)
				out = -side
			else:
				spot = shell.a
				var turn := (gone - long * 2 - PI * across) / across
				out = (-side).rotated(Vector3.UP, turn)
				if out.dot(way) > 0.01:
					out = (-side).rotated(Vector3.UP, -turn)
			_window(i, (out * across + Vector3.UP * row[0]) / shell.r, spot, row[1])
	# And one in the top, or a line of them.
	var top: float = 0.8 if shell.kind == "tunnel" else (shell.r * 0.24 if shell.glass else minf(2.3, shell.r * 0.22))
	if shell.name != "drain":
		var many := maxi(1, int(long / (top * 2 + 0.9)))
		for k in many:
			_window(i, Vector3.UP, shell.a + along * ((k + 0.5) / many), top)

func _window(i: int, out: Vector3, spot: Vector3, wide: float) -> void:
	var at: Vector3 = spot + out * city.shells[i].r
	for k in city.shells.size():
		if k != i and City.within(city.shells[k], at) > -wide - 0.35:
			return
	windows.append({at = at, out = out, wide = wide, shell = i})

func _add_hull(i: int) -> void:
	var shell := city.shells[i]
	var ball := CapsuleMesh.new()
	ball.radius = shell.r
	ball.height = shell.r * 2 + shell.a.distance_to(shell.b)
	ball.radial_segments = 64 if shell.r > 5 else 32
	ball.rings = 16 if shell.r > 5 else 5
	var hull := MeshInstance3D.new()
	hull.mesh = ball
	hull.position = (shell.a + shell.b) / 2
	var along: Vector3 = shell.b - shell.a
	if along.x != 0:
		hull.rotation.z = PI / 2
	elif along.z != 0:
		hull.rotation.x = PI / 2
	hull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := ShaderMaterial.new()
	if not Paint.kept.has("hull"):
		Paint.kept.hull = Shader.new()
		Paint.kept.hull.code = HULL
	paint.shader = Paint.kept.hull
	paint.set_shader_parameter("skin", Paint.picture("plate"))
	paint.set_shader_parameter("tint", Color(0.36, 0.36, 0.5) if shell.kind == "tunnel" else [Color(0.42, 0.38, 0.6), Color(0.36, 0.44, 0.58), Color(0.5, 0.36, 0.52)][i % 3])
	var holes := []
	for each in windows:
		if each.shell == i:
			holes.append(Vector4(each.at.x, each.at.y, each.at.z, each.wide))
	assert(holes.size() <= MOST_WINDOWS)
	paint.set_shader_parameter("windows", holes.size())
	holes.resize(MOST_WINDOWS)
	paint.set_shader_parameter("window", PackedVector4Array(holes.map(func(h): return h if h != null else Vector4.ZERO)))
	var from := PackedVector4Array()
	var to := PackedVector4Array()
	for k in city.shells.size():
		if k != i and _touch(shell, city.shells[k]):
			var other := city.shells[k]
			from.append(Vector4(other.a.x, other.a.y, other.a.z, other.r))
			to.append(Vector4(other.b.x, other.b.y, other.b.z, 0))
	assert(from.size() <= MOST_NEIGHBOURS)
	paint.set_shader_parameter("others", from.size())
	from.resize(MOST_NEIGHBOURS)
	to.resize(MOST_NEIGHBOURS)
	paint.set_shader_parameter("other_a", from)
	paint.set_shader_parameter("other_b", to)
	hull.material_override = paint
	add_child(hull)

func _touch(one: Dictionary, two: Dictionary) -> bool:
	var spots := Geometry3D.get_closest_points_between_segments(one.a, one.b + Vector3(0.001, 0, 0), two.a, two.b + Vector3(0, 0, 0.001))
	return spots[0].distance_to(spots[1]) < one.r + two.r

static func _facing(at: Vector3, out: Vector3, size: float) -> Transform3D:
	var side := out.cross(Vector3.FORWARD if absf(out.z) < 0.9 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(side, out, side.cross(out)) * Basis.from_scale(Vector3.ONE * size), at)

func _ring(thick: float, wide := 1.0) -> TorusMesh:
	var ring := TorusMesh.new()
	ring.inner_radius = wide - thick
	ring.outer_radius = wide + thick
	ring.rings = 28
	ring.ring_segments = 6
	return ring

func _copies(mesh: Mesh, paint: Material, spots: Array) -> void:
	if spots.is_empty():
		return
	var many := MultiMeshInstance3D.new()
	many.multimesh = MultiMesh.new()
	many.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	many.multimesh.mesh = mesh
	many.multimesh.instance_count = spots.size()
	many.material_override = paint
	many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in spots.size():
		many.multimesh.set_instance_transform(i, spots[i])
	add_child(many)

func _steel() -> StandardMaterial3D:
	if not Paint.kept.has("capsule_steel"):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(0.24, 0.23, 0.34)
		paint.metallic = 0.6
		paint.roughness = 0.35
		Paint.kept.capsule_steel = paint
	return Paint.kept.capsule_steel

func _add_rings() -> void:
	var rims := []
	var panes := []
	var lit := [[], [], []]
	for each in windows:
		# A window is flat, so it lies a little inside the round hull.
		var flat: float = each.wide * each.wide / (2 * city.shells[each.shell].r)
		var at: Vector3 = each.at - each.out * flat
		rims.append(_facing(at, each.out, each.wide))
		panes.append(_facing(at, each.out, each.wide * 0.98))
		if city.shells[each.shell].kind == "hall":
			lit[each.shell % 3].append(_facing(at - each.out * 0.06 * each.wide, each.out, each.wide * 0.87))
	_copies(_ring(0.12), _steel(), rims)
	for i in 3:
		_copies(_ring(0.018), Paint.glow(palette.neon[i], 0.12 if dark else 2.6), lit[i])
	var disc := CylinderMesh.new()
	disc.top_radius = 1
	disc.bottom_radius = 1
	disc.height = 0.004
	disc.radial_segments = 28
	disc.rings = 0
	var glass := ShaderMaterial.new()
	glass.shader = Shader.new()
	glass.shader.code = PANE
	_copies(disc, glass, panes)

## Where a tunnel opens into a hall: a heavy ring, and a line of light.
func _add_mouths() -> void:
	var rims := []
	var lit := []
	for mouth in mouths():
		rims.append(_facing(mouth.at, mouth.out, mouth.r))
		lit.append(_facing(mouth.at - mouth.out * 0.3, mouth.out, mouth.r * 0.985))
	_copies(_ring(0.09), _steel(), rims)
	_copies(_ring(0.010), Paint.glow(palette.neon[1], 0.12 if dark else 2.2), lit)

## {at, out: the way into the tunnel, r, hall, tunnel}
func mouths() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for i in city.shells.size():
		var tunnel := city.shells[i]
		if tunnel.kind != "tunnel":
			continue
		var way: Vector3 = (tunnel.b - tunnel.a).normalized()
		for k in city.shells.size():
			var hall := city.shells[k]
			if hall.kind != "hall" or not _touch(tunnel, hall):
				continue
			var first := City.within(hall, tunnel.a) > City.within(hall, tunnel.b)
			var from: Vector3 = tunnel.a if first else tunnel.b
			var out := way if first else -way
			var gone := 0.0
			# The ring sits where the wall of the hall meets the side of the tunnel.
			var side: Vector3 = way.cross(Vector3.UP) * tunnel.r
			while City.within(hall, from + out * gone + side) > 0 and gone < 12:
				gone += 0.05
			found.append({at = from + out * gone, out = out, r = tunnel.r, hall = k, tunnel = i})
	return found

## Beams around the hulls where the floors rest on them. They also hide the ends of the tiles.
func _add_belts() -> void:
	var steel := Sheet.new()
	for shell in city.shells:
		if shell.name == "drain":
			continue
		var heights := [-0.16]
		if shell.kind == "hall" and shell.r > 8 and shell.name != "THE SINK":
			heights.append(City.UP - 0.15)
		for y: float in heights:
			var across := sqrt(shell.r * shell.r - pow(y - shell.a.y, 2)) + 0.02
			var along: Vector3 = shell.b - shell.a
			var way := along.normalized() if along else Vector3.RIGHT
			var path := []
			for k in 25:
				path.append(shell.b + way.rotated(Vector3.UP, PI / 2 - PI * k / 24) * across)
			for k in 25:
				path.append(shell.a + way.rotated(Vector3.UP, -PI / 2 - PI * k / 24) * across)
			for k in path.size():
				var from: Vector3 = path[k]
				var to: Vector3 = path[(k + 1) % path.size()]
				from.y = y
				to.y = y
				var middle := (from + to) / 2
				var clear := city.shells.all(func(other): return other == shell or City.within(other, middle + Vector3.UP * 1.2) < -0.2)
				# Only where there is a floor behind it.
				var inner: Vector3 = middle.lerp(Vector3(clampf(middle.x, minf(shell.a.x, shell.b.x), maxf(shell.a.x, shell.b.x)), y, clampf(middle.z, minf(shell.a.z, shell.b.z), maxf(shell.a.z, shell.b.z))), 0.9 / across)
				var held := absf(city.top_under(inner + Vector3.UP * 0.25) - (y + 0.15)) < 0.1
				if clear and held and from.distance_to(to) > 0.01:
					# Long sides get a post now and then.
					steel.rope(from, to, 0.62, Color(0.5, 0.5, 0.62))
	steel.show(self, Paint.surface("metal", Color.WHITE, Color.WHITE), false)

## The balls lie in the sand. The tunnels hang between them on legs.
func _add_legs() -> void:
	var steel := Sheet.new()
	var lamps := Sheet.new()
	for shell in city.shells:
		if shell.kind == "hall":
			for x in ([shell.a, shell.b] if shell.a != shell.b else [shell.a]):
				var top: Vector3 = x + Vector3.UP * (shell.r + 0.1)
				steel.box(top + Vector3.UP * 0.6, Vector3(0.14, 1.4, 0.14), Color(0.5, 0.5, 0.62))
				lamps.box(top + Vector3.UP * 1.4, Vector3(0.35, 0.35, 0.35), Color.WHITE)
			continue
		var long: float = shell.a.distance_to(shell.b)
		for k in int(long / 4.5) + 1:
			var at: Vector3 = shell.a.lerp(shell.b, (k + 0.5) / (int(long / 4.5) + 1))
			steel.box(at + Vector3.DOWN * (shell.r + 3), Vector3(0.7, 6.4, 0.7), Color(0.35, 0.35, 0.45))
	steel.show(self, Paint.surface("metal", Color.WHITE, Color.WHITE), false)
	lamps.show(self, Paint.glow(palette.neon[0], 4.0), false)
