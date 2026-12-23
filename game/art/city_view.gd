class_name CityView
extends Node3D
## Draws the market exactly as City describes it, so that what you see is what you touch.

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
	vec2 spot = floor(world.xz * 9.0) / 9.0;
	float wave = sin(spot.x * 1.7 + TIME * 1.1) + sin(spot.y * 2.3 - TIME * 0.9) + sin((spot.x + spot.y) * 3.1 + TIME * 1.7);
	float crest = step(2.05, wave) * step(wave, 2.22);
	ALBEDO = mix(tint.rgb, shine.rgb, crest * 0.7);
	EMISSION = shine.rgb * crest * 0.3 + tint.rgb * 0.15;
	ROUGHNESS = 0.08;
	METALLIC = 0.2;
	ALPHA = 0.68 + crest * 0.22;
}"
const FOG_NEAR := 12.0
const PALETTES := {
	"market": {neon = Night.NEON, fog = Color(0.16, 0.05, 0.24), ambient = Color(0.35, 0.3, 0.7), water = Color(0.02, 0.05, 0.13), shine = Color(0.75, 0.15, 0.95)},
	"blackwater": {neon = Night.ABYSS, fog = Color(0.02, 0.15, 0.15), ambient = Color(0.2, 0.5, 0.55), water = Color(0.0, 0.07, 0.06), shine = Color(0.1, 1, 0.6)},
}
## Light made of light: lines run over it, and you can see through it.
const HOLOGRAM := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 colour : source_color;
uniform vec4 other : source_color;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float line = step(0.35, fract(world.y * 9.0 - TIME * 0.7));
	float band = smoothstep(0.93, 1.0, sin(world.y * 0.9 - TIME * 1.3));
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5);
	float shiver = 0.88 + 0.12 * step(0.1, fract(sin(floor(TIME * 9.0) * 12.9) * 43758.5));
	ALBEDO = mix(colour.rgb, other.rgb, clamp(rim + band, 0.0, 1.0)) * (0.10 + 0.24 * line + 0.7 * rim + 0.5 * band) * shiver;
}"
## Texture on top, on the sides, underneath, and a tint.
const SKINS := {
	"rock": ["rock", "rock", "rock"], "street": ["floor_street", "wall_concrete", "ceiling"], "grate": ["floor_grate", "metal", "floor_grate"], "octagon": ["floor_octagon", "wall_shutter", "ceiling"],
	"octagon_hot": ["floor_octagon_hot", "wall_brick", "ceiling"], "marble": ["floor_marble", "wall_marble", "ceiling"], "carpet": ["floor_carpet", "wall_flesh", "ceiling"], "wood": ["floor_wood", "wood", "ceiling"],
	"lilac": ["wall_lilac", "wall_lilac", "wall_lilac"], "orange": ["wall_orange", "wall_orange", "wall_orange"], "green": ["wall_marble", "wall_marble", "wall_marble"], "brick": ["wall_brick", "wall_brick", "wall_brick"],
	"lime": ["wall_lime", "wall_lime", "wall_lime"], "scales": ["wall_scales", "wall_scales", "wall_scales"], "flesh": ["wall_flesh", "wall_flesh", "wall_flesh"], "shutter": ["wall_shutter", "wall_shutter", "wall_shutter"],
	"concrete": ["wall_concrete", "wall_concrete", "wall_concrete"], "stairs": ["floor_marble", "wall_shutter", "ceiling"], "awning": ["awning", "awning", "awning"], "awning_lime": ["awning_lime", "awning_lime", "awning_lime"],
	"canal": ["floor_marble", "wall_scales", "ceiling"], "roof": ["wall_concrete", "wall_concrete", "ceiling"], "glass": ["glass", "glass", "glass"],
}
const SIGNS := ["EEL HEAVEN", "TEETH 4 U", "CHIPS & CHIPS", "BRINE BAR", "GILL BARBER", "USED ORGANS", "SOAP OPERA", "DR. HAGFISH", "PAWN SHRIMP", "LUCKY LUNG", "DRY SOCKS", "THE LAST LOAF", "KRILL GRILL", "BONE DENTIST", "AIR BY THE LITRE",
	"LOST & SOLD", "EYES EYES EYES", "WET PETS", "NO REFUNDS", "LAUNDRY & LAW", "SALT CHURCH", "MOTHER'S KNEES", "HOT KELP", "CHEAP GODS", "SQUID LOANS", "2ND HAND HANDS", "RENT A FRIEND", "FRESH-ISH", "DEEP TAN", "GRANDPA PARTS",
	"BAIT CAFE", "SHELL COMPANY", "PRE-CHEWED", "OXYGEN & SONS", "BEDS (DAMP)", "FATE, REPAIRED"]
const BLADES := ["BAR", "24H", "EELS", "SPA", "CHIP", "GIN", "PAWN", "AIR", "TATS", "HOT", "LIVE", "MEDS"]

var run: Run
var city: City
var palette: Dictionary
var sheets := {}
var water: MeshInstance3D
var lamps: Array[OmniLight3D] = []
## Every shop sign, and the colour it throws on the street.
var signs: Array[Dictionary] = []
var beast: Node3D
var rain: GPUParticles3D
var sea: Sea
var environment: Environment
var lift: Node3D
var mascot: Node3D
var rng := RandomNumberGenerator.new()
var dark := false
var hidden: int

func build(from: Run) -> void:
	run = from
	city = run.city
	rng.seed = 77
	dark = run.event == "power_cut"
	palette = PALETTES.get(run.breach.get("district", ""), PALETTES.market)
	hidden = City.look("hidden")
	for z in City.DEEP:
		for x in City.WIDE:
			_tile(x, z)
	for name in sheets:
		if name == "glass":
			sheets[name].show(self, _glass(), false)
		else:
			sheets[name].show(self, Sea.painted(name))
	_add_rails()
	_add_frames()
	_add_props()
	_add_signs()
	_add_holograms()
	_add_cables()
	_add_sky()
	_add_lamps()
	_add_water()
	_add_submarine()
	if run.event == "leviathan":
		_add_beast()
	if run.event == "acid_rain":
		_add_rain()

func _sheet(name: String) -> Sheet:
	if not sheets.has(name):
		sheets[name] = Sheet.new()
	return sheets[name]

## The parts of a side that the next tile does not cover.
func _open(bottom: float, top: float, x: int, z: int, clear: bool) -> Array:
	var open := [[bottom, top]]
	var tile := z * City.WIDE + x
	var pieces := city.solid[tile]
	for i in range(0, pieces.size(), 4):
		var kind := city.style[tile][i / 4]
		if kind == hidden or (not clear and City.STYLES[kind] == "glass"):
			continue
		var low := pieces[i]
		var high := pieces[i + 1] - absf(pieces[i + 2] + pieces[i + 3]) / 2
		var left := []
		for part in open:
			if high <= part[0] or low >= part[1]:
				left.append(part)
				continue
			if low > part[0]:
				left.append([part[0], low])
			if high < part[1]:
				left.append([high, part[1]])
		open = left
	return open

func _tile(x: int, z: int) -> void:
	var tile := z * City.WIDE + x
	var pieces := city.solid[tile]
	for i in range(0, pieces.size(), 4):
		var kind := city.style[tile][i / 4]
		if kind == hidden:
			continue
		var name: String = City.STYLES[kind]
		var skin: Array = SKINS[name]
		var bottom := pieces[i]
		var top := pieces[i + 1]
		var rise := Vector2(pieces[i + 2], pieces[i + 3])
		var next := i + 4 < pieces.size() and city.style[tile][i / 4 + 1] != hidden
		if rise == Vector2.ZERO:
			_block(x, z, Vector2(x, z), Vector2(x + 1, z + 1), bottom, top, skin, name == "glass", not (next and pieces[i + 4] <= top + 0.001), bottom > -10 and not (i > 0 and city.style[tile][i / 4 - 1] != hidden and pieces[i - 3] >= bottom - 0.001))
			continue
		# A sloped tile is drawn as two steps.
		for half in 2:
			var from := Vector2(x, z)
			var to := Vector2(x + 1, z + 1)
			var lean := rise.x + rise.y
			var height := top + lean * (half * 0.5 - 0.25)
			if rise.x != 0:
				from.x += half * 0.5
				to.x = from.x + 0.5
			else:
				from.y += half * 0.5
				to.y = from.y + 0.5
			_block(x, z, from, to, bottom, height, skin, false, true, bottom > 0 and half == 0, half, rise)

func _block(x: int, z: int, from: Vector2, to: Vector2, bottom: float, top: float, skin: Array, clear: bool, has_top: bool, has_bottom: bool, half := -1, rise := Vector2.ZERO) -> void:
	var shade := Color.WHITE * (0.94 + 0.06 * ((x * 7 + z * 3) % 3))
	if has_top and top < City.ROOF:
		_sheet(skin[0]).quad(Vector3(from.x, top, from.y), Vector3(to.x, top, from.y), Vector3(to.x, top, to.y), Vector3(from.x, top, to.y), Vector3.UP, shade, 2.0)
	if has_bottom:
		_sheet(skin[2]).quad(Vector3(x, bottom, z), Vector3(x + 1, bottom, z), Vector3(x + 1, bottom, z + 1), Vector3(x, bottom, z + 1), Vector3.DOWN, Color(0.95, 0.95, 0.95), 2.0)
	var sides := [[Vector3.RIGHT, Vector2(to.x, from.y), to], [Vector3.LEFT, from, Vector2(from.x, to.y)], [Vector3.BACK, Vector2(from.x, to.y), to], [Vector3.FORWARD, from, Vector2(to.x, from.y)]]
	for side in sides:
		var out: Vector3 = side[0]
		var a: Vector2 = side[1]
		var b: Vector2 = side[2]
		var parts := []
		var across: bool = half >= 0 and ((rise.x != 0 and out.x != 0) or (rise.y != 0 and out.z != 0))
		var way := out.x + out.z
		if across and ((half == 0 and way > 0) or (half == 1 and way < 0)):
			# Between the two steps of one tile.
			var other := top + (rise.x + rise.y) * 0.5 * (1 if half == 0 else -1)
			if other < top:
				parts = [[other, top]]
		else:
			var nx := x + int(out.x)
			var nz := z + int(out.z)
			if nx < 0 or nz < 0 or nx >= City.WIDE or nz >= City.DEEP:
				continue
			parts = _open(bottom, top, nx, nz, clear)
		for part in parts:
			if part[1] - part[0] < 0.004:
				continue
			_sheet(skin[1]).quad(Vector3(a.x, part[1], a.y), Vector3(b.x, part[1], b.y), Vector3(b.x, part[0], b.y), Vector3(a.x, part[0], a.y), out, shade, 3.0)

func _glass() -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = Color(0.5, 0.95, 0.95, 0.1)
	paint.roughness = 0.05
	paint.metallic_specular = 0.8
	return paint

## Rails along every edge you could walk off.
func _add_rails() -> void:
	var metal := Sheet.new()
	var yellow := Color(0.5, 0.38, 0.16)
	for along_x in [true, false]:
		var bits := city.rail_z if along_x else city.rail_x
		for level in 3:
			for a in City.DEEP if along_x else City.WIDE:
				var from := -1
				for b in (City.WIDE if along_x else City.DEEP) + 1:
					var tile := a * City.WIDE + b if along_x else b * City.WIDE + a
					var on: bool = b < (City.WIDE if along_x else City.DEEP) and bits[tile] & (1 << level)
					if on and from < 0:
						from = b
					if not on and from >= 0:
						_rail(metal, along_x, a, from, b, City.UP * level, yellow)
						from = -1
	metal.show(self, Paint.surface("metal", Color.WHITE, Color.WHITE))

func _rail(metal: Sheet, along_x: bool, at: int, from: int, to: int, y: float, colour: Color) -> void:
	var length := to - from
	for height in [City.RAIL - 0.04, 0.52]:
		var middle := Vector3(from + length / 2.0, y + height, at) if along_x else Vector3(at, y + height, from + length / 2.0)
		metal.box(middle, Vector3(length, 0.07, 0.07) if along_x else Vector3(0.07, 0.07, length), colour)
	for i in range(0, length + 1, 2):
		var b := float(from + mini(i, length))
		metal.box(Vector3(b, y + 0.5, at) if along_x else Vector3(at, y + 0.5, b), Vector3(0.08, 1.0, 0.08), Color(0.5, 0.52, 0.6))

## Heavy ribs over the big windows, and glowing strips under the balconies.
func _add_frames() -> void:
	var metal := Sheet.new()
	var bone := Color(0.3, 0.28, 0.4)
	for x in [1.0, City.WIDE - 1.0]:
		for z in range(18, 39, 4):
			metal.box(Vector3(x, 10.4, z), Vector3(0.5, 11, 0.45), bone)
		for y in [5.2, 10.0, 14.8]:
			metal.box(Vector3(x, y, 28), Vector3(0.6, 0.5, 21), bone)
	# Pipes along the ceilings of both arcades.
	for south in [false, true]:
		for i in 3:
			var z := 13.6 + i * 0.5
			metal.box(Vector3(36, 4.35 - i * 0.16, 56 - z if south else z), Vector3(69, 0.2, 0.2), [Color(0.45, 0.2, 0.3), Color(0.2, 0.35, 0.45), Color(0.35, 0.32, 0.42)][i])
	for corner in [Vector2(54, 26), Vector2(58, 26), Vector2(54, 30), Vector2(58, 30)]:
		for y in [4.6, 9.6, 14.6]:
			metal.box(Vector3(56, y, corner.y), Vector3(4.4, 0.35, 0.3), Color(1, 0.76, 0.12))
	metal.show(self, Paint.surface("metal", Color.WHITE, Color.WHITE))
	for i in 4:
		var glow := Sheet.new()
		var level := 1 + i / 2
		var z := [17.03, 38.97, 15.03, 40.97][i] as float
		glow.box(Vector3(36, City.UP * level - 0.15, z), Vector3(70, 0.1, 0.05), Color.WHITE)
		glow.show(self, Paint.glow(palette.neon[i % palette.neon.size()], 0.15 if dark else 4.0), false)

func _add_props() -> void:
	var glows: Array = palette.neon
	for prop in city.props:
		var one := Models.make(prop[0], glows[prop[3] % glows.size()] if not dark else Color(0.1, 0.1, 0.12), [Color(0.55, 0.25, 0.3), Color(0.22, 0.42, 0.5), Color(0.5, 0.42, 0.25), Color(0.36, 0.28, 0.55)][prop[3] % 4])
		one.position = prop[1]
		one.rotation.y = prop[2] * PI / 2
		add_child(one)
		if prop[0] in ["fish_tank", "tank_tall"]:
			_fill_tank(prop[1], prop[0] == "tank_tall")
	lift = Models.make("lift", glows[2 % glows.size()])
	add_child(lift)
	mascot = Models.make("angler", glows[1])
	mascot.scale = Vector3.ONE * 2.0
	mascot.position = Vector3(47, 12.4, 28)
	mascot.visible = not dark
	for each in mascot.find_children("*", "MeshInstance3D", true, false):
		each.material_override = _hologram(glows[1], glows[0])
		each.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mascot)

func _hologram(colour: Color, other: Color) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = HOLOGRAM
	paint.set_shader_parameter("colour", colour)
	paint.set_shader_parameter("other", other)
	return paint

## Adverts high over the hall, out of the way of anyone who aims.
func _add_holograms() -> void:
	if dark:
		return
	var i := 0
	for each in [[Vector3(13, 13.4, 28), "BREATHE NOW, PAY LATER"], [Vector3(31, 13.0, 28), "SLEEP IS DEBT"], [Vector3(63, 13.4, 28), "DROWN IN SAVINGS"]]:
		var colour: Color = palette.neon[i % palette.neon.size()]
		var sheet := MeshInstance3D.new()
		var plane := QuadMesh.new()
		plane.size = Vector2(each[1].length() * 0.62 + 1.2, 1.9)
		sheet.mesh = plane
		sheet.position = each[0]
		sheet.rotation.y = PI / 2
		sheet.material_override = _hologram(colour, palette.neon[(i + 1) % palette.neon.size()])
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sheet)
		for side in [-1, 1]:
			_words(each[1], each[0] + Vector3(side * 0.03, 0, 0), side * PI / 2, _bright(colour), 0.012)
		_lamp(each[0] - Vector3.UP * 1.5, colour, 13, 2.4)
		i += 1

func _fill_tank(at: Vector3, tall: bool) -> void:
	var glass := MeshInstance3D.new()
	var shape: Mesh
	if tall:
		shape = CylinderMesh.new()
		shape.top_radius = 0.43
		shape.bottom_radius = 0.43
		shape.height = 1.75
		shape.radial_segments = 12
	else:
		shape = BoxMesh.new()
		shape.size = Vector3(2.86, 1.3, 0.86)
	glass.mesh = shape
	var paint := StandardMaterial3D.new()
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = Color(0.4, 1, 0.45, 0.32) if tall else Color(0.2, 0.75, 1, 0.3)
	paint.emission_enabled = true
	paint.emission = Color(0.15, 0.5, 0.2) if tall else Color(0.05, 0.25, 0.4)
	paint.roughness = 0.05
	glass.material_override = paint
	glass.position = at + Vector3.UP * (1.2 if tall else 1.24)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)
	if not tall:
		for i in 5:
			var fish := Models.make(["fish_orange", "fish_blue", "fish_pink"][i % 3])
			fish.scale = Vector3.ONE * 0.7
			fish.position = at + Vector3(-1.1 + i * 0.5, 1.0 + 0.13 * (i * 3 % 5), 0.1 * (i % 3 - 1))
			fish.rotation.y = PI / 2 * (1 if i % 2 else -1)
			add_child(fish)

## Every sign is neon, and lights the street in front of it.
func _add_signs() -> void:
	var i := 0
	var boards := Sheet.new()
	for room in city.rooms:
		var box: Rect2i = room.box
		var face: float = box.position.y - 1.0 if room.south else box.end.y + 1.0
		var out := -1.0 if room.south else 1.0
		var colour: Color = palette.neon[(i + room.level) % palette.neon.size()]
		var second: Color = palette.neon[(i + room.level + 1) % palette.neon.size()]
		var middle := Vector3(box.position.x + box.size.x / 2.0, room.level * City.UP + 3.85, face + out * 0.09)
		var words: String = SIGNS[i % SIGNS.size()]
		var wide := minf(box.size.x - 1.5, words.length() * 0.52 + 1.2)
		boards.box(middle, Vector3(wide, 0.9, 0.14), Color(0.10, 0.09, 0.15))
		_words(words, middle + Vector3(0, 0, out * 0.08), south_turn(room.south), _bright(colour), 0.0085)
		# A tube around the board, and one on each side of the shop.
		var tubes := Sheet.new()
		for up in [-0.45, 0.45]:
			tubes.box(middle + Vector3(0, up, out * 0.06), Vector3(wide, 0.06, 0.06), Color.WHITE)
		for side in [-1, 1]:
			tubes.box(middle + Vector3(side * wide / 2, 0, out * 0.06), Vector3(0.06, 0.96, 0.06), Color.WHITE)
		_neon(tubes, second)
		var posts := Sheet.new()
		for side in [-1, 1]:
			posts.box(Vector3(middle.x + side * (box.size.x / 2.0 - 0.3), room.level * City.UP + 1.9, face + out * 0.14), Vector3(0.08, 2.7, 0.08), Color.WHITE)
		_neon(posts, colour)
		# A tall sign that you can read as you walk along the shops.
		var blade: String = BLADES[(i * 5 + room.level) % BLADES.size()]
		var tall := blade.length() * 0.44 + 0.2
		var at := Vector3(middle.x + (box.size.x / 2.0 - 0.7) * (1 if i % 2 else -1), room.level * City.UP + 4.25 - tall / 2, face + out * 0.62)
		boards.box(at, Vector3(0.1, tall, 0.62), Color(0.10, 0.09, 0.15))
		var rim := Sheet.new()
		rim.box(at + Vector3(0, 0, out * 0.33), Vector3(0.12, tall, 0.05), Color.WHITE)
		_neon(rim, colour)
		for side in [-1, 1]:
			_words("\n".join(blade.split("")), at + Vector3(side * 0.06, 0, 0), side * PI / 2, _bright(second), 0.0068)
		if not dark:
			var spot := middle + Vector3(0, -0.35, out * 1.7)
			_lamp(spot, colour, 10, 3.4)
			signs.append({at = middle, colour = colour})
		i += 1
	boards.show(self, Paint.surface("metal", Color.WHITE, Color.WHITE), false)

func _neon(tubes: Sheet, colour: Color) -> void:
	tubes.show(self, Paint.glow(colour, 0.15 if dark else 5.0), false)

## Brighter than white can be, so that it glows.
func _bright(colour: Color) -> Color:
	return colour.darkened(0.75) if dark else Color(colour.r * 2.2 + 0.25, colour.g * 2.2 + 0.25, colour.b * 2.2 + 0.25)

static func south_turn(south: bool) -> float:
	return PI if south else 0.0

func _words(text: String, at: Vector3, turn: float, colour: Color, size: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = Menu.the_font()
	label.font_size = 64
	label.outline_size = 0
	label.pixel_size = size
	label.modulate = colour
	label.position = at
	label.rotation.y = turn
	label.double_sided = false
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	add_child(label)

## Lines of lanterns, laundry and cables from one side of the hall to the other.
func _add_cables() -> void:
	var rope := Sheet.new()
	var cloths := Sheet.new()
	var at := 0
	for x in [14.5, 21.0, 25.5, 34.5, 44.5, 50.5]:
		var before := Vector3.ZERO
		for i in 13:
			var part := i / 12.0
			var spot := Vector3(x + sin(part * 5 + x) * 0.4, 9.4 - sin(part * PI) * 1.1, lerpf(16.8, 39.2, part))
			if i > 0:
				rope.rope(before, spot, 0.05, Color(0.15, 0.12, 0.2))
			before = spot
			if i in [2, 5, 8, 11] and at % 3 != 2:
				var one := Models.make("lantern", palette.neon[(at + i) % palette.neon.size()] if not dark else Color(0.1, 0.1, 0.12))
				one.position = spot - Vector3.UP * 0.8
				add_child(one)
			elif i in [2, 4, 5, 7, 9, 10] and at % 3 == 2:
				var colour: Color = [Color(0.5, 0.2, 0.32), Color(0.42, 0.4, 0.5), Color(0.2, 0.3, 0.55), Color(0.3, 0.2, 0.45)][i % 4]
				cloths.box(spot - Vector3.UP * 0.6, Vector3(0.04, 1.1 + 0.2 * (i % 3), 0.9), colour)
		at += 1
	rope.show(self, Paint.surface("rubber", Color.WHITE, Color.WHITE))
	cloths.show(self, Paint.surface("cloth", Color.WHITE, Color.WHITE))
	# Vines from the upper rails.
	var many := MultiMeshInstance3D.new()
	many.multimesh = MultiMesh.new()
	many.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	many.multimesh.mesh = Sea.mesh_of("kelp")
	many.multimesh.instance_count = 44
	many.material_override = Paint.surface("plain", Color.WHITE, Color.WHITE)
	for i in 44:
		var level := 1 + i % 2
		var z := (17.1 if level == 1 else 15.1) if i % 4 < 2 else (38.9 if level == 1 else 40.9)
		many.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, PI) * Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(0.5, rng.randf_range(0.15, 0.42), 0.5)), Vector3(rng.randf_range(2, 70), City.UP * level + 0.1, z)))
	add_child(many)

func _add_lamps() -> void:
	# When the power is cut, only the red lamps of the emergency lines still burn.
	var spare := Color(1, 0.12, 0.08)
	for room in city.rooms:
		var box: Rect2i = room.box
		var middle := Vector3(box.position.x + box.size.x / 2.0, room.level * City.UP + 3.7, box.position.y + box.size.y / 2.0)
		var colour: Color = spare if dark else palette.neon[(room.index + room.level + 1) % palette.neon.size()].lerp(Color(1, 0.8, 0.7), 0.25)
		_lamp(middle, colour, 11, 0.9 if dark else 3.0)
		var strip := Sheet.new()
		strip.box(middle + Vector3.UP * 0.85, Vector3(3, 0.12, 0.35), Color.WHITE)
		strip.show(self, Paint.glow(colour, 1.0 if dark else 3.0), false)
	for x in [8, 22, 36, 50, 64]:
		for z in [14.5, 41.5]:
			_lamp(Vector3(x, 3.6, z), spare if dark else palette.neon[(x + int(z)) % palette.neon.size()], 11, 0.8 if dark else 3.4)
	for x in [17, 30, 44]:
		_lamp(Vector3(x, 7.6, 28), spare if dark else palette.neon[x % palette.neon.size()], 15, 0.7 if dark else 2.8)
	_lamp(city.dock + Vector3(0, 3, 0), Color(0.4, 1, 0.85), 12, 3.0)
	for item in run.items:
		if item.goal or item.kind in ["idol", "bench", "vault"]:
			_lamp(item.position + Vector3.UP * 2.5, Color(1, 0.65, 0.25) if item.goal else Color(0.9, 0.5, 0.9), 7, 2.4)

func _lamp(at: Vector3, colour: Color, reach: float, power: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = colour
	lamp.omni_range = reach
	lamp.light_energy = power
	lamp.light_specular = 0.6
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 50
	lamp.distance_fade_length = 15
	add_child(lamp)
	lamps.append(lamp)

func _add_sky() -> void:
	sea = Sea.new()
	add_child(sea)
	sea.start({seed = 5, floor = -3.0, middle = Vector3(City.WIDE / 2.0, 5, City.DEEP / 2.0), keep_out = Rect2(0, 0, City.WIDE, City.DEEP), ribs = 1.0, reach = 105.0, plants = 90, bubbles = 5, fish = 0.8, air = false})
	for part in [Rect2(-60, -70, 190, 45), Rect2(-60, 85, 190, 45), Rect2(-75, -20, 45, 100), Rect2(105, -20, 45, 100)]:
		sea.add_city(part, 12)
	environment = Night.air(palette.fog, palette.ambient)
	if dark:
		environment.ambient_light_energy = 0.17
	environment.fog_depth_begin = FOG_NEAR
	environment.fog_depth_end = 150
	environment.fog_density = 0.85
	# The air is damp enough to see the light in it.
	environment.volumetric_fog_enabled = true
	environment.volumetric_fog_density = 0.013
	environment.volumetric_fog_albedo = Color(0.8, 0.8, 0.9)
	environment.volumetric_fog_ambient_inject = 0.1
	environment.volumetric_fog_length = 60
	environment.adjustment_brightness = run.save.data.settings.brightness
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-66, 38, 0)
	sun.light_color = Color(0.4, 0.55, 1)
	sun.light_energy = 0.12
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80
	add_child(sun)

func _add_water() -> void:
	water = MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(City.WIDE - 1, City.DEEP - 1)
	water.mesh = sheet
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = WATER_SHADER
	paint.set_shader_parameter("tint", palette.water)
	paint.set_shader_parameter("shine", palette.shine)
	water.material_override = paint
	water.position = Vector3(City.WIDE / 2.0, run.water, City.DEEP / 2.0)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

func _add_submarine() -> void:
	var sub := submarine(Data.SKINS[run.save.data.skin])
	sub.position = Vector3(-3.4, City.UP + 1.4, 27.5)
	add_child(sub)
	var tube := Sheet.new()
	tube.box(Vector3(-0.6, City.UP + 1.35, 27.5), Vector3(2.4, 2.7, 2.6), Color(1, 0.76, 0.12))
	tube.show(self, Paint.surface("metal", Color.WHITE, Color.WHITE))
	var hatch := Sheet.new()
	hatch.box(Vector3(1.05, City.UP + 1.3, 27.5), Vector3(0.12, 2.3, 1.9), Color.WHITE)
	hatch.show(self, Paint.glow(Color(0.4, 1, 0.85), 1.2), false)
	_words("WAY OUT", Vector3(1.3, City.UP + 3.2, 27.5), PI / 2, Color(0.4, 1, 0.85), 0.009)

static func submarine(skin: Dictionary) -> Node3D:
	var root := Node3D.new()
	var made := Models.make("submarine", skin.trim, skin.hull)
	root.add_child(made)
	if skin.name == "Grinning Shark":
		var teeth := Sheet.new()
		for side in [-1, 1]:
			for i in 7:
				teeth.box(Vector3(side * (0.55 + i * 0.09), -0.55, -2.75 + i * 0.16), Vector3(0.07, 0.26, 0.12), Color.WHITE)
		teeth.show(root, Paint.surface("plain", Color.WHITE, Color.WHITE))
	return root

func _add_beast() -> void:
	beast = Models.make("angler", Color(1, 0.35, 0.25))
	beast.scale = Vector3.ONE * 8
	add_child(beast)

func _add_rain() -> void:
	rain = GPUParticles3D.new()
	rain.amount = 700
	rain.lifetime = 1.1
	var fall := ParticleProcessMaterial.new()
	fall.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fall.emission_box_extents = Vector3(24, 1, 11)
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
	rain.position = Vector3(37, 16, 28)
	add_child(rain)

func _process(delta: float) -> void:
	water.position.y = run.water
	lift.position = Vector3(56, city.lift + 0.01, 28)
	mascot.rotation = Vector3(sin(run.clock.elapsed() * 0.6) * 0.05, -PI / 2 + sin(run.clock.elapsed() * 0.4) * 0.12, 0)
	for item in run.items:
		if item.kind in ["chip", "gun", "health", "creature"]:
			item.look.rotation.y += delta * 1.6
			item.look.position.y = sin(run.clock.elapsed() * 2 + item.position.x) * 0.08 + maxf(0, run.water - item.position.y - 0.4)
	if beast:
		var angle := run.clock.elapsed() * 0.09
		beast.position = Vector3(36 + cos(angle) * 78, 18 + sin(angle * 3) * 6, 28 + sin(angle) * 78)
		beast.rotation.y = -angle + PI
	if rain:
		rain.emitting = run.acid
	if run.clock.broken():
		environment.fog_light_color = environment.fog_light_color.lerp(Color(0.6, 0.08, 0.1), delta * 0.2)
		environment.ambient_light_color = environment.ambient_light_color.lerp(Color(1, 0.45, 0.45), delta * 0.1)
	if run.player.blind > 0:
		environment.fog_depth_begin = 0
		environment.fog_depth_end = 9
	else:
		environment.fog_depth_begin = FOG_NEAR
		environment.fog_depth_end = move_toward(environment.fog_depth_end, 150, 90 * delta)
