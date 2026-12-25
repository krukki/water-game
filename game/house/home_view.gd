class_name HomeView
extends Node3D
## How the ocean house looks: rooms, furniture, plants, the sea outside, and everyone who lives there.

const HIGH := 4.6
const DOOR := 3.4
## The glass roof over the pool.
const SKYLIGHT := Rect2(-7, -6.4, 14, 11)
## Model, place, turn, and glow. The things you use are in House.STATIONS.
const FURNITURE := [
	["sofa", Vector3(11.1, 0, 0), -PI / 2, Color(1, 0.4, 0.7)],
	["jukebox", Vector3(-10.8, 0, 7.5), PI, Color(1, 0.7, 0.3)],
	["vending", Vector3(11.3, 0, 7.5), PI, Color(0.4, 1, 0.9)],
	["fridge", Vector3(10.2, 0, 7.5), PI, Color(0.5, 1, 0.6)],
	["arcade", Vector3(-11.5, 0, 0.95), PI / 2, Color(0.4, 0.9, 1)],
	["planter", Vector3(-11.4, 0, -0.75), 0.4, Color(1, 0.4, 0.8)],
	["planter", Vector3(11.3, 0, -7.2), 1.4, Color(1, 0.4, 0.8)],
	["tank_tall", Vector3(-11.2, 0, -7.2), 0.8, Color(0.5, 1, 0.5)],
	["planter", Vector3(-4.2, 0, 7.3), 2.0, Color(1, 0.4, 0.8)],
	["planter", Vector3(4.2, 0, 7.3), 0.9, Color(1, 0.4, 0.8)],
]
## What stands in each room once it is repaired: model, place, turn, glow.
const ROOMS := {
	"den": [["terminal", Vector3(-15.9, 0, -4), PI / 2, Color(0.35, 1, 0.55)], ["arcade", Vector3(-16.4, 0, -2.2), PI / 2, Color(1, 0.4, 0.9)], ["tank_tall", Vector3(-16.4, 0, -5.9), 0.5, Color(0.4, 1, 0.5)]],
	"workshop": [["bench", Vector3(-16.0, 0, 4), PI / 2, Color(1, 0.85, 0.35)], ["shelf", Vector3(-14.2, 0, 6.1), PI, Color(1, 0.8, 0.4)]],
	"range": [["table", Vector3(15.6, 0, -4), PI / 2, Color(1, 0.4, 0.3)]],
	"crew": [["bed", Vector3(15.8, 0, 5.8), PI, Color(0.5, 0.8, 1)], ["washer", Vector3(16.4, 0, 2.2), -PI / 2, Color(0.4, 0.9, 1)], ["table", Vector3(16.2, 0, 4), PI / 2, Color(1, 0.8, 0.4)]],
	"aquarium": [["fish_tank", Vector3(-6.5, 0, 12.4), PI, Color(0.3, 0.9, 1)], ["tank_tall", Vector3(-4.1, 0, 12.5), 0.3, Color(0.4, 1, 0.8)], ["tank_tall", Vector3(-8.9, 0, 12.5), 2.3, Color(0.4, 1, 0.8)]],
	"trophies": [],
}

## The water outside.
const WATER := Color(0.03, 0.13, 0.26)
const PANE := "
shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
" + Sea.MURK + "
void fragment() {
	float murk = murk_to(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX);
	float all = 1.0 - (1.0 - murk) * 0.95;
	ALBEDO = vec3(0.5, 1.0, 1.0) * 0.05 / all;
	EMISSION = murk_colour(VERTEX, INV_VIEW_MATRIX) * murk * 0.95 / all;
	ROUGHNESS = 0.04;
	SPECULAR = 0.6 * 0.05 / all;
	ALPHA = all;
}"

var save: Save
var sheets := {}
var sea: Sea
var board: BreachBoard
var cards: Array[Node3D]:
	get: return board.cards
var picked: int:
	get: return board.picked
	set(value): board.picked = value
var chair := {}
## Your diver, seen when you sit down.
var me: Rig
## Your diver on the turntable by the mirror.
var double: Rig
var wall_clock: Label3D
var sub: Node3D
var rooms := {}
var shutters := {}
var people := Node3D.new()
var rigs: Array[Rig] = []
var pets: Array[Node3D] = []
var sparks: GPUParticles3D
var welder: OmniLight3D
## Seconds of work the arm still has to do.
var working := 0.0
var recline := 0.0
var spin := 0.0
var clock := 0.0
var rng := RandomNumberGenerator.new()

func build(from: Save) -> void:
	save = from
	rng.seed = 4
	add_child(people)
	_add_sea()
	_add_shell()
	_add_pool()
	_add_lamps()
	_add_furniture()
	_add_green()
	for name in sheets:
		sheets[name].show(self, Sea.painted(name.get_slice(":", 0), Color(name.get_slice(":", 1)) if ":" in name else Color.WHITE))
	sheets.clear()

## Everything painted with one texture ends up in one mesh.
func _sheet(name: String) -> Sheet:
	if not sheets.has(name):
		sheets[name] = Sheet.new()
	return sheets[name]

func _box(name: String, from: Vector3, to: Vector3, scale := 3.0) -> void:
	_sheet(name).box((from + to) / 2, to - from, Color.WHITE, scale)

func _glowing(from: Vector3, to: Vector3, colour: Color, power := 1.6) -> void:
	var one := Sheet.new()
	one.box((from + to) / 2, to - from, Color.WHITE)
	one.show(self, Paint.glow(colour, power), false)

func _add_sea() -> void:
	sea = Sea.new()
	add_child(sea)
	sea.start({seed = 12, floor = -3.4, middle = Vector3(0, 0, 0), keep_out = Rect2(-18, -10, 36, 24), reach = 105.0, plants = 170, bubbles = 11, fish = 1.25, front = Vector3(0, 0, -1), pass_high = 3.0})
	for each in [["wreck", Vector3(-19, 0, -36), 0.7, 1.35], ["sea_lamp", Vector3(-5, 0, -13), 0.0, 1.0], ["sea_lamp", Vector3(4.5, 0, -17), PI, 1.0], ["sea_lamp", Vector3(-7, 0, -23), 0.4, 1.0], ["sea_lamp", Vector3(9, 0, -28), PI, 1.0], ["statue", Vector3(15, 0, -21), 0.35, 1.9]]:
		var one := Models.make(each[0], Color(1, 0.8, 0.5))
		one.position = Vector3(each[1].x, sea.height_at(each[1].x, each[1].z) - 0.1, each[1].z)
		one.rotation.y = each[2]
		one.scale = Vector3.ONE * each[3]
		sea.add_child(one)
		if each[0] == "sea_lamp":
			_lamp(one.position + Vector3(0.8 * cos(each[2]), 3.2, 0), Color(1, 0.85, 0.55), 10, 2.2)
	sea.add_city(Rect2(-85, -98, 170, 28), 34)

func _add_shell() -> void:
	# Floors. The big room goes around the pool.
	var pool := House.POOL
	for part: Rect2 in [Rect2(-12, -8, pool.position.x + 12, 16), Rect2(pool.end.x, -8, 12 - pool.end.x, 16), Rect2(pool.position.x, -8, pool.size.x, pool.position.y + 8), Rect2(pool.position.x, pool.end.y, pool.size.x, 8 - pool.end.y)]:
		_floor("floor_wood", part)
	_floor("floor_octagon", Rect2(-17, -6.5, 5, 5))
	_floor("floor_grate", Rect2(-17, 1.5, 5, 5))
	_floor("floor_street", Rect2(12, -6.5, 5, 5))
	_floor("floor_carpet", Rect2(12, 1.5, 5, 5))
	_floor("floor_marble", Rect2(-9.5, 8, 6, 5))
	_floor("floor_carpet", Rect2(3.5, 8, 6, 5))
	# Rugs.
	_box("floor_carpet", Vector3(-3.2, 0, 4.95), Vector3(3.2, 0.025, 7.0), 2.0)
	_box("floor_octagon_hot", Vector3(-9.4, 0, -7.6), Vector3(-5.6, 0.03, -3.6), 2.0)
	# The roof, with three round windows over the basin.
	var hole := SKYLIGHT
	for part: Rect2 in [Rect2(-12.2, -8.2, hole.position.x + 12.2, 16.4), Rect2(hole.end.x, -8.2, 12.2 - hole.end.x, 16.4), Rect2(hole.position.x, -8.2, hole.size.x, hole.position.y + 8.2), Rect2(hole.position.x, hole.end.y, hole.size.x, 8.2 - hole.end.y),
			Rect2(-17.2, -6.7, 5, 13.4), Rect2(12.2, -6.7, 5, 13.4), Rect2(-9.7, 8.2, 19.4, 5)]:
		_box("ceiling", Vector3(part.position.x, HIGH, part.position.y), Vector3(part.end.x, HIGH + 0.25, part.end.y))
	var wide := hole.size.x / 2
	for half in [-1.0, 1.0]:
		for x in [-0.5, 0.5]:
			_round_window("ceiling", Vector3(x * wide, HIGH + 0.12, hole.get_center().y + half * hole.size.y / 4), Vector2(wide, hole.size.y / 2), 2.4, true)
	# Beams at both ends of the glass, with moss on them.
	for z in [-7.3, 6.4]:
		_box("wood", Vector3(-12, HIGH - 0.35, z - 0.2), Vector3(12, HIGH, z + 0.2), 2.0)
	for x in [-9.6, 9.6]:
		_box("wood", Vector3(x - 0.2, HIGH - 0.35, -8), Vector3(x + 0.2, HIGH, 8), 2.0)
	# The north side: five round windows on the sea.
	_box("wall_scales", Vector3(-12.2, -0.2, -8.25), Vector3(12.2, 0.45, -8.0))
	_box("wood", Vector3(-12.2, 0.45, -8.35), Vector3(12.2, 0.55, -7.75), 2.0)
	_box("wall_lilac", Vector3(-12.2, 4.15, -8.25), Vector3(12.2, HIGH, -8.0))
	for i in 5:
		_round_window("wall_lilac", Vector3(-9.76 + i * 4.88, 2.35, -8.12), Vector2(4.88, 3.6), 1.62, false)
	# East and west walls, with a round window in the middle of each.
	for side in [-1.0, 1.0]:
		for part in [[-8.0, -6.5], [6.5, 8.0]]:
			_wall(Vector3(side * 12.1, 0, part[0]), Vector3(side * 12.1, HIGH, part[1]))
		for part in [[-1.5, -0.85, 0, HIGH], [0.85, 1.5, 0, HIGH], [-0.85, 0.85, 0, 1.55], [-0.85, 0.85, 3.25, HIGH]]:
			_wall(Vector3(side * 12.1, part[2], part[0]), Vector3(side * 12.1, part[3], part[1]))
		var hoop := Models.make("porthole")
		hoop.position = Vector3(side * 11.98, 2.4, 0)
		hoop.rotation.y = -side * PI / 2
		add_child(hoop)
		_pane(Vector3(side * 12.1, 2.4, 0), Vector3(0.02, 1.7, 1.7))
		for z in [-4.0, 4.0]:
			_wall(Vector3(side * 12.1, DOOR, z - 2.5), Vector3(side * 12.1, HIGH, z + 2.5))
			_frame(Vector3(side * 12.0, 0, z), true, 2.5)
	for part in [[-12.0, -9.5], [-3.5, 3.5], [9.5, 12.0]]:
		_wall(Vector3(part[0], 0, 8.1), Vector3(part[1], HIGH, 8.1))
	for x in [-6.5, 6.5]:
		_wall(Vector3(x - 3, DOOR, 8.1), Vector3(x + 3, HIGH, 8.1))
		_frame(Vector3(x, 0, 8.0), false, 3.0)
	# The six side rooms, each with its own paper.
	for room in [["wall_lime", -1, -6.5], ["wall_brick", -1, 1.5], ["wall_concrete", 1, -6.5], ["wall_orange", 1, 1.5]]:
		var x0 := 12.2 if room[1] > 0 else -17.2
		_box(room[0], Vector3(x0, 0, room[2] - 0.1), Vector3(x0 + 5, HIGH, room[2]))
		_box(room[0], Vector3(x0, 0, room[2] + 5), Vector3(x0 + 5, HIGH, room[2] + 5.1))
		var out: float = room[1] * 17.1
		_box(room[0], Vector3(out - 0.1, 0, room[2]), Vector3(out + 0.1, HIGH, room[2] + 5))
	for room in [["wall_marble", -9.5], ["wall_flesh", 3.5]]:
		_box(room[0], Vector3(room[1] - 0.1, 0, 8.2), Vector3(room[1], HIGH, 13))
		_box(room[0], Vector3(room[1] + 6, 0, 8.2), Vector3(room[1] + 6.1, HIGH, 13))
		_box(room[0], Vector3(room[1], 0, 13), Vector3(room[1] + 6, HIGH, 13.2))
	# Pipes along the ceiling.
	var pipes := _sheet("metal")
	for each in [[7.75, 4.35, 0.14, Color(0.9, 0.35, 0.25)], [7.6, 4.12, 0.1, Color(0.3, 0.8, 0.8)]]:
		pipes.rope(Vector3(-12, each[1], each[0]), Vector3(12, each[1], each[0]), each[2], each[3])
	for x in [-11.8, 11.8]:
		pipes.rope(Vector3(x, 4.3, -7.9), Vector3(x, 4.3, 7.9), 0.16, Color(0.95, 0.75, 0.3))

func _floor(name: String, part: Rect2) -> void:
	_sheet(name).box(Vector3(part.get_center().x, -0.1, part.get_center().y), Vector3(part.size.x, 0.2, part.size.y), Color.WHITE, 3.0)

## A wall of the big room: scales below, a brass line, paper above.
func _wall(from: Vector3, to: Vector3) -> void:
	var thick := Vector3(0.1, 0, 0) if from.x == to.x else Vector3(0, 0, 0.1)
	if from.y < 1.0:
		var top := minf(1.0, to.y)
		_box("wall_scales", from - thick, Vector3(to.x, top, to.z) + thick)
		if to.y > 1.0:
			_box("plate:f0a040ff", Vector3(from.x, 1.0, from.z) - thick * 1.3, Vector3(to.x, 1.08, to.z) + thick * 1.3, 1.5)
			from.y = 1.08
	if to.y > 1.0:
		_box("wall_lilac", from - thick, to + thick)

func _frame(at: Vector3, on_side: bool, half: float) -> void:
	for way in [-1, 1]:
		var post := at + (Vector3(0, 0, way * half) if on_side else Vector3(way * half, 0, 0))
		_box("plate:f0a040ff", post - Vector3(0.17, 0, 0.17), post + Vector3(0.17, DOOR, 0.17), 1.5)
	var reach := Vector3(0.17, 0.12, half + 0.17) if on_side else Vector3(half + 0.17, 0.12, 0.17)
	_box("plate:f0a040ff", at + Vector3(0, DOOR, 0) - reach, at + Vector3(0, DOOR, 0) + reach, 1.5)

## A piece of wall, or of roof, with a round window in the middle of it.
func _round_window(name: String, at: Vector3, size: Vector2, radius: float, flat: bool) -> void:
	var across := Vector3.RIGHT
	var up := Vector3.BACK if flat else Vector3.UP
	var out := Vector3.DOWN if flat else Vector3.BACK
	# Every direction from the middle: evenly around, and through the corners.
	var turns: Array[float] = []
	for i in 32:
		turns.append(i * TAU / 32)
	for x in [-1.0, 1.0]:
		for y in [-1.0, 1.0]:
			turns.append(fposmod(atan2(y * size.y, x * size.x), TAU))
	turns.sort()
	var sheet := _sheet(name)
	for i in turns.size():
		var rim: Array[Vector3] = []
		var edge: Array[Vector3] = []
		for turn: float in [turns[i], turns[(i + 1) % turns.size()]]:
			var way := across * cos(turn) + up * sin(turn)
			var far := minf(size.x / 2 / maxf(absf(cos(turn)), 0.0001), size.y / 2 / maxf(absf(sin(turn)), 0.0001))
			rim.append(at + way * radius)
			edge.append(at + way * far)
		for side in [0.12, -0.12]:
			sheet.quad(rim[0] + out * side, edge[0] + out * side, edge[1] + out * side, rim[1] + out * side, out * signf(side), Color.WHITE)
		sheet.quad(rim[0] - out * 0.12, rim[0] + out * 0.12, rim[1] + out * 0.12, rim[1] - out * 0.12, (at * 2 - rim[0] - rim[1]).normalized(), Color.WHITE)
	var hoop := Models.make("porthole")
	hoop.scale = Vector3(radius, radius, 1.1)
	hoop.position = at + out * 0.12
	hoop.rotation.x = PI / 2 if flat else 0.0
	add_child(hoop)
	_pane(at, Vector3(radius * 2, 0.02, radius * 2) if flat else Vector3(radius * 2, radius * 2, 0.02), true)

func _pane(at: Vector3, size: Vector3, disc := false) -> void:
	if not Paint.kept.has("pane"):
		Paint.kept.pane = Sea.pane(PANE, WATER, Sea.THIN)
	var glass := MeshInstance3D.new()
	if disc:
		glass.mesh = CylinderMesh.new()
		glass.mesh.height = 0.02
		glass.mesh.top_radius = size.x / 2
		glass.mesh.bottom_radius = size.x / 2
		glass.rotation.x = 0.0 if size.y < 0.1 else PI / 2
	else:
		glass.mesh = BoxMesh.new()
		glass.mesh.size = size
	glass.position = at
	glass.material_override = Paint.kept.pane
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)

func _add_pool() -> void:
	var pool := House.POOL
	var from := pool.position
	var to := pool.end
	for part in [[Vector3(from.x - 0.3, 0, from.y - 0.3), Vector3(to.x + 0.3, 0.2, from.y)], [Vector3(from.x - 0.3, 0, to.y), Vector3(to.x + 0.3, 0.2, to.y + 0.3)], [Vector3(from.x - 0.3, 0, from.y), Vector3(from.x, 0.2, to.y)], [Vector3(to.x, 0, from.y), Vector3(to.x + 0.3, 0.2, to.y)]]:
		_box("wall_marble", part[0], part[1], 1.5)
	for part in [[Vector3(from.x, -5, from.y - 0.1), Vector3(to.x, 0, from.y)], [Vector3(from.x, -5, to.y), Vector3(to.x, 0, to.y + 0.1)], [Vector3(from.x - 0.1, -5, from.y), Vector3(from.x, 0, to.y)], [Vector3(to.x, -5, from.y), Vector3(to.x + 0.1, 0, to.y)]]:
		_box("wall_scales", part[0], part[1])
	for x in [from.x + 0.04, to.x - 0.04]:
		_glowing(Vector3(x - 0.03, -0.24, from.y), Vector3(x + 0.03, -0.18, to.y), Color(0.3, 1, 0.95), 1.4)
	water(Vector3(0, -0.4, pool.get_center().y), pool.size, Color(0.0, 0.34, 0.42), Color(0.5, 1, 0.9))

func water(at: Vector3, wide: Vector2, tint: Color, shine: Color) -> MeshInstance3D:
	var sheet := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = wide
	sheet.mesh = plane
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = CityView.WATER_SHADER
	paint.set_shader_parameter("tint", tint)
	paint.set_shader_parameter("shine", shine)
	sheet.material_override = paint
	sheet.position = at
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	return sheet

func _lamp(at: Vector3, colour: Color, reach: float, power: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = colour
	lamp.omni_range = reach
	lamp.light_energy = power
	lamp.light_specular = 0.4
	add_child(lamp)
	return lamp

var lanterns: Array[Node3D] = []

func _add_lamps() -> void:
	var i := 0
	# Between the doors and not before them, so that you can read what is written there.
	for at in [Vector3(-9.6, 3.2, -0.2), Vector3(9.6, 3.2, -0.2), Vector3(-9.6, 3.2, 7.0), Vector3(9.6, 3.2, 7.0), Vector3(-3.3, 3.3, 7.35), Vector3(3.3, 3.3, 7.35)]:
		var colour: Color = Night.NEON[i % 3]
		var one := Models.make("lantern", colour)
		one.position = at
		one.scale = Vector3.ONE * 1.35
		add_child(one)
		lanterns.append(one)
		_lamp(at, colour, 8.5, 3.6)
		i += 1
	_lamp(Vector3(0, 0.6, -0.4), Color(0.05, 0.85, 1), 8.5, 3.4)
	_lamp(Vector3(0, 2.6, 5.3), Color(1, 0.45, 0.7), 5.0, 1.0)
	# Neon over the doors.
	for each in [[Vector3(-11.8, 3.75, -4), true, "DEN", Color(0.35, 1, 0.5)], [Vector3(-11.8, 3.75, 4), true, "WORKSHOP", Color(1, 0.8, 0.3)], [Vector3(11.8, 3.75, -4), true, "GUNS", Color(1, 0.35, 0.3)],
			[Vector3(11.8, 3.75, 4), true, "CREW", Color(0.4, 0.8, 1)], [Vector3(-6.5, 3.75, 7.85), false, "AQUARIUM", Color(0.3, 1, 0.95)], [Vector3(6.5, 3.75, 7.85), false, "TROPHIES", Color(1, 0.45, 0.85)]]:
		_words(each[2], each[0], (PI / 2 if each[0].x < 0 else -PI / 2) if each[1] else PI, each[3] * 1.5, 0.0105)

## After a change of language.
func speak() -> void:
	for label: Label3D in find_children("*", "Label3D", true, false):
		if label.has_meta("english"):
			label.text = Lang.t(label.get_meta("english"))
	board.speak()

func _words(text: String, at: Vector3, turn: float, colour: Color, size: float) -> Label3D:
	var label := Label3D.new()
	label.text = Lang.t(text)
	label.set_meta("english", text)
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
	return label

func _put(on: Node3D, each: Array) -> Node3D:
	var one := Models.make(each[0], each[3])
	one.position = each[1]
	one.rotation.y = each[2]
	on.add_child(one)
	return one

func _add_furniture() -> void:
	for each in FURNITURE:
		_put(self, each)
	board = BreachBoard.new()
	board.position = House.STATIONS.board.at
	board.rotation.y = PI
	add_child(board)
	board.build()
	wall_clock = _words("00:00", House.STATIONS.board.at + Vector3(0, 4.12, 0.2), PI, Color(1, 0.35, 0.3) * 1.6, 0.0085)
	# The chair looks into the room, with the sea behind it.
	var seat := Models.make("chair", Color(1, 0.35, 0.5))
	seat.position = House.STATIONS.chair.at
	seat.rotation.y = PI
	add_child(seat)
	for part in ["back", "upper", "lower", "tool", "post"]:
		chair[part] = seat.find_child(part, true, false)
	sparks = _sparks()
	add_child(sparks)
	welder = _lamp(Vector3.ZERO, Color(0.6, 0.85, 1), 5, 0)
	_put(self, ["mirror", House.STATIONS.mirror.at, 0.0, Color(0.6, 0.9, 1)])
	_put(self, ["spray", House.STATIONS.skins.at, PI / 2, Color(1, 0.5, 0.2)])
	for id in ROOMS:
		var room := Node3D.new()
		add_child(room)
		rooms[id] = room
		for each in ROOMS[id]:
			_put(room, each)
		var at: Vector3 = House.STATIONS[id].at
		var lamp := _lamp(at + Vector3(0, 3.2, 0), {den = Color(0.4, 1, 0.55), workshop = Color(1, 0.85, 0.5), range = Color(1, 0.75, 0.65), crew = Color(1, 0.8, 0.55), aquarium = Color(0.35, 0.9, 1), trophies = Color(1, 0.6, 0.85)}[id], 6.5, 2.2)
		lamp.reparent(room)
		shutters[id] = _shutter(id)
	_fill_rooms()

func _sparks() -> GPUParticles3D:
	var one := GPUParticles3D.new()
	one.amount = 40
	one.lifetime = 0.45
	one.emitting = false
	var fall := ParticleProcessMaterial.new()
	fall.direction = Vector3.UP
	fall.spread = 80
	fall.initial_velocity_min = 1.5
	fall.initial_velocity_max = 4.0
	fall.gravity = Vector3(0, -11, 0)
	one.process_material = fall
	var bit := BoxMesh.new()
	bit.size = Vector3.ONE * 0.022
	bit.material = Paint.glow(Color(1, 0.85, 0.45), 3.0)
	one.draw_pass_1 = bit
	return one

func _shutter(id: String) -> Node3D:
	var at: Vector3 = House.STATIONS[id].at
	var on_side: bool = absf(at.x) > 12
	var shutter := Node3D.new()
	shutter.position = Vector3(signf(at.x) * 12.1, 0, at.z) if on_side else Vector3(at.x, 0, 8.1)
	add_child(shutter)
	var half := 2.45 if on_side else 2.95
	var plate := Sheet.new()
	plate.box(Vector3(0, DOOR / 2, 0), Vector3(0.12, DOOR, half * 2) if on_side else Vector3(half * 2, DOOR, 0.12), Color.WHITE, 2.4)
	plate.show(shutter, Sea.painted("wall_shutter", Color(0.75, 0.6, 0.55)))
	var out := Vector3(-signf(at.x), 0, 0) if on_side else Vector3(0, 0, -1)
	var tape := Sheet.new()
	tape.box(Vector3(0, 1.75, 0) + out * 0.08, Vector3(0.04, 0.7, half * 2) if on_side else Vector3(half * 2, 0.7, 0.04), Color.WHITE)
	tape.show(shutter, Paint.glow(Color(1, 0.65, 0.12), 0.9), false)
	var label := _words("SEALED", Vector3(0, 1.75, 0) + out * 0.11, atan2(out.x, out.z), Color(0.12, 0.03, 0.05), 0.008)
	label.reparent(shutter, false)
	return shutter

func _fill_rooms() -> void:
	# A target. The guns on the wall come with every refresh, since you can change them.
	for ring in [[0.62, Color(0.95, 0.95, 0.9)], [0.45, Color(1, 0.3, 0.3)], [0.28, Color(0.95, 0.95, 0.9)], [0.12, Color(1, 0.3, 0.3)]]:
		var disc := MeshInstance3D.new()
		disc.mesh = CylinderMesh.new()
		disc.mesh.top_radius = ring[0]
		disc.mesh.bottom_radius = ring[0]
		disc.mesh.height = 0.03
		disc.mesh.radial_segments = 14
		disc.material_override = Sea.painted("plain", ring[1])
		disc.rotation.x = PI / 2
		disc.position = Vector3(14.6, 1.7, -6.42 + 0.02 * (0.62 - ring[0]) * 5)
		rooms.range.add_child(disc)
	# Machines on the workshop floor.
	for each in [["turret", Vector3(-13.6, 0, 2.3), 0.7], ["drone", Vector3(-15.9, 1.95, 2.7), 0.6]]:
		var machine := Looks.figure(each[0], Color(1, 0.8, 0.35), Color(1, 0.8, 0.35), each[2])
		machine.position = each[1]
		machine.rotation.y = -PI / 2
		rooms.workshop.add_child(machine)
		rigs.append(machine)
	# Water and fish in the big tank.
	var tank := MeshInstance3D.new()
	tank.mesh = BoxMesh.new()
	tank.mesh.size = Vector3(2.86, 1.3, 0.86)
	tank.position = Vector3(-6.5, 1.24, 12.4)
	var wet := StandardMaterial3D.new()
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.albedo_color = Color(0.2, 0.75, 1, 0.26)
	wet.emission_enabled = true
	wet.emission = Color(0.05, 0.25, 0.4)
	tank.material_override = wet
	tank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rooms.aquarium.add_child(tank)
	# Shelves for the trophies, and a dark cloth behind them.
	var shelves := Sheet.new()
	for y in [0.95, 2.05]:
		shelves.box(Vector3(6.5, y, 12.6), Vector3(5.2, 0.1, 0.75), Color.WHITE)
	shelves.box(Vector3(6.5, 1.75, 12.93), Vector3(5.5, 3.1, 0.08), Color(0.6, 0.5, 0.5))
	shelves.show(rooms.trophies, Sea.painted("wood"))

## Vines and moss, inside and out.
func _add_green() -> void:
	var vines := MultiMeshInstance3D.new()
	vines.multimesh = MultiMesh.new()
	vines.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	vines.multimesh.mesh = Sea.mesh_of("kelp")
	var spots: Array[Vector3] = []
	for i in 16:
		spots.append(Vector3(rng.randf_range(-11.5, 11.5), 4.2, -7.85))
	for i in 14:
		spots.append(Vector3(rng.randf_range(-7, 7), HIGH, [SKYLIGHT.position.y, SKYLIGHT.end.y][i % 2] + rng.randf_range(-0.1, 0.1)))
	# None of these before the words over the doors, seen from where you come in.
	for i in 12:
		spots.append(Vector3([-7.0, 7.0][i % 2], HIGH, rng.randf_range(-6, -2) if i % 3 else rng.randf_range(1.5, 4.4)))
	for i in 16:
		spots.append(Vector3([-11.85, 11.85][i % 2], [4.3, DOOR + 0.1][i / 8], rng.randf_range(-2, 2) if i % 4 < 2 else rng.randf_range(5.9, 7.5) * [-1, 1][i / 2 % 2 ^ i / 8]))
	for i in 12:
		spots.append(Vector3(rng.randf_range(-12, 12), 4.9, -8.5))
	vines.multimesh.instance_count = spots.size()
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = Sea.PLANT_SHADER
	paint.set_shader_parameter("skin", Paint.picture("plain"))
	vines.material_override = paint
	for i in spots.size():
		vines.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, PI) * Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(0.5, rng.randf_range(0.1, 0.34), 0.5)), spots[i]))
	add_child(vines)
	var pillow := SphereMesh.new()
	pillow.radius = 0.5
	pillow.height = 1.0
	pillow.radial_segments = 9
	pillow.rings = 5
	var moss := MultiMeshInstance3D.new()
	moss.multimesh = MultiMesh.new()
	moss.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	moss.multimesh.mesh = pillow
	moss.multimesh.instance_count = 74
	moss.material_override = Sea.painted("moss", Color(1.15, 1.25, 0.9))
	for i in 74:
		var at := Vector3(rng.randf_range(-11.8, 11.8), 0.55, -7.95 + rng.randf_range(-0.15, 0.1))
		var size := Vector3(rng.randf_range(0.3, 1.3), rng.randf_range(0.06, 0.2), rng.randf_range(0.2, 0.42))
		match i % 6:
			1:
				at = Vector3(rng.randf_range(-11, 11), HIGH - 0.03, [-7.3, 6.4][i % 4 / 2] + rng.randf_range(-0.15, 0.15))
			2:
				at = Vector3([-3.55, 3.55][i / 6 % 2], 0.2, rng.randf_range(-5, 4.3))
				size = Vector3(size.z, size.y, size.x)
			3:
				at = Vector3([-11.95, 11.95][i / 6 % 2], 0.02, rng.randf_range(-8, 8))
				size = Vector3(size.z * 1.6, size.y, size.x)
			4:
				at = Vector3(rng.randf_range(-12, 12), 0.3, -8.6)
				size = Vector3(size.x * 1.4, 0.5, 0.5)
		moss.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)) * Basis.from_scale(size), at))
	add_child(moss)

## Puts out what you own now.
var wall_guns: Array[Node3D] = []

func _hang_guns(data: Dictionary) -> void:
	for gun in wall_guns:
		gun.queue_free()
	wall_guns.clear()
	var x := 0
	for id in Data.GUNS:
		var gun := Models.make(id, Color(1, 0.8, 0.4))
		for part in ["handR", "handL"]:
			var hand := gun.find_child(part, true, false)
			if hand:
				hand.visible = false
		Bench.fit(gun, Bench.on(data, id), -(Hands.HOLDS[id].sights as Vector3).y)
		gun.scale = Vector3.ONE * 1.5
		gun.position = Vector3(16.88, 1.5 + 0.62 * (x / 2), -5.3 + 2.4 * (x % 2))
		rooms.range.add_child(gun)
		wall_guns.append(gun)
		x += 1

## The gun that you work on lies on the bench in front of you, and turns slowly.
var bench_gun: Node3D

func lay_down(id: String, data: Dictionary) -> void:
	var turned := bench_gun.rotation.y if bench_gun else 0.6
	if bench_gun:
		bench_gun.queue_free()
		bench_gun = null
	if id == "":
		return
	bench_gun = Node3D.new()
	var gun := Models.make(id, Color(0.3, 1, 0.9), Color(0.3, 1, 0.9), true)
	for part in ["handR", "handL"]:
		gun.find_child(part, true, false).visible = false
	Bench.fit(gun, Bench.on(data, id), -(Hands.HOLDS[id].sights as Vector3).y)
	gun.position = Vector3(0, -0.03, 0.20 if id not in ["glock", "deagle"] else 0.08)
	bench_gun.add_child(gun)
	bench_gun.scale = Vector3.ONE * (1.1 if id not in ["glock", "deagle"] else 2.0)
	bench_gun.position = House.STATIONS.range.at + Vector3(-0.35, 1.55, 0.25)
	bench_gun.rotation = Vector3(0.12, turned, 0)
	var light := OmniLight3D.new()
	light.omni_range = 2.5
	light.light_energy = 1.4
	light.position = Vector3(-0.8, 0.8, 0.5)
	bench_gun.add_child(light)
	add_child(bench_gun)

func refresh(open: Callable) -> void:
	_hang_guns(save.data)
	for id in rooms:
		rooms[id].visible = open.call(id)
		shutters[id].visible = not open.call(id)
	if sub:
		sub.queue_free()
	sub = CityView.submarine(Data.SKINS[save.data.skin])
	sub.position = Vector3(0, -0.2, -0.4)
	add_child(sub)
	var before := me
	me = Looks.hero(save.data.look)
	me.visible = false
	if before:
		for key in ["visible", "sitting", "recline", "position", "rotation"]:
			me.set(key, before.get(key))
		before.queue_free()
	add_child(me)
	# Settle into the pose at once, so that nobody sees a new body stand up.
	me.pose(1.0)
	if double:
		double.queue_free()
	double = Looks.hero(save.data.look)
	var mine := Models.make(save.data.gun if Models.has(save.data.gun) else "glock", Data.COLOURS[save.data.look.light])
	Bench.fit(mine, Bench.on(save.data, save.data.gun), -(Hands.HOLDS[save.data.gun].sights as Vector3).y)
	double.hold(mine)
	double.position = House.STATIONS.mirror.at + Vector3.UP * 0.1
	double.rotation.y = PI
	add_child(double)
	rigs = rigs.filter(func(rig): return rig.kind in ["turret", "drone"])
	for child in people.get_children():
		child.queue_free()
	pets.clear()
	if open.call("crew"):
		var spots := [[Vector3(14.6, 0, 4.4), 1.5], [Vector3(14.9, 0, 3.1), 1.9], [Vector3(13.8, 0, 5.7), 1.0], [Vector3(13.6, 0, 2.2), 2.4], [Vector3(15.2, 0, 2.2), 1.7], [Vector3(13.0, 0, 5.2), 0.9]]
		for i in save.data.crew.size():
			_person(Data.CREW[save.data.crew[i]].glow, spots[i][0], spots[i][1])
	var stand := 0
	for id in save.data.people:
		if stand < 5:
			# The first two take the sofa, the others stand around.
			var one := _person(Data.PEOPLE[id].colour, [Vector3(11.0, 0, -0.7), Vector3(11.0, 0, 0.72), Vector3(-10.2, 0, 6.2), Vector3(9.0, 0, 7.2), Vector3(-10.5, 0, 0.95)][stand], [PI / 2, PI / 2, -2.2, 0.4, PI / 2][stand])
			one.sitting = stand < 2
			one.lap = one.sitting
			if one.sitting:
				one.position.y = -0.17
			stand += 1
	if open.call("aquarium"):
		for i in save.data.pets.size():
			var pet := Models.make(save.data.pets[i], Looks.GLOWS.get(save.data.pets[i], Color.WHITE), Color.TRANSPARENT, true)
			BreachBoard.fit(pet, 0.42, 0.5)
			pet.position = Vector3(-7.5 + i * 0.5, 0.95 + 0.25 * (i % 2), 12.35)
			pet.rotation.y = PI / 2
			people.add_child(pet)
			pets.append(pet)
	if open.call("trophies"):
		for i in save.data.bosses.size():
			var boss: Dictionary = Data.BOSSES[save.data.bosses[i]]
			var figure := Looks.figure("boss_" + save.data.bosses[i], boss.glow, boss.glow, 1.0)
			BreachBoard.fit(figure, 0.95, 1.1)
			figure.position += Vector3(4.7 + (i % 3) * 1.8, 1.0 + 1.1 * (i / 3), 12.5)
			people.add_child(figure)
			rigs.append(figure)
	board.pin(Game.offers)

func _person(colour: Color, at: Vector3, turn: float) -> Rig:
	var figure := Looks.figure("diver", colour, colour, 1.0)
	figure.position = at
	figure.rotation.y = turn
	people.add_child(figure)
	rigs.append(figure)
	return figure

## The arm gets to work for a moment.
func work(seconds: float) -> void:
	working = seconds
	Sfx.play("arm")

func tick(delta: float, scene: String, seen_from: Vector3) -> void:
	clock += delta
	wall_clock.text = Sea.clock_text()
	sub.position.y = -0.2 + sin(clock * 0.9) * 0.08
	sub.rotation.z = sin(clock * 0.7) * 0.015
	for rig in rigs + [double, me]:
		if rig.is_visible_in_tree() and rig.position.distance_to(seen_from) < 16:
			rig.pose(delta)
	if scene == "mirror":
		double.rotation.y += delta * 0.7
	else:
		double.rotation.y = lerp_angle(double.rotation.y, PI, minf(1, delta * 4))
	for i in pets.size():
		pets[i].position.x = -6.5 + sin(clock * 0.35 + i * 1.7) * 1.05
		pets[i].position.y = 1.15 + sin(clock * 0.8 + i * 2.1) * 0.25
		pets[i].rotation.y = -PI / 2 if cos(clock * 0.35 + i * 1.7) > 0 else PI / 2
	board.tick(delta, scene == "board" or board.position.distance_to(seen_from) < 6)
	_tick_chair(delta)

func _tick_chair(delta: float) -> void:
	working = maxf(0, working - delta)
	var quick := minf(1, delta * 6)
	chair.back.rotation.x = lerpf(chair.back.rotation.x, 0.35 * recline, quick)
	var busy := 1.0 if working > 0 else 0.0
	var reach := recline
	# Folded up beside the chair, or bent over whoever sits in it.
	chair.post.rotation.y = lerp_angle(chair.post.rotation.y, lerpf(-0.9, 1.5, reach) + busy * 0.06 * sin(clock * 5), quick)
	chair.upper.rotation.x = lerpf(chair.upper.rotation.x, lerpf(1.15, 0.55, reach) + busy * 0.05 * sin(clock * 7), quick)
	chair.lower.rotation.x = lerpf(chair.lower.rotation.x, lerpf(-2.5, -1.55, reach) + busy * 0.08 * sin(clock * 9), quick)
	spin += delta * (14 * busy + 0.4 * reach)
	# The tool always points at the floor.
	chair.tool.basis = Basis(Vector3.RIGHT, -chair.upper.rotation.x - chair.lower.rotation.x) * Basis(Vector3.UP, spin)
	sparks.emitting = busy > 0 and fmod(clock, 0.5) < 0.3
	if busy > 0:
		sparks.global_position = chair.tool.global_transform * Vector3(0, -0.3, 0)
		welder.global_position = sparks.global_position + Vector3.UP * 0.15
	welder.light_energy = 5.0 * busy * (0.4 + 0.6 * absf(sin(clock * 47))) if sparks.emitting else 0.0
