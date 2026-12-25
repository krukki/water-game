class_name CityView
extends Node3D
## Draws the market exactly as City describes it, so that what you see is what you touch.

const WATER_SHADER := "
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform vec4 tint : source_color;
uniform vec4 shine : source_color;
// Water inside round walls ends at them.
uniform int shells = 0;
uniform vec4 shell_a[56];
uniform vec4 shell_b[56];
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	bool dry = shells > 0;
	for (int i = 0; i < shells; i++) {
		if (shell_a[i].w < 0.0) {
			vec2 gap = abs(world.xz - shell_a[i].xz) - shell_b[i].xz;
			if (max(gap.x, gap.y) < 0.0) { dry = false; }
			continue;
		}
		vec3 along = shell_b[i].xyz - shell_a[i].xyz;
		float part = clamp(dot(world - shell_a[i].xyz, along) / max(dot(along, along), 0.0001), 0.0, 1.0);
		if (distance(world, shell_a[i].xyz + along * part) < shell_a[i].w) { dry = false; }
	}
	if (dry) { discard; }
	// A net of light that never stops moving, in blocks like everything else.
	vec2 spot = floor(world.xz * 10.0) / 10.0;
	vec2 slide = spot + 0.35 * vec2(sin(spot.y * 1.3 + TIME * 0.8), cos(spot.x * 1.1 - TIME * 0.7));
	float nearest = 9.0;
	float second = 9.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 cell = floor(slide * 0.8) + vec2(float(x), float(y));
			vec2 chance = fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5);
			float gap = distance(slide * 0.8, cell + 0.5 + 0.42 * sin(TIME * 0.9 + 6.28 * chance));
			if (gap < nearest) { second = nearest; nearest = gap; } else { second = min(second, gap); }
		}
	}
	float net = 1.0 - smoothstep(0.02, 0.12, second - nearest);
	net = floor(net * 3.0) / 3.0;
	float flat_view = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = mix(tint.rgb, shine.rgb, net * 0.28);
	EMISSION = shine.rgb * net * 0.09 + tint.rgb * 0.9;
	ROUGHNESS = 0.06;
	METALLIC = 0.1;
	ALPHA = clamp(0.6 + net * 0.12 + flat_view * 0.3, 0.0, 0.96);
}"
const FOG_NEAR := 12.0
const PALETTES := {
	"market": {neon = Night.NEON, fog = Color(0.16, 0.05, 0.24), ambient = Color(0.35, 0.3, 0.7), water = Color(0.0, 0.17, 0.24), shine = Color(0.15, 0.95, 1)},
	"blackwater": {neon = Night.ABYSS, fog = Color(0.02, 0.15, 0.15), ambient = Color(0.2, 0.5, 0.55), water = Color(0.0, 0.07, 0.06), shine = Color(0.1, 1, 0.6)},
}
## Where the colours go to, further down.
const DEEP := {fog = Color(0.01, 0.1, 0.07), ambient = Color(0.12, 0.42, 0.34), water = Color(0.0, 0.08, 0.03), shine = Color(0.2, 1, 0.35)}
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
	float rim = pow(max(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0), 1.5);
	float shiver = 0.88 + 0.12 * step(0.1, fract(sin(floor(TIME * 9.0) * 12.9) * 43758.5));
	// Up close it fades, so that it never fills what you see.
	float near = smoothstep(1.5, 9.0, -VERTEX.z);
	ALBEDO = mix(colour.rgb, other.rgb, clamp(rim + band, 0.0, 1.0)) * (0.10 + 0.24 * line + 0.7 * rim + 0.5 * band) * shiver * near;
}"
## Texture on top, on the sides, underneath, and a tint.
const SKINS := {
	"rock": ["rock", "rock", "rock"], "street": ["floor_street", "wall_concrete", "ceiling"], "grate": ["floor_grate", "metal", "floor_grate"], "octagon": ["floor_octagon", "wall_shutter", "ceiling"],
	"octagon_hot": ["floor_octagon_hot", "wall_brick", "ceiling"], "marble": ["floor_marble", "wall_marble", "ceiling"], "carpet": ["floor_carpet", "wall_flesh", "ceiling"], "wood": ["floor_wood", "wood", "ceiling"],
	"lilac": ["wall_lilac", "wall_lilac", "wall_lilac"], "orange": ["wall_orange", "wall_orange", "wall_orange"], "green": ["wall_marble", "wall_marble", "wall_marble"], "brick": ["wall_brick", "wall_brick", "wall_brick"],
	"lime": ["wall_lime", "wall_lime", "wall_lime"], "scales": ["wall_scales", "wall_scales", "wall_scales"], "flesh": ["wall_flesh", "wall_flesh", "wall_flesh"], "shutter": ["wall_shutter", "wall_shutter", "wall_shutter"],
	"concrete": ["wall_concrete", "wall_concrete", "wall_concrete"], "stairs": ["floor_marble", "wall_shutter", "ceiling"], "awning": ["awning", "awning", "awning"], "awning_lime": ["awning_lime", "awning_lime", "awning_lime"],
	"canal": ["floor_marble", "wall_scales", "ceiling"], "roof": ["wall_concrete", "wall_concrete", "ceiling"], "counter": ["wood", "wood", "wood"], "metal": ["metal", "metal", "metal"],
}
const SIGNS := ["EEL HEAVEN", "TEETH 4 U", "CHIPS & CHIPS", "BRINE BAR", "GILL BARBER", "USED ORGANS", "SOAP OPERA", "DR. HAGFISH", "PAWN SHRIMP", "LUCKY LUNG", "DRY SOCKS", "THE LAST LOAF", "KRILL GRILL", "BONE DENTIST", "AIR BY THE LITRE",
	"LOST & SOLD", "EYES EYES EYES", "WET PETS", "NO REFUNDS", "LAUNDRY & LAW", "SALT CHURCH", "MOTHER'S KNEES", "HOT KELP", "CHEAP GODS", "SQUID LOANS", "2ND HAND HANDS", "RENT A FRIEND", "FRESH-ISH", "DEEP TAN", "GRANDPA PARTS",
	"BAIT CAFE", "SHELL COMPANY", "PRE-CHEWED", "OXYGEN & SONS", "BEDS (DAMP)", "FATE, REPAIRED"]
const BLADES := ["BAR", "24H", "EELS", "SPA", "CHIP", "GIN", "PAWN", "AIR", "TATS", "HOT", "LIVE", "MEDS"]

## Bare steel would be the brightest thing around.
const BARE := {metal = 0.15}

var run: Run
var city: City
var palette: Dictionary

## The colours of a market. The deeper it lies, the darker and greener the water.
static func colours(district: String, depth: int) -> Dictionary:
	var found: Dictionary = PALETTES.get(district, PALETTES.market)
	if depth < 2:
		return found
	var much := minf(1, 0.55 + 0.25 * (depth - 2))
	var made := found.duplicate()
	for part in DEEP:
		made[part] = found[part].lerp(DEEP[part], much)
	if depth > 2:
		made.neon = Night.ABYSS
	return made
var sheets := {}
var water: MeshInstance3D
var lamps: Array[OmniLight3D] = []
var street: Street
var mirrors: Array[ReflectionProbe] = []
## How bright each lamp is when nobody turns it off.
var bright: PackedFloat32Array = []
## How far the lights are out, and how thick the mist is, from 0 to 1.
var gloom := 0.0
var mist := 0.0
## Every shop sign, and the colour it throws on the street.
var signs: Array[Dictionary] = []
## Signs with a loose wire: {paint, full, lamp, words, colour, phase}
var faulty: Array[Dictionary] = []
var beast: Node3D
## See-through things in the halls: holograms and tanks.
var ghosts: Array[GeometryInstance3D] = []
var ghost := 0
var rain: GPUParticles3D
var was_under := false
var sea: Sea
var capsules: Capsules
var environment: Environment
var calm := 1.0
var lifts: Array[Node3D] = []
var mascots: Array[Node3D] = []
## Everything that swims around in the great tank: {node, wide, high, speed, phase, middle}
var swimmers: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var dark := false
var hidden: int

func build(from: Run) -> void:
	run = from
	city = run.city
	rng.seed = 77
	dark = run.event == "power_cut"
	palette = CityView.colours(run.breach.get("district", ""), run.depth)
	hidden = City.look("hidden")
	for z in City.DEEP:
		for x in City.WIDE:
			_tile(x, z)
	for name: String in sheets:
		var wet: bool = name.begins_with("floor_") and name != "floor_grate"
		sheets[name].show(self, Wet.ground(name, 0.0 if name == "floor_carpet" else 1.0) if wet else Sea.painted(name))
	_add_rails()
	_add_flights()
	_add_beams()
	capsules = Capsules.new()
	add_child(capsules)
	capsules.build(city, palette, dark)
	_add_glows()
	_add_props()
	_add_signs()
	_add_boards()
	_add_cables()
	_add_sky()
	_add_lamps()
	_add_water()
	_add_submarine()
	street = Street.new()
	add_child(street)
	street.build(self)
	_add_mirrors()
	if run.event == "leviathan":
		_add_beast()
	if run.event == "acid_rain":
		_add_rain()

func _sheet(name: String) -> Sheet:
	if not sheets.has(name):
		sheets[name] = Sheet.new()
	return sheets[name]

## How many steps a tile of stairs has.
const STEPS := 3
## How far the smooth underside of a flight lies below the line of its steps.
const UNDER := 0.24

## The parts of a side that the next tile does not cover.
func _open(bottom: float, top: float, x: int, z: int) -> Array:
	var open := [[bottom, top]]
	var tile := z * City.WIDE + x
	if city.near[tile].is_empty():
		return []
	var pieces := city.solid[tile]
	for i in range(0, pieces.size(), 4):
		var kind := city.style[tile][i / 4]
		if kind == hidden:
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
			_block(x, z, Vector2(x, z), Vector2(x + 1, z + 1), bottom, top, skin, name != "roof" and not (next and pieces[i + 4] <= top + 0.001), bottom > -11 and not (i > 0 and city.style[tile][i / 4 - 1] != hidden and pieces[i - 3] >= bottom - 0.001))
			continue
		# A sloped tile is drawn as three steps.
		var lean := rise.x + rise.y
		# With nothing under it a flight is thin: only its steps are drawn here, and _add_flights closes it.
		var hangs := top - bottom < 0.9 and not (i > 0 and pieces[i - 3] >= bottom - 0.001) and bottom > 0.05
		for part in STEPS:
			var from := Vector2(x, z)
			var to := Vector2(x + 1, z + 1)
			if rise.x != 0:
				from.x += float(part) / STEPS
				to.x = from.x + 1.0 / STEPS
			else:
				from.y += float(part) / STEPS
				to.y = from.y + 1.0 / STEPS
			var height := top + lean * ((part + 0.5) / STEPS - 0.5)
			if hangs:
				_step(from, to, height, rise, skin)
			else:
				_block(x, z, from, to, bottom, height, skin, true, false, part, rise)

## One step of a flight that hangs free: its top, and the face under its front edge.
func _step(from: Vector2, to: Vector2, height: float, rise: Vector2, skin: Array) -> void:
	_flat(skin[0], from, to, height, Vector3.UP, Color.WHITE)
	var out := Vector3(-signf(rise.x), 0, -signf(rise.y))
	var a := from
	var b := to
	if rise.x > 0 or rise.y > 0:
		b = Vector2(from.x, to.y) if rise.x else Vector2(to.x, from.y)
	else:
		a = Vector2(to.x, from.y) if rise.x else Vector2(from.x, to.y)
	_upright(skin[1], a, b, height - absf(rise.x + rise.y) / STEPS, height, out, Color(0.8, 0.8, 0.86))

func _block(x: int, z: int, from: Vector2, to: Vector2, bottom: float, top: float, skin: Array, has_top: bool, has_bottom: bool, part_of := -1, rise := Vector2.ZERO) -> void:
	var shade := Color.WHITE * (0.94 + 0.06 * ((x * 7 + z * 3) % 3))
	if has_top:
		_flat(skin[0], from, to, top, Vector3.UP, shade)
	if has_bottom:
		_flat(skin[2], from, to, bottom, Vector3.DOWN, Color(0.95, 0.95, 0.95))
	var sides := [[Vector3.RIGHT, Vector2(to.x, from.y), to], [Vector3.LEFT, from, Vector2(from.x, to.y)], [Vector3.BACK, Vector2(from.x, to.y), to], [Vector3.FORWARD, from, Vector2(to.x, from.y)]]
	for side in sides:
		var out: Vector3 = side[0]
		var a: Vector2 = side[1]
		var b: Vector2 = side[2]
		var parts := []
		var across: bool = part_of >= 0 and ((rise.x != 0 and out.x != 0) or (rise.y != 0 and out.z != 0))
		var way := out.x + out.z
		if across and ((part_of < STEPS - 1 and way > 0) or (part_of > 0 and way < 0)):
			# Between two steps of one tile.
			var other := top + (rise.x + rise.y) / STEPS * way
			if other < top:
				parts = [[other, top]]
		else:
			var nx := x + int(out.x)
			var nz := z + int(out.z)
			if nx < 0 or nz < 0 or nx >= City.WIDE or nz >= City.DEEP:
				continue
			parts = _open(bottom, top, nx, nz)
		for part in parts:
			if part[1] - part[0] < 0.004:
				continue
			_upright(skin[1], a, b, part[0], part[1], out, shade)

## What ends at the round wall is cut into small pieces, and the ones outside are left out.
const BEYOND := -0.3

func _flat(skin: String, from: Vector2, to: Vector2, y: float, normal: Vector3, shade: Color) -> void:
	shade *= BARE.get(skin, 1.0)
	var corners := _corners(from, y, shade) if normal.y > 0 and to - from == Vector2.ONE else []
	var whole := true
	for corner in [from, to, Vector2(from.x, to.y), Vector2(to.x, from.y)]:
		whole = whole and city.holds(Vector3(clampf(corner.x, 0, City.WIDE - 0.01), y, clampf(corner.y, 0, City.DEEP - 0.01)))
	if whole and corners:
		_sheet(skin).blend(Vector3(from.x, y, from.y), Vector3(to.x, y, from.y), Vector3(to.x, y, to.y), Vector3(from.x, y, to.y), normal, corners, 2.0, corners[0].v + corners[2].v < corners[1].v + corners[3].v)
		return
	var many := 1 if whole else 4
	var step := (to - from) / many
	for i in many:
		for k in many:
			var a := from + step * Vector2(i, k)
			var b := a + step
			if whole or city.depth(Vector3((a.x + b.x) / 2, y, (a.y + b.y) / 2)) > BEYOND:
				_sheet(skin).quad(Vector3(a.x, y, a.y), Vector3(b.x, y, a.y), Vector3(b.x, y, b.y), Vector3(a.x, y, b.y), normal, shade, 2.0)

## How much light is left where a floor meets one wall, and in a corner between two.
const NOOK := [1.0, 0.68, 0.5, 0.4]

## The colours of the four corners of a tile of floor: darker next to walls. Nothing if no wall is near.
func _corners(from: Vector2, y: float, shade: Color) -> Array:
	var x := int(from.x)
	var z := int(from.y)
	if x < 1 or z < 1 or x > City.WIDE - 2 or z > City.DEEP - 2:
		return []
	var walls := PackedByteArray()
	var any := false
	for way in 9:
		var there := way != 4 and _walled((z - 1 + way / 3) * City.WIDE + x - 1 + way % 3, y)
		walls.append(int(there))
		any = any or there
	if not any:
		return []
	var made := []
	for corner: Vector3i in [Vector3i(1, 3, 0), Vector3i(1, 5, 2), Vector3i(7, 5, 8), Vector3i(7, 3, 6)]:
		made.append(shade * Color(1, 1, 1) * NOOK[mini(3, walls[corner.x] + walls[corner.y] + walls[corner.z])])
	return made

## Whether something solid stands on this tile, over a floor of this height.
func _walled(tile: int, y: float) -> bool:
	var pieces := city.solid[tile]
	for i in range(0, pieces.size(), 4):
		if pieces[i] < y + 0.5 and pieces[i + 1] > y + 0.5:
			return true
	return false

## Walls are darker at the foot, where the wet comes up, and under the roof.
func _wall(skin: String, from: Vector2, to: Vector2, bottom: float, top: float, out: Vector3, shade: Color) -> void:
	var sheet := _sheet(skin)
	var steps := [[bottom, 0.45], [bottom + 1.3, 1.0], [top - 0.9, 1.0], [top, 0.55]] if top - bottom > 2.6 else [[bottom, 0.6], [top, 1.0]]
	for i in steps.size() - 1:
		var low: Array = steps[i]
		var high: Array = steps[i + 1]
		var lower := Color(shade * low[1], 1)
		var upper := Color(shade * high[1], 1)
		sheet.blend(Vector3(from.x, high[0], from.y), Vector3(to.x, high[0], to.y), Vector3(to.x, low[0], to.y), Vector3(from.x, low[0], from.y), out, [upper, upper, lower, lower], 3.0)

func _upright(skin: String, a: Vector2, b: Vector2, low: float, high: float, out: Vector3, shade: Color) -> void:
	shade *= BARE.get(skin, 1.0)
	low = maxf(low, -9.0)
	var whole := true
	for spot in [Vector3(a.x, high, a.y), Vector3(b.x, high, b.y), Vector3(a.x, low, a.y), Vector3(b.x, low, b.y)]:
		whole = whole and city.holds(spot - out * 0.02)
	var many := 1 if whole else 4
	for i in many:
		var from := a.lerp(b, float(i) / many)
		var to := a.lerp(b, float(i + 1) / many)
		var bottom := low
		var top := high
		if not whole:
			var spot := (from + to) / 2 - Vector2(out.x, out.z) * 0.02
			while bottom < top - 0.01 and city.depth(Vector3(spot.x, bottom + 0.1, spot.y)) < BEYOND:
				bottom += 0.25
			while bottom < top - 0.01 and city.depth(Vector3(spot.x, top - 0.1, spot.y)) < BEYOND:
				top -= 0.25
			if top - bottom < 0.02:
				continue
		_wall(skin, from, to, bottom, top, out, shade)

## Rails along every edge you could walk off, and along the open side of every flight.
func _add_rails() -> void:
	var metal := Sheet.new()
	# Those in one line become one rail: {which line: the places along it}
	var lines := {}
	for each in city.rails:
		var x: int = each.tile % City.WIDE
		var z: int = each.tile / City.WIDE
		var along := x if each.along_x else z
		var line := [each.along_x, z if each.along_x else x, snappedf(each.lean, 0.001), snappedf(each.y - each.lean * along, 0.01)]
		if not lines.has(line):
			lines[line] = []
		lines[line].append(along)
	for line in lines:
		var places: Array = lines[line]
		places.sort()
		var from: int = places[0]
		for i in places.size():
			if i + 1 < places.size() and places[i + 1] <= places[i] + 1:
				continue
			var at := func(along: float) -> Vector3:
				var y: float = line[3] + line[2] * (along - 0.5)
				return Vector3(along, y, line[1]) if line[0] else Vector3(line[1], y, along)
			for part in city.parts(at.call(from) + Vector3.UP * 0.97, at.call(places[i] + 1.0) + Vector3.UP * 0.97, 0.05):
				if part[0].distance_to(part[1]) > 0.4:
					_rail(metal, part[0] - Vector3.UP * 0.97, part[1] - Vector3.UP * 0.97)
			if i + 1 < places.size():
				from = places[i + 1]
	metal.show(self, Paint.surface("metal", Color.WHITE, Color.WHITE), true, "Rails")

## A round handrail, two thin wires under it, and a post with a foot every metre and a half.
func _rail(metal: Sheet, from: Vector3, to: Vector3) -> void:
	metal.pipe(from + Vector3.UP * (City.RAIL - 0.03), to + Vector3.UP * (City.RAIL - 0.03), 0.075, Color(0.78, 0.74, 0.86))
	for height in [0.36, 0.66]:
		metal.pipe(from + Vector3.UP * height, to + Vector3.UP * height, 0.026, Color(0.5, 0.5, 0.62))
	var many := maxi(1, roundi(Vector2(to.x - from.x, to.z - from.z).length() / 1.5))
	for i in many + 1:
		# The ones at the ends stand just inside, so that two rails can meet in a corner.
		var foot := from.lerp(to, clampf(float(i) / many, 0.03 / many, 1 - 0.03 / many))
		metal.box(foot + Vector3.UP * 0.48, Vector3(0.05, 0.96, 0.05), Color(0.42, 0.42, 0.54))
		metal.box(foot + Vector3.UP * 0.015, Vector3(0.14, 0.03, 0.14), Color(0.34, 0.34, 0.46))

## Beams and pipes under the roofs, and the frames of the freight.
func _add_beams() -> void:
	var steel := Sheet.new()
	var pipes := Sheet.new()
	var things := _things()
	for whole in city.beams:
		if absf(whole[0].y - whole[1].y) > 1 and not whole[3] and _in_a_thing(whole[0], whole[1], things):
			continue
		for part in city.parts(whole[0], whole[1], -0.03):
			if absf(part[0].y - part[1].y) < 0.1 and _in_the_way(part[0], part[1]):
				continue
			_beam(steel, pipes, [part[0], part[1], whole[2], whole[3]])
	steel.show(self, Paint.surface("metal", Color.WHITE, Color.WHITE), false, "Beams")
	pipes.show(self, Paint.surface("metal", Color.WHITE, Color.WHITE), false, "Pipes")

## The room that furniture and things to use take up: [floor space, bottom, top].
func _things() -> Array:
	var things := city.props.duplicate()
	for item in run.items:
		things.append([Looks.MODELS.get(item.kind, item.kind), item.position, roundi(item.rotation.y / PI * 2)])
	var found := []
	for thing in things:
		if Things.SIZE.has(thing[0]):
			found.append([Things.area(Things.SIZE[thing[0]], thing[1], thing[2]), thing[1].y + 0.1, thing[1].y + Things.SIZE[thing[0]][4]])
	return found

## Whether one of those stands where this line goes.
func _in_a_thing(from: Vector3, to: Vector3, things: Array) -> bool:
	for thing in things:
		if thing[0].has_point(Vector2(from.x, from.z)) and minf(from.y, to.y) < thing[2] and maxf(from.y, to.y) > thing[1]:
			return true
	return false

## Whether you would walk into it with your head.
func _in_the_way(from: Vector3, to: Vector3) -> bool:
	for i in int(from.distance_to(to)) + 1:
		var at := from.move_toward(to, i + 0.5)
		var tile := city._tile(at.x, at.z)
		for node in range(city.first[tile], city.first[tile] + city.many[tile]):
			var room: float = at.y - city.nodes[node].y
			if room > 0.4 and room < 2.1 and city.airy(at):
				return true
	return false

func _beam(steel: Sheet, pipes: Sheet, each: Array) -> void:
	if each[3]:
		pipes.pipe(each[0], each[1], each[2], Color(0.62, 0.36, 0.42))
		# A collar now and then.
		var many := int(each[0].distance_to(each[1]) / 3.5)
		var way: Vector3 = (each[1] - each[0]).normalized() * 0.09
		for i in many:
			var collar: Vector3 = each[0].lerp(each[1], (i + 0.5) / many)
			pipes.pipe(collar - way, collar + way, each[2] * 1.4, Color(0.42, 0.4, 0.55))
	else:
		steel.rope(each[0], each[1], each[2] * 1.4, Color(0.42, 0.4, 0.55))

## What makes a flight of its steps: a smooth plate under them, a plank along each side,
## and on the edge of every step a strip of steel with a thin line of light in front.
func _add_flights() -> void:
	var planks := Sheet.new()
	var plates := Sheet.new()
	var strips := [Sheet.new(), Sheet.new(), Sheet.new()]
	for i in city.flights.size():
		var flight := city.flights[i]
		var box := Rect2(flight.box)
		var up := Vector3(flight.way.x, 0, flight.way.y)
		var side := Vector3(absf(up.z), 0, absf(up.x))
		var long: float = (box.size * Vector2(flight.way).abs()).length()
		var wide: float = (box.size * Vector2(side.x, side.z)).length()
		var foot := Vector3(box.get_center().x, flight.from, box.get_center().y) - up * long / 2
		var rise: float = flight.to - flight.from
		var climb := up * long + Vector3.UP * rise
		var many := int(long) * STEPS
		var step := rise / many
		if flight.thin:
			# The plate starts where it comes out of the floor.
			var start := (UNDER + 0.02) / rise
			plates.quad(foot + climb * start - side * wide / 2 + Vector3.DOWN * UNDER, foot + climb * start + side * wide / 2 + Vector3.DOWN * UNDER, foot + climb + side * wide / 2 + Vector3.DOWN * UNDER, foot + climb - side * wide / 2 + Vector3.DOWN * UNDER, climb.cross(side).normalized() * signf(-climb.cross(side).y), Color(0.75, 0.75, 0.85))
			for way in [-1, 1]:
				var line: Vector3 = foot + side * way * (wide / 2 - 0.035)
				for part in city.parts(line + Vector3.UP * 0.1, line + climb + Vector3.UP * 0.1):
					planks.board(part[0] - Vector3.UP * 0.1, part[1] - Vector3.UP * 0.1, UNDER + 0.04, step / 2 + 0.05, 0.09, Color(0.4, 0.38, 0.54))
		for k in many:
			var edge := foot + up * (long * k / many) + Vector3.UP * (step * (k + 0.5))
			for part in city.parts(edge - side * (wide / 2 - 0.08) + Vector3.UP * 0.1, edge + side * (wide / 2 - 0.08) + Vector3.UP * 0.1, 0, true):
				var middle: Vector3 = (part[0] + part[1]) / 2 - Vector3.UP * 0.1
				var across: Vector3 = side * part[0].distance_to(part[1])
				planks.box(middle + up * 0.03 + Vector3.UP * 0.004, across + up.abs() * 0.06 + Vector3.UP * 0.012, Color(0.62, 0.6, 0.74))
				strips[i % 3].box(middle - up * 0.006 - Vector3.UP * 0.012, across + up.abs() * 0.016 + Vector3.UP * 0.022, Color.WHITE)
	planks.show(self, Paint.surface("metal", Color.WHITE, Color.WHITE), true, "Planks")
	plates.show(self, Sea.painted("wall_shutter"), true, "Plates")
	for i in 3:
		strips[i].show(self, Paint.glow(palette.neon[i], 0.1 if dark else 1.4), false, "Strips%d" % i)

## Lines of light along the edges of the galleries, and the names over the tunnels.
func _add_glows() -> void:
	var lines := {}
	for each in city.glows:
		var which: int = each[2] % palette.neon.size()
		if not lines.has(which):
			lines[which] = Sheet.new()
		for part in city.parts(each[0], each[1], 0.02):
			lines[which].rope(part[0], part[1], 0.09, Color.WHITE)
	for which in lines:
		lines[which].show(self, Paint.glow(palette.neon[which], 0.15 if dark else 4.0), false, "Lines%d" % which)
	var boards := Sheet.new()
	for tunnel in city.tunnels:
		for mouth in tunnel.mouths:
			# It tells you where the other end comes out.
			var there := Lang.t(city.halls[mouth.other].name)
			var out := Vector3(mouth.out.x, 0, mouth.out.y)
			var at: Vector3 = mouth.at + Vector3.UP * (4.0 if not mouth.flat else 4.45) - out * (0.35 if not mouth.flat else 1.32)
			var wide := there.length() * 0.36 + 0.6
			# Where the hall is round it hangs a little further in, and never in a wall.
			var side := out.cross(Vector3.UP)
			for i in 40:
				if _fits(at, side * wide / 2, 0.36, out * 0.1):
					break
				at -= out * 0.1
			boards.box(at, Vector3(0.12, 0.66, wide) if mouth.out.x else Vector3(wide, 0.66, 0.12), Color(0.10, 0.09, 0.15))
			for way in [-0.35, 0.35]:
				var top: Vector3 = at + side * wide * way + Vector3.UP * 0.33
				var up := city.ray(top, Vector3.UP, 5)
				if up.distance < 4.9:
					boards.rope(top, top + Vector3.UP * up.distance, 0.04, Color(0.3, 0.3, 0.4))
			# And from inside, where you are about to come out.
			words(Lang.t(city.halls[mouth.hall].name), at + out * 0.08, atan2(out.x, out.z), bright_of(palette.neon[mouth.hall % palette.neon.size()]), 0.0062 * minf(1, wide / (Lang.t(city.halls[mouth.hall].name).length() * 0.36 + 0.3)), city.halls[mouth.hall].name)
			words(there, at - out * 0.08, atan2(-out.x, -out.z), bright_of(palette.neon[mouth.other % palette.neon.size()]), 0.0062, city.halls[mouth.other].name)
	boards.show(self, Paint.surface("metal", Color.WHITE, Color.WHITE), false, "Names")

## Whether a flat thing of twice this size has air at all its corners, in front and behind.
func _fits(middle: Vector3, side: Vector3, high: float, out: Vector3) -> bool:
	for x in [-1, 0, 1]:
		for y in [-1, 1]:
			for z in [-1, 1]:
				if not city.airy(middle + side * x + Vector3.UP * high * y + out * z, 0.03):
					return false
	return true

func _add_props() -> void:
	var glows: Array = palette.neon
	for prop in city.props:
		var one := Models.make(prop[0], glows[prop[3] % glows.size()] if not dark else Color(0.1, 0.1, 0.12), [Color(0.55, 0.25, 0.3), Color(0.22, 0.42, 0.5), Color(0.5, 0.42, 0.25), Color(0.36, 0.28, 0.55)][prop[3] % 4])
		one.position = prop[1]
		one.rotation.y = prop[2] * PI / 2
		add_child(one)
		if prop[0] in ["fish_tank", "tank_tall"]:
			_fill_tank(one, prop[0] == "tank_tall")
	for each in city.lifts:
		var lift := Models.make("lift", glows[2 % glows.size()])
		add_child(lift)
		lifts.append(lift)
	var greens := {}
	for each in city.ornaments:
		if each[0] == "*tank":
			_add_great_tank(each[1], each[2])
		elif each[0] == "angler":
			var mascot := Models.make("angler", glows[1])
			mascot.scale = Vector3.ONE * each[2]
			mascot.position = each[1]
			mascot.rotation.y = each[3] * PI / 2
			mascot.visible = not dark
			for part in mascot.find_children("*", "MeshInstance3D", true, false):
				part.material_override = _hologram(glows[1], glows[0])
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				ghosts.append(part)
			add_child(mascot)
			mascots.append(mascot)
		else:
			if not greens.has(each[0]):
				greens[each[0]] = []
			greens[each[0]].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * each[2]), each[1]))
	for kind in greens:
		_many_of(Sea.mesh_of(kind), greens[kind])

func _many_of(mesh: Mesh, spots: Array) -> void:
	for group in Thin.groups(spots, 14):
		add_child(Thin.many(mesh, group, Paint.surface("plain", Color.WHITE, Color.WHITE)))

## The tank in the middle of the aquarium: as high as the hall, and something big lives in it.
func _add_great_tank(at: Vector3, wide: float) -> void:
	var high := 9.4
	var shape := CylinderMesh.new()
	shape.top_radius = wide
	shape.bottom_radius = wide
	shape.height = high
	shape.radial_segments = 40
	var glass := MeshInstance3D.new()
	glass.mesh = shape
	var paint := StandardMaterial3D.new()
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = Color(0.1, 0.55, 0.8, 0.22)
	paint.emission_enabled = true
	paint.emission = Color(0.0, 0.08, 0.14) if dark else Color(0.02, 0.2, 0.32)
	paint.roughness = 0.05
	glass.material_override = paint
	glass.position = at + Vector3.UP * high / 2
	ghosts.append(glass)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)
	var steel := Paint.surface("metal", Color.WHITE, Color.WHITE)
	for y in [0.12, City.UP - 0.15, high]:
		var ring := MeshInstance3D.new()
		var round := TorusMesh.new()
		round.inner_radius = wide - 0.16
		round.outer_radius = wide + 0.2
		round.rings = 40
		round.ring_segments = 6
		ring.mesh = round
		ring.material_override = steel
		ring.position = at + Vector3.UP * y
		add_child(ring)
	var weeds := []
	for i in 16:
		var spot := Vector2.from_angle(i * 2.4) * sqrt(i / 16.0) * (wide - 0.7)
		weeds.append(Transform3D(Basis(Vector3.UP, i) * Basis.from_scale(Vector3.ONE * (0.6 + 0.09 * (i * 5 % 7))), at + Vector3(spot.x, 0.05, spot.y)))
	_many_of(Sea.mesh_of("kelp"), weeds)
	for i in 17:
		var big := i == 0
		var one := Models.make("angler" if big else ["fish_orange", "fish_blue", "fish_pink", "fish_silver"][i % 4], palette.neon[0])
		one.scale = Vector3.ONE * (0.8 if big else 0.9 + 0.12 * (i % 5))
		add_child(one)
		swimmers.append({node = one, middle = at, wide = 2.3 if big else 1.3 + 0.18 * i, high = 4.2 if big else 1.0 + 0.47 * i, speed = 0.32 if big else (0.5 + 0.05 * (i % 6)) * (1 if i % 2 else -1), phase = i * 2.4})
	lamp(at + Vector3.UP * 4.4, Color(1, 0.12, 0.08) if dark else Color(0.2, 0.75, 1), 13, 0.8 if dark else 3.4)

func _hologram(colour: Color, other: Color) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = HOLOGRAM
	paint.set_shader_parameter("colour", colour)
	paint.set_shader_parameter("other", other)
	return paint

## Words on the walls, and adverts that hang in the air of the big halls.
func _add_boards() -> void:
	for i in city.words.size():
		var text := Lang.t(city.words[i][0])
		var at: Vector3 = city.words[i][1]
		var out := Vector3(city.words[i][2].x, 0, city.words[i][2].y)
		var big: bool = city.words[i][3]
		var colour: Color = palette.neon[i % palette.neon.size()]
		var turn := atan2(out.x, out.z)
		var side := out.cross(Vector3.UP)
		# No wider than the room that there is.
		var room := minf(city.ray(at + out * 0.1, side, 20).distance, city.ray(at + out * 0.1, -side, 20).distance) * 1.8
		var size := (0.012 if big else 0.0075) * clampf(room / (text.length() * (0.62 if big else 0.39) + 1.2), 0.3, 1.0)
		# It moves off the wall where the hall is round, and gets smaller if that does not help.
		var free: bool = city.ray(at - out * 0.05, -out, 6).distance > 3
		var depth := out * (0.05 if free else 0.02)
		for tries in 12:
			var wide: float = (text.length() * 0.62 + 1.2) * size / 0.024 if big else text.length() * 36 * size / 2
			var high: float = 0.95 * size / 0.012 if big else 36 * size
			var moved := range(0, 1 if free else 12).filter(func(k): return _fits(at + out * (0.05 + k * 0.1), side * wide, high, depth))
			if moved:
				at += out * moved[0] * 0.1
				break
			size *= 0.88
		words(text, at + out * 0.03, turn, bright_of(colour), size, city.words[i][0])
		if not big or dark:
			continue
		if free:
			words(text, at - out * 0.03, turn + PI, bright_of(colour), size, city.words[i][0])
		var sheet := MeshInstance3D.new()
		var plane := QuadMesh.new()
		plane.size = Vector2(text.length() * 0.62 + 1.2, 1.9) * size / 0.012
		sheet.mesh = plane
		sheet.position = at
		sheet.rotation.y = turn
		sheet.material_override = _hologram(colour, palette.neon[(i + 1) % palette.neon.size()])
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sheet)
		ghosts.append(sheet)
		lamp(at - Vector3.UP * 1.5 + out, colour, 12, 2.0)

func _fill_tank(on: Node3D, tall: bool) -> void:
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
	glass.position = Vector3.UP * (1.2 if tall else 1.24)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghosts.append(glass)
	on.add_child(glass)
	if not tall:
		for i in 5:
			var fish := Models.make(["fish_orange", "fish_blue", "fish_pink"][i % 3])
			fish.scale = Vector3.ONE * 0.7
			fish.position = Vector3(-1.1 + i * 0.5, 1.0 + 0.13 * (i * 3 % 5), 0.1 * (i % 3 - 1))
			fish.rotation.y = PI / 2 * (1 if i % 2 else -1)
			on.add_child(fish)

## Every sign is neon, and lights the street in front of it.
func _add_signs() -> void:
	var boards := Sheet.new()
	for i in city.rooms.size():
		var room := city.rooms[i]
		var box: Rect2i = room.box
		var out := Vector3(room.out.x, 0, room.out.y)
		var side := Vector3(absf(out.z), 0, absf(out.x))
		var long: float = box.size.x if out.z else box.size.y
		var deep: float = box.size.y if out.z else box.size.x
		var face := Vector3(box.position.x + box.size.x / 2.0, room.level, box.position.y + box.size.y / 2.0) + out * (deep / 2 + 1)
		# As a box that is so long, high and deep, whichever way the shop looks.
		var sized := func(along: float, high: float, thick: float) -> Vector3: return side * along + Vector3.UP * high + out.abs() * thick
		var turn := atan2(out.x, out.z)
		var colour: Color = palette.neon[i % palette.neon.size()]
		var second: Color = palette.neon[(i + 1) % palette.neon.size()]
		var middle := face + Vector3.UP * 3.85 + out * 0.09
		var called := Lang.t(SIGNS[(i + run.breach.number) % SIGNS.size()])
		var wide := minf(long - 0.6, called.length() * 0.52 + 1.2)
		boards.box(middle, sized.call(wide, 0.9, 0.14), Color(0.10, 0.09, 0.15))
		var name_of := words(called, middle + out * 0.08, turn, bright_of(colour), 0.0085 * minf(1, wide / (called.length() * 0.48 + 0.4)), SIGNS[(i + run.breach.number) % SIGNS.size()])
		# A tube around the board, and one on each side of the shop.
		var tubes := Sheet.new()
		for up in [-0.45, 0.45]:
			tubes.box(middle + Vector3.UP * up + out * 0.06, sized.call(wide, 0.06, 0.06), Color.WHITE)
		for way in [-1, 1]:
			tubes.box(middle + side * way * wide / 2 + out * 0.06, sized.call(0.06, 0.96, 0.06), Color.WHITE)
		# One in five has a loose wire.
		var loose := i % 5 == 2 and not dark
		var tube := _neon(tubes, second)
		var posts := Sheet.new()
		for way in [-1, 1]:
			posts.box(face + side * way * (long / 2 + 0.7) + Vector3.UP * 1.9 + out * 0.14, Vector3(0.08, 2.7, 0.08), Color.WHITE)
		_neon(posts, colour)
		# A tall sign that you can read as you walk along the shops.
		var blade := Lang.t(BLADES[(i * 5 + run.breach.number) % BLADES.size()])
		var tall := blade.length() * 0.44 + 0.2
		# On the side where nobody bumps into it: stairs may lead past a shop.
		for way: int in ([1, -1] if i % 2 else [-1, 1]):
			var at := face + side * (long / 2 + 0.3) * way + Vector3.UP * (4.25 - tall / 2) + out * 0.62
			var low := at - Vector3.UP * (tall / 2 - 0.1)
			if [-0.3, 0.0, 0.4, 0.8].any(func(off): return low.y - city.top_under(low + out * off) < 1.9 or low.y - city.top_under(low + out * off + side * 0.5) < 1.9 or low.y - city.top_under(low + out * off - side * 0.5) < 1.9):
				continue
			boards.box(at, sized.call(0.1, tall, 0.62), Color(0.10, 0.09, 0.15))
			var rim := Sheet.new()
			rim.box(at + out * 0.33, sized.call(0.12, tall, 0.05), Color.WHITE)
			_neon(rim, colour)
			for face_way in [-1, 1]:
				words("\n".join(blade.split("")), at + side * face_way * 0.06, atan2(side.x * face_way, side.z * face_way), bright_of(second), 0.0068, BLADES[(i * 5 + run.breach.number) % BLADES.size()])
			break
		if not dark:
			lamp(middle + out * 1.7 - Vector3.UP * 0.35, colour, 10, 3.4)
			signs.append({at = middle, colour = colour})
			if loose:
				tube.material_override = tube.get_active_material(0).duplicate()
				faulty.append({paint = tube.material_override, full = tube.material_override.albedo_color, lamp = lamps.size() - 1, words = name_of, colour = name_of.modulate, phase = i * 3.7})
	boards.show(self, Paint.surface("metal", Color.WHITE, Color.WHITE), false, "Boards")

func _neon(tubes: Sheet, colour: Color) -> MeshInstance3D:
	return tubes.show(self, Paint.glow(colour, 0.15 if dark else 5.0), false, "Neon")

## Brighter than white can be, so that it glows.
func bright_of(colour: Color) -> Color:
	return colour.darkened(0.75) if dark else Color(colour.r * 2.2 + 0.25, colour.g * 2.2 + 0.25, colour.b * 2.2 + 0.25)

## After a change of language. No sign gets wider than it was.
func speak() -> void:
	for label: Label3D in find_children("*", "Label3D", true, false):
		var words := Lang.t(label.get_meta("english"))
		label.pixel_size = label.get_meta("size") * minf(1, float(label.get_meta("letters")) / words.length())
		label.text = "\n".join(words.split("")) if "\n" in label.text else words

## english: what these words are in the code.
func words(text: String, at: Vector3, turn: float, colour: Color, size: float, english: String, on: Node3D = self) -> Label3D:
	var label := Label3D.new()
	label.set_meta("english", english)
	label.set_meta("size", size)
	label.set_meta("letters", Lang.t(english).length())
	label.text = text
	label.font = Menu.the_font()
	label.font_size = 64
	label.outline_size = 0
	label.pixel_size = size
	label.modulate = colour
	label.position = at
	label.rotation.y = turn
	label.double_sided = false
	# Solid letters, so that the water behind a window hides them.
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	on.add_child(label)
	return label

## True if what hangs down so far from here is above the heads of everyone who can walk near it.
func _over_your_head(spot: Vector3, down: float) -> bool:
	for step: Vector3 in [Vector3.ZERO, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		if spot.y - down - city.top_under(spot + step * 1.1) < 2.3:
			return false
	return true

## Every doorway has a sign above it that you must be able to read.
func _before_a_sign(spot: Vector3) -> bool:
	for tunnel in city.tunnels:
		for mouth in tunnel.mouths:
			if absf(mouth.at.y + 3 - spot.y) < 3 and Vector2(mouth.at.x - spot.x, mouth.at.z - spot.z).length() < 3.5:
				return true
	return false

## Lines of lanterns, laundry and cables from one side of a hall to the other.
func _add_cables() -> void:
	var rope := Sheet.new()
	var cloths := Sheet.new()
	for at in city.cables.size():
		var a: Vector3 = city.cables[at][0]
		var b: Vector3 = city.cables[at][1]
		var side := (b - a).normalized().cross(Vector3.UP)
		var long := a.distance_to(b)
		var many := maxi(4, int(long / 1.75))
		var before := Vector3.ZERO
		for i in many + 1:
			var part := float(i) / many
			var spot := a.lerp(b, part) + side * sin(part * 5 + a.x) * 0.3 - Vector3.UP * sin(part * PI) * minf(1.1, long * 0.05)
			if i > 0:
				for piece in city.parts(before, spot, 0.02, true):
					rope.rope(piece[0], piece[1], 0.05, Color(0.15, 0.12, 0.2))
			before = spot
			if i == 0 or i == many or not _fits(spot - Vector3.UP * 0.8, side.normalized().cross(Vector3.UP) * 0.5, 0.75, side.normalized() * 0.3):
				continue
			if not _over_your_head(spot, 1.35) or _before_a_sign(spot):
				continue
			if not city.cables[at][2]:
				if i % 3 == 2:
					var one := Models.make("lantern", palette.neon[(at + i) % palette.neon.size()] if not dark else Color(0.1, 0.1, 0.12))
					one.position = spot - Vector3.UP * 0.8
					add_child(one)
			elif i % 4 != 0:
				var colour: Color = [Color(0.5, 0.2, 0.32), Color(0.42, 0.4, 0.5), Color(0.2, 0.3, 0.55), Color(0.3, 0.2, 0.45)][i % 4]
				cloths.box(spot - Vector3.UP * 0.6, Vector3(0.9 if absf(side.x) < 0.5 else 0.04, 1.1 + 0.2 * (i % 3), 0.04 if absf(side.x) < 0.5 else 0.9), colour)
	rope.show(self, Paint.surface("rubber", Color.WHITE, Color.WHITE), true, "Cables")
	cloths.show(self, Paint.surface("cloth", Color.WHITE, Color.WHITE), true, "Laundry")
	# Ivy over the edges of the galleries, in a few thick bunches.
	var ivy := []
	for each in city.glows:
		var long: float = each[0].distance_to(each[1])
		if absf(fposmod(each[0].y, City.UP) - City.UP + 0.15) > 0.01 or long < 7:
			continue
		var way: Vector3 = (each[1] - each[0]) / long
		for i in int(long / 6):
			if rng.randf() < 0.65:
				var middle: float = (i + rng.randf_range(0.2, 0.8)) * 6
				for k in 3:
					var spot: Vector3 = each[0] + way * (middle + (k - 1) * 0.42) + Vector3.UP * 0.1
					if city.depth(spot) > 0.7 and city.ray(spot - Vector3.UP * 0.4, Vector3.DOWN, 9).distance > 3.6:
						ivy.append(Transform3D(Basis(Vector3.UP, rng.randi() % 4 * PI / 2) * Basis.from_scale(Vector3(1, rng.randf_range(0.6, 1.15), 1)), spot))
	if ivy:
		_many_of(Sea.mesh_of("ivy"), ivy)

func _add_lamps() -> void:
	# When the power is cut, only the red lamps of the emergency lines still burn.
	var spare := Color(1, 0.12, 0.08)
	for room in city.rooms:
		var box: Rect2i = room.box
		var middle := Vector3(box.position.x + box.size.x / 2.0, room.level + 3.7, box.position.y + box.size.y / 2.0)
		var colour: Color = spare if dark else palette.neon[(room.index + 1) % palette.neon.size()].lerp(Color(1, 0.8, 0.7), 0.25)
		lamp(middle, colour, 11, 0.9 if dark else 3.0)
		var strip := Sheet.new()
		strip.box(middle + Vector3.UP * 0.85, Vector3(3, 0.12, 0.35) if room.out.y else Vector3(0.35, 0.12, 3), Color.WHITE)
		strip.show(self, Paint.glow(colour, 1.0 if dark else 3.0), false, "ShopLight")
	for each in city.lamps:
		# Deep water throws its own colour on the walls.
		var colour: Color = spare if dark else (Color(0.05, 0.9, 0.8) if each[0].y < 0 else palette.neon[each[1] % palette.neon.size()])
		lamp(each[0], colour, each[2], 0.8 if dark else each[3])
	lamp(city.dock + Vector3(0, 3, 0), Color(0.4, 1, 0.85), 12, 3.0)
	for item in run.items:
		if item.goal or item.kind in ["idol", "bench", "vault"]:
			lamp(item.position + Vector3.UP * 2.5, Color(1, 0.65, 0.25) if item.goal else Color(0.9, 0.5, 0.9), 7, 2.4)

## What the puddles and the steel show again: one picture from the middle of each hall, taken when you arrive.
func _add_mirrors() -> void:
	for shell in city.shells:
		if shell.kind != "hall":
			continue
		var size := Capsules.bounds(shell)
		var probe := ReflectionProbe.new()
		probe.position = size.get_center()
		probe.size = size.size
		probe.origin_offset = _airy_middle(probe.position) - probe.position
		probe.box_projection = true
		probe.interior = true
		probe.ambient_mode = ReflectionProbe.AMBIENT_COLOR
		probe.max_distance = 45
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
		add_child(probe)
		mirrors.append(probe)
	_light_mirrors()

## Somewhere over your head near the middle of a hall, with air around it.
func _airy_middle(middle: Vector3) -> Vector3:
	for far in 12:
		for i in 6:
			var at := Vector3(middle.x, 2.9, middle.z) + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 6) * far
			if city.airy(at, 1) and city.airy(at + Vector3.UP * 0.8, 1) and city.airy(at - Vector3.UP * 0.8, 1):
				return at
	return middle

## The mirrors have an ambient light of their own, which has to be the same as that of the market.
func _light_mirrors() -> void:
	for probe in mirrors:
		probe.visible = Video.now.detail != "low"
		probe.ambient_color = environment.ambient_light_color
		probe.ambient_color_energy = environment.ambient_light_energy

const LAMPS := 1.35

func lamp(at: Vector3, colour: Color, reach: float, power: float) -> void:
	var made := OmniLight3D.new()
	made.position = at
	made.light_color = colour
	made.omni_range = reach
	made.light_energy = power * LAMPS
	made.light_specular = 0.6
	# Pools of light, with dark between them.
	made.omni_attenuation = 1.3
	made.distance_fade_enabled = true
	made.distance_fade_begin = Video.DETAIL[Video.now.detail][1]
	made.distance_fade_length = 15
	add_child(made)
	lamps.append(made)
	bright.append(power * LAMPS)

## The video settings have changed.
func on_video() -> void:
	for each in lamps:
		each.distance_fade_begin = Video.DETAIL[Video.now.detail][1]
	street.on_video()
	_light_mirrors()

## Through this much water nothing is left of what lies behind it.
const SIGHT := 22.0

## Places for small schools of fish: {middle, how wide they circle}, clear of every hull.
func _schools() -> Array:
	var found := []
	for shell in city.shells:
		if shell.kind != "hall":
			continue
		var middle: Vector3 = (shell.a + shell.b) / 2
		if shell.has("half"):
			found.append([Vector3(middle.x, shell.a.y + shell.half.y + 2.5, middle.z), 5.0])
		elif shell.r > 9:
			found.append([Vector3(middle.x, 9, middle.z), sqrt(shell.r * shell.r - 49) + 2.8] if shell.a == shell.b else [Vector3(middle.x, shell.a.y + shell.r + 2.8, middle.z), 6.0])
	# Up, over whatever is in the way.
	for each in found:
		while not _free_ring(each[0], each[1]):
			each[0].y += 0.5
	return found

func _free_ring(middle: Vector3, wide: float) -> bool:
	for i in 32:
		var at := middle + Vector3(cos(i * TAU / 32), 0, sin(i * TAU / 32)) * wide
		if city.shells.any(func(shell): return City.within(shell, at) > -2.3):
			return false
	return true

func _add_sky() -> void:
	sea = Sea.new()
	add_child(sea)
	sea.start({seed = 5, floor = -7.0, middle = Vector3(City.WIDE / 2.0, 5, City.DEEP / 2.0), keep_out = Rect2(0, 0, City.WIDE, City.DEEP), nearest = city.gap, reach = 90.0, plants = 200, bubbles = 14, fish = 0, air = false, sight = SIGHT,
		near_fish = _schools()})
	environment = Night.air(palette.fog, palette.ambient, true)
	if dark:
		environment.ambient_light_energy = 0.14
	calm = environment.ambient_light_energy
	environment.fog_depth_begin = FOG_NEAR
	environment.fog_depth_end = 150
	environment.fog_density = 0.85
	# The air is damp enough to see the light in it.
	environment.volumetric_fog_density = 0.011
	environment.volumetric_fog_albedo = Color(0.8, 0.8, 0.9)
	environment.volumetric_fog_ambient_inject = 0.0
	environment.volumetric_fog_length = 60
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	add_to_group("video")
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-66, 38, 0)
	sun.light_color = Color(0.4, 0.55, 1)
	# So weak that nobody ever saw its shadows, which cost as much as everything else together.
	sun.light_energy = 0.12
	add_child(sun)

func _add_water() -> void:
	water = MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(City.WIDE - 1, City.DEEP - 1)
	water.mesh = sheet
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = WATER_SHADER
	# Before the panes, so that they hide the canals of other halls.
	paint.render_priority = -2
	paint.set_shader_parameter("tint", palette.water)
	paint.set_shader_parameter("shine", palette.shine)
	var from := PackedVector4Array()
	var to := PackedVector4Array()
	for shell in city.shells:
		from.append(Capsules.first(shell))
		to.append(Capsules.second(shell))
	assert(from.size() <= 56)
	paint.set_shader_parameter("shells", from.size())
	from.resize(56)
	to.resize(56)
	paint.set_shader_parameter("shell_a", from)
	paint.set_shader_parameter("shell_b", to)
	water.material_override = paint
	water.position = Vector3(City.WIDE / 2.0, run.water, City.DEEP / 2.0)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

func _add_submarine() -> void:
	var sub := submarine(Data.SKINS[run.save.data.skin])
	var out := city.dock.z
	# Where the wall is, behind whoever steps out.
	var door: float = city.dock.x - city.ray(city.dock + Vector3.UP * 1.4, Vector3.LEFT, 20).distance
	sub.position = Vector3(door - 4.95, City.UP + 1.4, out)
	add_child(sub)
	# A short pipe through the glass, closed with a round door.
	var pipe := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius = 1.35
	shape.bottom_radius = 1.35
	shape.height = 3.6
	shape.radial_segments = 24
	pipe.mesh = shape
	pipe.rotation.z = PI / 2
	pipe.position = Vector3(door - 1.75, City.UP + 1.4, out)
	pipe.material_override = Sea.painted("wall_shutter", Color(0.6, 0.55, 0.75))
	add_child(pipe)
	for each in [[1.35, 0.16, null], [1.05, 0.05, Color(0.4, 1, 0.85)], [0.35, 0.05, Color(0.4, 1, 0.85)]]:
		var ring := MeshInstance3D.new()
		var round := TorusMesh.new()
		round.inner_radius = each[0] - each[1]
		round.outer_radius = each[0] + each[1]
		round.rings = 28
		round.ring_segments = 6
		ring.mesh = round
		ring.rotation.z = PI / 2
		ring.position = Vector3(door + 0.07, City.UP + 1.4, out)
		ring.material_override = Paint.surface("metal", Color.WHITE, Color.WHITE) if each[2] == null else Paint.glow(each[2], 2.4)
		add_child(ring)
	var sign := Vector3(door + 0.4, City.UP + 3.2, out)
	while sign.x < door + 4 and not _fits(sign, Vector3(0, 0, 1.4), 0.3, Vector3(0.1, 0, 0)):
		sign.x += 0.1
	words(Lang.t("WAY OUT"), sign, PI / 2, Color(0.4, 1, 0.85), 0.009, "WAY OUT")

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
	fall.emission_box_extents = Vector3(city.leak.size.x / 2, 0.4, city.leak.size.y / 2)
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
	var middle := Vector3(city.leak.get_center().x, 6, city.leak.get_center().y)
	var top := city.shells.filter(func(shell): return shell.kind == "hall" and City.within(shell, middle) > 0)
	rain.position = Vector3(middle.x, top[0].a.y + (top[0].half.y if top[0].has("half") else top[0].r) - 1.6, middle.z)
	add_child(rain)

## Whether the straight line between two places stays indoors.
func dry_between(from: Vector3, to: Vector3) -> bool:
	var steps := maxi(1, ceili(from.distance_to(to) / 1.5))
	for i in range(1, steps):
		var at := from.lerp(to, float(i) / steps)
		if not city.shells.any(func(shell): return City.within(shell, at) > -0.3):
			return false
	return true

## A boss in its second form turns off the lights, or fills the hall with mist.
func _change_air(delta: float) -> void:
	var want := 1.0 if run.arena.has("dark") else 0.0
	if gloom != want:
		gloom = move_toward(gloom, want, delta * 1.6)
		# Lamps do not go out evenly.
		var flicker := 1.0 if gloom in [0.0, 1.0] else (0.35 + 0.65 * randf())
		for i in lamps.size():
			lamps[i].light_energy = bright[i] * lerpf(1, 0.07, gloom) * flicker
		environment.ambient_light_energy = calm * lerpf(1, 0.2, gloom)
		_light_mirrors()
	want = 1.0 if run.arena.has("mist") else 0.0
	if mist != want:
		mist = move_toward(mist, want, delta * 0.7)
		if not was_under:
			environment.fog_light_color = (palette.fog * 0.6).lerp(Color(0.05, 0.22, 0.16), mist)

## How much light a loose wire lets through: mostly all of it, and then it stutters.
static func stutter(time: float, phase: float) -> float:
	if fposmod(time * 0.21 + phase, 1.0) < 0.72:
		return 1.0
	return 0.12 if hash(int(time * 17) + int(phase * 100)) % 3 else 0.9

func _crackle(now: float) -> void:
	for each in faulty:
		var much := stutter(now, each.phase)
		if each.get("much") == much:
			continue
		each.much = much
		each.paint.albedo_color = each.full * much
		each.words.modulate = Color(each.colour * maxf(0.2, much), 1)
		if gloom == 0:
			lamps[each.lamp].light_energy = bright[each.lamp] * much

func _process(delta: float) -> void:
	# The panes cannot hide what is see-through itself. One of them every second frame is enough.
	var eye := get_viewport().get_camera_3d()
	if eye and not ghosts.is_empty() and Engine.get_process_frames() % 2 == 0:
		ghost = (ghost + 1) % ghosts.size()
		var one := ghosts[ghost]
		one.visible = eye.global_position.distance_to(one.global_position) < 6 or dry_between(eye.global_position, one.global_position)
	water.position.y = run.water
	capsules.glass.set_shader_parameter("level", run.water)
	var now := run.clock.elapsed()
	for i in lifts.size():
		lifts[i].position = city.lift_middle(i) + Vector3.UP * 0.01
	for each in mascots:
		each.rotation.x = sin(now * 0.6) * 0.05
		each.rotation.z = sin(now * 0.4) * 0.05
	for each in swimmers:
		var turn: float = now * each.speed + each.phase
		each.node.position = each.middle + Vector3(cos(turn) * each.wide, each.high + sin(now * 0.5 + each.phase) * 0.3, sin(turn) * each.wide)
		each.node.rotation.y = -turn + (PI if each.speed > 0 else 0.0)
	for item in run.items:
		if item.kind in ["chip", "gun", "health", "creature"]:
			item.look.rotation.y += delta * 1.6
			item.look.position.y = sin(run.clock.elapsed() * 2 + item.position.x) * 0.08
	if beast:
		var angle := run.clock.elapsed() * 0.09
		beast.position = Vector3(City.WIDE / 2.0 + cos(angle) * 78, 20 + sin(angle * 3) * 5, City.DEEP / 2.0 + sin(angle) * 66)
		beast.rotation.y = -angle + PI
	if rain:
		rain.emitting = run.acid
	if run.clock.broken():
		environment.fog_light_color = environment.fog_light_color.lerp(Color(0.6, 0.08, 0.1), delta * 0.2)
		environment.ambient_light_color = environment.ambient_light_color.lerp(Color(1, 0.45, 0.45), delta * 0.1)
		_light_mirrors()
	_change_air(delta)
	_crackle(now)
	var under := run.under_water()
	if under != was_under:
		was_under = under
		environment.fog_light_color = Color(0.0, 0.24, 0.3) if under else palette.fog * 0.6
	if run.player.blind > 0:
		environment.fog_depth_begin = 0
		environment.fog_depth_end = 9
	elif under:
		environment.fog_depth_begin = 1
		environment.fog_depth_end = 34
	elif mist > 0:
		environment.fog_depth_begin = lerpf(FOG_NEAR, 1.5, mist)
		environment.fog_depth_end = lerpf(150, 13, sqrt(mist))
	else:
		environment.fog_depth_begin = FOG_NEAR
		environment.fog_depth_end = move_toward(environment.fog_depth_end, 150, 90 * delta)
