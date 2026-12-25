class_name Street
extends Node3D
## What makes a hall a street: screens with adverts on the hull, tubes of light around it, arrows on the floor
## that lead to the ways out, and steam. Nobody can walk into any of it.

const ADS := ["DRINK BRINE", "NEW LUNGS, OLD PRICES", "TEETH ON CREDIT", "SLEEP FASTER", "THE FISH KNOW", "HAPPY IS A CHIP", "EEL OR NO EEL", "RENT YOUR SHADOW", "BUY MORE AIR", "SMILE, WE COUNT", "OBEY THE TIDE", "YOUR MOTHER CALLED"]
## A screen of 48 by 24 lamps. picture: fish, an eye, the sun over the sea, prices, falling signs.
const SCREEN := "
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec4 colour : source_color;
uniform vec4 other : source_color;
uniform int picture = 0;
uniform float start = 0.0;
float chance(vec2 at) { return fract(sin(dot(at, vec2(127.1, 311.7))) * 43758.5); }
void fragment() {
	vec2 grid = vec2(48.0, 24.0);
	float time = TIME + start;
	vec2 dot_at = floor(UV * grid);
	// Now and then the picture tears.
	float torn = step(0.965, chance(vec2(floor(time * 7.0), 3.0)));
	dot_at.x = mod(dot_at.x + torn * floor(chance(vec2(floor(dot_at.y / 3.0), floor(time * 7.0))) * 14.0 - 7.0), grid.x);
	vec2 at = (dot_at + 0.5) / grid;
	vec2 wide = vec2((at.x - 0.5) * 2.0, at.y - 0.38);
	float one = 0.0;
	float two = 0.0;
	if (picture == 0) {
		for (int i = 0; i < 3; i++) {
			float k = float(i);
			float way = i == 1 ? -1.0 : 1.0;
			vec2 fish = vec2(fract(time * (0.09 + 0.03 * k) + k * 0.37) * 3.0 - 1.5, 0.2 * k - 0.16 + 0.03 * sin(time * 2.0 + k));
			vec2 gap = (wide - vec2(fish.x * way, fish.y)) * vec2(way, 1.0);
			float body = step(length(gap * vec2(1.0, 2.2)), 0.17);
			float tail = step(abs(gap.y), (-gap.x - 0.13) * 0.7) * step(-0.26 - 0.02 * sin(time * 9.0), gap.x);
			float eye = step(length(gap - vec2(0.09, -0.015)), 0.025);
			if (i == 1) { two = max(two, max(body, tail) - eye); } else { one = max(one, max(body, tail) - eye); }
		}
	} else if (picture == 1) {
		float shut = step(0.94, fract(time * 0.23));
		float lid = step(abs(wide.y), (0.30 - 0.32 * wide.x * wide.x) * (shut > 0.5 ? 0.08 : 1.0));
		vec2 look = wide - vec2(0.3 * sin(floor(time * 0.7) * 2.3), 0.02);
		float iris = step(length(look), 0.23);
		one = lid * (1.0 - iris);
		two = lid * iris * step(0.09, length(look));
	} else if (picture == 2) {
		vec2 sun = wide - vec2(0.0, 0.02);
		float low = step(0.0, sun.y) * step(fract(sun.y * 16.0 - time * 0.4), 0.3 + sun.y);
		one = step(length(sun), 0.30) * (1.0 - low);
		two = step(0.22, wide.y) * step(0.6, fract(pow(max(wide.y, 0.0), 0.6) * 11.0 + sin(wide.x * 5.0 + time) * 0.2));
	} else if (picture == 3) {
		float bar = floor(at.x * 12.0);
		float high = 0.12 + 0.5 * chance(vec2(bar, floor(time * 0.8))) * (0.4 + at.x);
		one = step(0.62 - high, at.y) * step(at.y, 0.62) * step(0.25, fract(at.x * 12.0));
		two = step(abs(at.y - 0.5 + at.x * 0.4 - 0.05 * sin(at.x * 20.0 + floor(time * 2.0))), 0.03);
	} else {
		float row = floor(dot_at.x / 4.0);
		float head = fract(time * (0.18 + 0.2 * chance(vec2(row, 1.0))) + chance(vec2(row, 2.0)));
		float behind = fract(head - at.y);
		float sign = step(0.45, chance(dot_at + floor(time * 3.0 + row))) * step(0.5, mod(dot_at.x, 4.0));
		one = sign * (1.0 - smoothstep(0.0, 0.6, behind));
		two = step(behind, 0.05) * sign;
	}
	vec3 light = colour.rgb * one * 1.5 + other.rgb * two * 1.7;
	// The words stand on black.
	light *= at.y > 0.74 ? 0.12 : 1.0;
	light += colour.rgb * (0.05 + 0.05 * at.y);
	light *= 0.85 + 0.15 * step(0.5, fract(at.y * 6.0 + time * 0.6));
	// Dark lines between the lamps. From far away they would only shimmer.
	vec2 edge = abs(fract(UV * grid) - 0.5);
	float lamp = step(max(edge.x, edge.y), 0.4);
	light *= mix(1.0, 0.3 + 0.95 * lamp, clamp(1.4 - fwidth(UV.x * grid.x) * 2.0, 0.0, 1.0));
	ALBEDO = light;
}"
## The arrows light up one after the other. How late each one is stands in the alpha of its colour.
const ARROW := "
shader_type spatial;
render_mode unshaded, shadows_disabled;
void fragment() {
	float beat = fract(TIME * 0.7 - COLOR.a);
	ALBEDO = COLOR.rgb * (0.22 + 1.5 * smoothstep(0.75, 1.0, beat));
}"

var view: CityView
var city: City
## Every screen: {at, out, wide}
var screens: Array[Dictionary] = []
var steams: Array[GPUParticles3D] = []

func build(from: CityView) -> void:
	view = from
	city = from.city
	_add_tubes()
	_add_arrows()
	if not view.dark:
		for shell in city.shells:
			if shell.kind == "hall":
				_add_screens(shell)
	_add_steam()

# --- Screens.

func _add_screens(shell: Dictionary) -> void:
	for each in _round_places(shell) if not shell.has("half") else _flat_places(shell):
		_screen(each.at, each.out, each.wide)

## Whether a hall has enough screens, or one that is too near. This is asked first: finding out whether one fits is slow.
func _enough(found: Array, at: Vector3) -> bool:
	return found.size() >= 4 or found.any(func(one): return one.at.distance_to(at) < 8.5)

## Leaning inwards along a round hull, between the rows of its windows.
func _round_places(shell: Dictionary) -> Array:
	var found := []
	if shell.r < 9:
		return found
	var along: Vector3 = shell.b - shell.a
	for wide: float in [6.6, 5.0, 3.8]:
		for high: float in [8.7, 8.2, 9.2, 3.4]:
			if high > shell.r * 0.8:
				continue
			for i in 24:
				var way := Vector3.RIGHT.rotated(Vector3.UP, (i * 5 % 24) * TAU / 24)
				var axis: Vector3 = shell.a + along * (0.5 + 0.5 * signf(way.dot(along)) * float(i % 3 != 0))
				var out: Vector3 = (way * sqrt(shell.r * shell.r - high * high) + Vector3.UP * high) / shell.r
				var half := Vector2(wide, wide / 2).length() / 2
				var at: Vector3 = axis + out * (shell.r - half * half / (2 * shell.r) - 0.16)
				if _enough(found, at) or view.capsules.windows.any(func(one): return one.at.distance_to(at) < one.wide * 1.12 + half * 0.9):
					continue
				if _clear(at, -out, wide, shell):
					found.append({at = at, out = -out, wide = wide})
	return found

## On the straight walls of a square hall.
func _flat_places(shell: Dictionary) -> Array:
	var found := []
	for wide: float in [6.6, 5.0, 3.8]:
		for high: float in [8.4, 7.9, 3.6, 4.2]:
			if shell.a.y + shell.half.y < high + wide / 4 + 0.4:
				continue
			for i in 20:
				var out: Vector3 = [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD][i % 4]
				var side := out.cross(Vector3.UP)
				var from: Vector3 = Vector3(shell.a.x, high, shell.a.z) + side * absf(side.dot(shell.half)) * [0.0, 0.45, -0.45, 0.75, -0.75][i / 4]
				if not city.airy(from, 0.5):
					continue
				var hit := city.ray(from, out, 40)
				var at: Vector3 = from + out * (hit.distance - 0.12)
				if _enough(found, at):
					continue
				var even := [-1, 0, 1].all(func(k): return [-1, 1].all(func(j): return absf(city.ray(at + side * wide / 2 * k + Vector3.UP * wide / 4 * j - out * 2, out, 9).distance - 2.12) < 0.05))
				if hit.distance > 3 and even and _clear(at, -out, wide, shell):
					found.append({at = at, out = -out, wide = wide})
	return found

## Whether a screen fits here: in the air, not over a way out, and with room in front of it.
func _clear(at: Vector3, out: Vector3, wide: float, shell: Dictionary) -> bool:
	var side := Vector3.UP.cross(out).normalized()
	var up := out.cross(side)
	for x in [-0.5, -0.25, 0.0, 0.25, 0.5]:
		for y in [-0.25, 0.0, 0.25]:
			var spot: Vector3 = at + side * x * wide + up * y * wide
			if not city.airy(spot, 0.03) or not city.airy(spot + out * 0.4, 0.03) or spot.y - city.top_under(spot + out * 0.6) < 2.4:
				return false
			if city.shells.any(func(other): return not is_same(other, shell) and City.within(other, spot) > -0.5):
				return false
	return city.ray(at + out * 0.3, out, 6).distance > 5.5 and not _covers(Transform3D(Basis(side, up, out), at), Vector2(wide, wide / 2) / 2)

## Whether a flat thing here hangs in front of words, or behind them.
func _covers(place: Transform3D, half: Vector2) -> bool:
	var back := place.affine_inverse()
	for each in view.get_children():
		if each is Label3D and place.basis.z.dot(each.basis.z) > 0.6:
			var gap: Vector3 = back * each.position
			var size: float = each.get_meta("size")
			if absf(gap.z) < 2.8 and absf(gap.y) < half.y + 40 * size + 0.15 and absf(gap.x) < half.x + each.get_meta("letters") * 19 * size + 0.15:
				return true
	return false

func _screen(at: Vector3, out: Vector3, wide: float) -> void:
	var neon: Array = view.palette.neon
	var number := screens.size()
	var colour: Color = neon[(number + number / 3) % neon.size()]
	var second: Color = neon[(number + number / 3 + 1) % neon.size()]
	var side := Vector3.UP.cross(out).normalized()
	var stand := Node3D.new()
	stand.transform = Transform3D(Basis(side, out.cross(side), out), at)
	add_child(stand)
	var tall := wide / 2
	var frame := Sheet.new()
	frame.box(Vector3(0, 0, -0.03), Vector3(wide + 0.24, tall + 0.24, 0.1), Color(0.12, 0.11, 0.18))
	frame.show(stand, Paint.surface("metal", Color.WHITE, Color.WHITE), false)
	var glass := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(wide, tall)
	glass.mesh = quad
	glass.position.z = 0.03
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not Paint.kept.has("screen"):
		Paint.kept.screen = Shader.new()
		Paint.kept.screen.code = SCREEN
	var paint := ShaderMaterial.new()
	paint.shader = Paint.kept.screen
	paint.set_shader_parameter("colour", colour)
	paint.set_shader_parameter("other", second)
	paint.set_shader_parameter("picture", (number + view.run.breach.number) % 5)
	paint.set_shader_parameter("start", number * 7.3)
	glass.material_override = paint
	stand.add_child(glass)
	var line: String = ADS[(number * 5 + view.run.breach.number) % ADS.size()]
	var label := view.words(Lang.t(line), Vector3(0, -tall * 0.37, 0.06), 0, view.bright_of(Color(1, 0.9, 1)), minf(0.011, wide * 0.92 / (Lang.t(line).length() * 38)), line, stand)
	label.outline_size = 14
	label.outline_modulate = Color(0.02, 0.0, 0.05)
	view.lamp(at + out * 1.6 - Vector3.UP * 0.4, colour, 9, 1.7)
	screens.append({at = at, out = out, wide = wide, stand = stand})

# --- Light.

## Short tubes around the round halls, over the lowest row of windows.
func _add_tubes() -> void:
	var steel := Sheet.new()
	var lit := {}
	for i in city.shells.size():
		var shell := city.shells[i]
		if shell.kind != "hall" or shell.has("half") or shell.r < 6:
			continue
		var y := 3.3 if shell.r >= 8 else 2.55
		var across: float = sqrt(shell.r * shell.r - y * y) - 0.14
		var along: Vector3 = shell.b - shell.a
		var way := along.normalized() if along else Vector3.RIGHT
		var path: Array[Vector3] = []
		for k in 33:
			path.append(shell.b + way.rotated(Vector3.UP, PI / 2 - PI * k / 32) * across + Vector3.UP * y)
		for k in 33:
			path.append(shell.a + way.rotated(Vector3.UP, -PI / 2 - PI * k / 32) * across + Vector3.UP * y)
		var which: int = shell.hall % view.palette.neon.size()
		if not lit.has(which):
			lit[which] = Sheet.new()
		var gone := 0.0
		for k in path.size():
			var from := path[k]
			var to := path[(k + 1) % path.size()]
			var pieces := maxi(1, roundi(from.distance_to(to) / 0.6))
			for piece in pieces:
				var a := from.lerp(to, float(piece) / pieces)
				var b := from.lerp(to, float(piece + 1) / pieces)
				if a.distance_to(b) < 0.02:
					continue
				var free := [a, (a + b) / 2, b].all(func(spot: Vector3): return city.airy(spot, 0.05) and not city.shells.any(func(other): return not is_same(other, shell) and City.within(other, spot) > -0.35))
				if free:
					steel.rope(a, b, 0.12, Color(0.3, 0.3, 0.4))
					# Four metres of light, one of dark.
					if fposmod(gone, 5.0) < 4.0:
						var inwards: Vector3 = ((shell.a + along * clampf(0.5 if along == Vector3.ZERO else (a - shell.a).dot(along) / along.length_squared(), 0, 1)) + Vector3.UP * y - (a + b) / 2).normalized() * 0.07
						lit[which].rope(a + inwards, b + inwards, 0.06, Color.WHITE)
				gone += a.distance_to(b)
	steel.show(self, Paint.surface("metal", Color.WHITE, Color.WHITE), false, "Rails")
	for which in lit:
		lit[which].show(self, Paint.glow(view.palette.neon[which], 0.12 if view.dark else 3.0), false, "Lines%d" % which)

## Three arrows before every way out, in the colour of the hall behind it.
func _add_arrows() -> void:
	var made := Sheet.new()
	for tunnel in city.tunnels:
		for mouth in tunnel.mouths:
			var out := Vector3(mouth.out.x, 0, mouth.out.y)
			var side := out.cross(Vector3.UP)
			var colour: Color = view.palette.neon[mouth.other % view.palette.neon.size()]
			for i in 3:
				var tip: Vector3 = mouth.at - out * (1.0 + 0.75 * (2 - i))
				var spots := [tip, tip - out * 0.5 + side * 0.55, tip - out * 0.8 + side * 0.55, tip - out * 0.3, tip - out * 0.5 - side * 0.55, tip - out * 0.8 - side * 0.55]
				if not spots.all(func(spot: Vector3): return absf(city.top_under(spot + Vector3.UP * 0.5) - mouth.at.y) < 0.01 and city.airy(spot + Vector3.UP * 0.3, 0.1)):
					continue
				var late := Color(colour, i / 6.0)
				for way in 2:
					var arm := [spots[0], spots[1 + way * 3], spots[2 + way * 3], spots[3]].map(func(spot: Vector3): return spot + Vector3.UP * 0.018)
					made.quad(arm[0], arm[1], arm[2], arm[3], Vector3.UP, late)
	if not Paint.kept.has("arrow"):
		var paint := ShaderMaterial.new()
		paint.shader = Shader.new()
		paint.shader.code = ARROW
		Paint.kept.arrow = paint
	made.show(self, Paint.kept.arrow, false, "FrameLines")

# --- Steam.

## It comes out of the floor next to walls, in a few places of the market.
func _add_steam() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 5 + view.run.breach.number
	var grates := Sheet.new()
	for tries in 400:
		if steams.size() >= 7:
			break
		var at: Vector3 = city.nodes[luck.randi() % city.count()]
		if at.y < -0.1 or steams.any(func(one): return one.position.distance_to(at) < 16) or city.dock.distance_to(at) < 8:
			continue
		if not range(9).all(func(k): return absf(city.top_under(at + Vector3((k % 3 - 1) * 0.45, 0.5, (k / 3 - 1) * 0.45)) - at.y) < 0.01):
			continue
		if not range(4).any(func(k): return city.ray(at + Vector3.UP, Vector3.RIGHT.rotated(Vector3.UP, k * PI / 2), 2).distance < 1.3) or city.ray(at + Vector3.UP, Vector3.UP, 5).distance < 3.5:
			continue
		for k in 5:
			grates.box(at + Vector3(0, 0.012, (k - 2) * 0.15), Vector3(0.72, 0.024, 0.07), Color(0.45, 0.45, 0.55))
		_steam(at, view.palette.neon[luck.randi() % view.palette.neon.size()])
	grates.show(self, Paint.surface("metal", Color.WHITE, Color.WHITE), false, "Plates")
	on_video()

func _steam(at: Vector3, colour: Color) -> void:
	var puffs := GPUParticles3D.new()
	puffs.amount = 14
	puffs.lifetime = 3.2
	puffs.preprocess = 3
	puffs.visibility_aabb = AABB(Vector3(-2, -1.5, -2), Vector3(4, 6, 4))
	var rise := ParticleProcessMaterial.new()
	rise.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	rise.emission_box_extents = Vector3(0.3, 0.02, 0.3)
	rise.emission_shape_offset = Vector3(0, -1, 0)
	rise.direction = Vector3.UP
	rise.spread = 9
	rise.initial_velocity_min = 0.7
	rise.initial_velocity_max = 1.2
	rise.gravity = Vector3(0.05, 0.06, 0.02)
	rise.angle_min = 0
	rise.angle_max = 360
	var size := CurveTexture.new()
	size.curve = Curve.new()
	size.curve.max_value = 3
	size.curve.add_point(Vector2(0, 0.35))
	size.curve.add_point(Vector2(1, 2.1))
	rise.scale_curve = size
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = [0.0, 0.2, 1.0]
	fade.gradient.colors = [Color(1, 1, 1, 0), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0)]
	rise.color_ramp = fade
	puffs.process_material = rise
	var quad := QuadMesh.new()
	quad.size = Vector2(0.8, 0.8)
	quad.material = _puff(colour.lerp(Color(0.6, 0.55, 0.75), 0.55))
	puffs.draw_pass_1 = quad
	puffs.position = at + Vector3.UP
	puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(puffs)
	steams.append(puffs)
	view.ghosts.append(puffs)

static func _puff(colour: Color) -> StandardMaterial3D:
	var key := "puff_" + colour.to_html()
	if not Paint.kept.has(key):
		if not Paint.kept.has("puff"):
			# A cloud of 16 by 16 dots.
			var noise := FastNoiseLite.new()
			noise.frequency = 0.16
			var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
			for y in 16:
				for x in 16:
					var far := Vector2(x - 7.5, y - 7.5).length() / 8
					image.set_pixel(x, y, Color(1, 1, 1, snappedf(clampf((1 - far) * 1.5 + noise.get_noise_2d(x, y) * 0.7, 0, 1), 0.25)))
			Paint.kept.puff = ImageTexture.create_from_image(image)
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		paint.vertex_color_use_as_albedo = true
		paint.albedo_texture = Paint.kept.puff
		paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		paint.albedo_color = colour
		paint.proximity_fade_enabled = true
		paint.proximity_fade_distance = 0.4
		paint.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		paint.distance_fade_min_distance = 0.6
		paint.distance_fade_max_distance = 2.2
		Paint.kept[key] = paint
	return Paint.kept[key]

## Steam is for computers that have some power left.
func on_video() -> void:
	for each in steams:
		each.emitting = Video.now.detail != "low"
