class_name Capsules
extends Node3D
## The hulls of the market: round metal with round windows, exactly where City says the glass is.

const MOST_WINDOWS := 110
const MOST_NEIGHBOURS := 16
## A hull lets you through where another one joins it, and has holes for its windows.
const HULL := "
shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
uniform sampler2D skin : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec4 tint : source_color;
uniform int windows = 0;
uniform vec4 window[110];
uniform int others = 0;
uniform vec4 other_a[16];
uniform vec4 other_b[16];
varying vec3 world;
varying vec3 out_way;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	for (int i = 0; i < others; i++) {
		if (other_a[i].w < 0.0) {
			vec3 gap = abs(world - other_a[i].xyz) - other_b[i].xyz;
			if (max(gap.x, max(gap.y, gap.z)) < -0.01) { discard; }
			continue;
		}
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
## The water behind it hides what is far away.
const PANE := "
shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, specular_schlick_ggx;
" + Sea.MURK + "
// The market's own water, which is drawn before the panes. One that lies on its other side must not cover it.
uniform float level = -1000.0;
varying vec3 spot;
varying float height;
void vertex() {
	spot = VERTEX;
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	// Two short glints near the edge, and nothing over the view.
	float far = length(spot.xz);
	float turn = atan(spot.z, spot.x);
	float shine = step(abs(far - 0.76), 0.022) * (step(abs(turn - 0.8), 0.42) + step(abs(turn - 1.42), 0.07));
	float rim = smoothstep(0.8, 1.0, far);
	float murk = murk_to(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX);
	float glass = 0.03 + shine * 0.25 + rim * 0.10;
	float all = 1.0 - (1.0 - murk) * (1.0 - glass);
	ALBEDO = vec3(0.55, 0.9, 1.0) * glass / all;
	EMISSION = (vec3(0.25, 0.6, 0.8) * (shine * 0.55 + rim * 0.08) * glass + murk_colour(VERTEX, INV_VIEW_MATRIX) * murk * (1.0 - glass)) / all;
	ROUGHNESS = 0.06;
	SPECULAR = 0.5 * glass / all;
	ALPHA = (height < level) == (CAMERA_POSITION_WORLD.y < level) ? all : 0.0;
}"

var city: City
var palette: Dictionary
var dark := false
## Every round window: {at, out, wide, shell}
var windows: Array[Dictionary] = []
var glass: ShaderMaterial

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
	_add_ribs()
	_add_legs()

## A hull as the shaders know it: a capsule from a to b with its radius, or a box with -1 and half its size.
static func first(shell: Dictionary) -> Vector4:
	return Vector4(shell.a.x, shell.a.y, shell.a.z, -1.0 if shell.has("half") else shell.r)

static func second(shell: Dictionary) -> Vector4:
	var to: Vector3 = shell.half if shell.has("half") else shell.b
	return Vector4(to.x, to.y, to.z, 0)

static func bounds(shell: Dictionary) -> AABB:
	var out: Vector3 = shell.half if shell.has("half") else Vector3.ONE * shell.r
	return AABB(shell.a - out, out * 2).merge(AABB(shell.b - out, out * 2))

## Rows of windows: height above the middle, radius, and the least room between two of them.
func _rows(shell: Dictionary) -> Array:
	if shell.has("half"):
		return []
	if shell.kind == "tunnel":
		if shell.r > 5:
			return [[0.9, 1.3, 0.4], [3.9, 1.2, 0.3]]
		return [[0.3, 1.15, 0.25], [2.25, 0.72, 0.25]] if shell.glass else [[0.6, 1.0, 0.7]]
	var rows := []
	if shell.r < 6:
		return [[0.8, 1.05, 0.8]]
	if shell.r < 8:
		return [[0.8, 1.15, 0.9], [4.2, 1.1, 0.8]]
	if shell.glass:
		# Above the galleries there is more glass than metal.
		var next: float = asin(6.1 / shell.r) + 4.6 / shell.r + 0.03
		rows = [[1.25, 1.5, 0.3], [6.1, 2.3, 0.22], [shell.r * sin(next), 2.3, 0.22]]
	else:
		rows = [[1.0, 1.3, 1.1], [5.6, 1.45, 0.9], [shell.r * 0.87, 1.4, 0.8]]
	if shell.get("deep", false):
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
	if not shell.has("half"):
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
	if shell.has("half"):
		var block := BoxMesh.new()
		block.size = shell.half * 2
		hull.mesh = block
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
			from.append(first(other))
			to.append(second(other))
	assert(from.size() <= MOST_NEIGHBOURS)
	paint.set_shader_parameter("others", from.size())
	from.resize(MOST_NEIGHBOURS)
	to.resize(MOST_NEIGHBOURS)
	paint.set_shader_parameter("other_a", from)
	paint.set_shader_parameter("other_b", to)
	hull.material_override = paint
	add_child(hull)

func _touch(one: Dictionary, two: Dictionary) -> bool:
	if one.has("half") or two.has("half"):
		return bounds(one).intersects(bounds(two))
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
	glass = Sea.pane(PANE, palette.water * 1.15, Sea.THICK)
	_copies(disc, glass, panes)

## Where a tunnel opens into a hall: a heavy ring or a frame, and a line of light.
func _add_mouths() -> void:
	var rims := []
	var lit := []
	var frames := Sheet.new()
	var lines := Sheet.new()
	for tunnel in city.tunnels:
		var shell: Dictionary = city.shells[tunnel.shell]
		for mouth in tunnel.mouths:
			var out := Vector3(mouth.out.x, 0, mouth.out.y)
			var side := out.cross(Vector3.UP)
			var at: Vector3 = mouth.at
			if not shell.has("half") and not mouth.flat:
				# The ring sits where the round wall of the hall meets the side of the tunnel.
				at += Vector3.UP * 1.4
				var hall: Array = city.shells.filter(func(each): return each.get("hall", -1) == mouth.hall)
				while hall.any(func(each): return City.within(each, at + side * shell.r) > 0):
					at += out * 0.05
				rims.append(_facing(at, out, shell.r))
				lit.append(_facing(at - out * 0.3, out, shell.r * 0.985))
	# Square: two posts and a beam, on the inner side of the wall.
	for gate in city.gates():
		var at: Vector3 = gate.at
		# Where the hall is round, only as much of it as there is hull around it.
		for way in [-1, 1]:
			var post: Vector3 = at + gate.side * way * (gate.half + 0.12)
			for part in city.parts(post, post + Vector3.UP * gate.high, 0.05):
				frames.box((part[0] + part[1]) / 2, Vector3(0.3, part[0].distance_to(part[1]), 0.3), Color(0.5, 0.5, 0.62))
			var line: Vector3 = at + gate.side * way * (gate.half - 0.05) - gate.out * 0.12
			for part in city.parts(line, line + Vector3.UP * gate.high, 0.05):
				lines.box((part[0] + part[1]) / 2, Vector3(0.05, part[0].distance_to(part[1]), 0.05), Color.WHITE)
		var above: Vector3 = at + Vector3.UP * (gate.high + 0.1)
		for part in city.parts(above - gate.side * (gate.half + 0.25), above + gate.side * (gate.half + 0.25), 0.05):
			frames.box((part[0] + part[1]) / 2, gate.side.abs() * part[0].distance_to(part[1]) + gate.out.abs() * 0.3 + Vector3.UP * 0.3, Color(0.5, 0.5, 0.62))
		above = at + Vector3.UP * (gate.high - 0.07) - gate.out * 0.12
		for part in city.parts(above - gate.side * gate.half, above + gate.side * gate.half, 0.05):
			lines.box((part[0] + part[1]) / 2, gate.side.abs() * part[0].distance_to(part[1]) + gate.out.abs() * 0.05 + Vector3.UP * 0.05, Color.WHITE)
	_copies(_ring(0.09), _steel(), rims)
	var light := Paint.glow(palette.neon[1], 0.12 if dark else 2.2)
	_copies(_ring(0.010), light, lit)
	frames.show(self, Paint.surface("metal", Color.WHITE, Color.WHITE), false, "Frames")
	lines.show(self, light, false, "FrameLines")

## How far under the floor the middle of such a beam lies: only a low sill shows above it.
const SILL := 0.27

## Beams around the hulls where the floors rest on them. They also hide the ends of the tiles.
func _add_belts() -> void:
	var steel := Sheet.new()
	for shell in city.shells:
		if shell.has("half"):
			continue
		var heights := [shell.low - SILL]
		if shell.kind == "hall" and shell.r > 9:
			heights.append(City.UP - SILL)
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
				# In short pieces, so that a long side ends where it comes into a hall.
				var pieces := maxi(1, roundi(from.distance_to(to) / 0.5))
				for piece in pieces:
					_belt(steel, shell, from.lerp(to, float(piece) / pieces), from.lerp(to, float(piece + 1) / pieces), across)
	steel.show(self, Paint.surface("metal", Color.WHITE, Color.WHITE), false, "Belts")

func _belt(steel: Sheet, shell: Dictionary, from: Vector3, to: Vector3, across: float) -> void:
	var y := from.y
	var middle := (from + to) / 2
	for other in city.shells:
		if other != shell and City.within(other, middle + Vector3.UP * 1.2) > -0.2:
			return
	# Only where there is a floor behind it.
	var inner := middle.lerp(Vector3(clampf(middle.x, minf(shell.a.x, shell.b.x), maxf(shell.a.x, shell.b.x)), y, clampf(middle.z, minf(shell.a.z, shell.b.z), maxf(shell.a.z, shell.b.z))), 0.9 / across)
	if absf(city.top_under(inner + Vector3.UP * 0.36) - (y + SILL)) < 0.12 and from.distance_to(to) > 0.01:
		steel.rope(from, to, 0.62, Color(0.5, 0.5, 0.62))

## The square halls from outside: ribs, bands, corner posts and rows of small lit windows, so that they do not look like bare rock.
func _add_ribs() -> void:
	var steel := Sheet.new()
	var lights := [Sheet.new(), Sheet.new(), Sheet.new()]
	for i in city.shells.size():
		var shell := city.shells[i]
		if not shell.has("half"):
			continue
		var low: float = maxf(-9.0, shell.a.y - shell.half.y)
		var high: float = shell.a.y + shell.half.y
		var hall: bool = shell.kind == "hall"
		for out: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			var side := out.cross(Vector3.UP)
			var wide: float = absf(side.dot(shell.half))
			var face: Vector3 = Vector3(shell.a.x, 0, shell.a.z) + out * absf(out.dot(shell.half))
			var many := maxi(2, roundi(wide * 2 / 3.2))
			for k in many + 1:
				var at := face + side * (-wide + wide * 2 * k / many) + out * 0.12
				_rib(steel, i, at + Vector3.UP * low, at + Vector3.UP * high, 0.5 if k in [0, many] else 0.3)
				if k == many or not hall:
					continue
				for y in range(3, int(high) - 1, 4):
					if (k * 7 + y * 3 + i) % 5 > 2:
						continue
					var pane := at + side * wide / many + Vector3.UP * y - out * 0.06
					if _outside(i, pane + out * 0.3, 0.8):
						steel.box(pane, side.abs() * 1.5 + out.abs() * 0.1 + Vector3.UP * 0.66, Color(0.3, 0.3, 0.4))
						lights[(k + i) % 3].box(pane + out * 0.04, side.abs() * 1.26 + out.abs() * 0.1 + Vector3.UP * 0.42, Color.WHITE)
			for y: float in ([high - 0.25, City.UP - 0.2, -0.3] if hall else [high - 0.2, low + 0.2]):
				if y < high:
					_rib(steel, i, face - side * wide + out * 0.1 + Vector3.UP * y, face + side * wide + out * 0.1 + Vector3.UP * y, 0.36)
	steel.show(self, Paint.surface("metal", Color.WHITE, Color.WHITE), false, "Ribs")
	for i in 3:
		lights[i].show(self, Paint.glow(palette.neon[i], 0.05 if dark else 1.1), false, "Panes%d" % i)

func _outside(i: int, at: Vector3, room: float) -> bool:
	for k in city.shells.size():
		if k != i and City.within(city.shells[k], at) > -room:
			return false
	return true

## A beam on the outside of one hull, but not where another one touches it.
func _rib(steel: Sheet, i: int, from: Vector3, to: Vector3, thick: float) -> void:
	var many := maxi(1, ceili(from.distance_to(to) / 0.25))
	var start := -1
	for k in many + 2:
		if k <= many and _outside(i, from.lerp(to, minf(1, float(k) / many)), 0.3):
			if start < 0:
				start = k
		elif start >= 0:
			if k - 1 > start:
				steel.rope(from.lerp(to, float(start) / many), from.lerp(to, float(k - 1) / many), thick, Color(0.44, 0.42, 0.56))
			start = -1

## The halls lie in the sand. The tunnels hang between them on legs.
func _add_legs() -> void:
	var steel := Sheet.new()
	var lamps := Sheet.new()
	for shell in city.shells:
		var tall: float = shell.half.y if shell.has("half") else shell.r
		if shell.kind == "hall":
			for x in ([shell.a, shell.b] if shell.a != shell.b else [shell.a]):
				var top: Vector3 = x + Vector3.UP * (tall + 0.1)
				steel.box(top + Vector3.UP * 0.6, Vector3(0.14, 1.4, 0.14), Color(0.5, 0.5, 0.62))
				lamps.box(top + Vector3.UP * 1.4, Vector3(0.35, 0.35, 0.35), Color.WHITE)
			continue
		var from: Vector3 = shell.a
		var to: Vector3 = shell.b
		if shell.has("half"):
			var along := Vector3(shell.half.x, 0, 0) if shell.half.x > shell.half.z else Vector3(0, 0, shell.half.z)
			from = shell.a - along
			to = shell.a + along
		var many := int(from.distance_to(to) / 4.5) + 1
		for k in many:
			var at := from.lerp(to, (k + 0.5) / many) - Vector3.UP * tall
			# Not where the end of it reaches into a hall.
			if city.shells.all(func(other): return other.kind == "tunnel" or City.within(other, at) < -0.6):
				var long := at.y + 9.2
				steel.box(at - Vector3.UP * (long / 2 - 0.2), Vector3(0.7, long, 0.7), Color(0.35, 0.35, 0.45))
	steel.show(self, Paint.surface("metal", Color.WHITE, Color.WHITE), false)
	lamps.show(self, Paint.glow(palette.neon[0], 4.0), false)
