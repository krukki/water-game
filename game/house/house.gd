class_name House
extends Node3D
## The ocean house: a big warm room on the edge of a trench, with alcoves you repair one by one.

signal leave(offer: Dictionary)

const EYES := 1.62
## Floor you can stand on: x, z, width, depth.
const FLOORS: Array[Rect2] = [Rect2(-12, -8, 24, 16), Rect2(-17, -6.5, 5.4, 5), Rect2(-17, 1.5, 5.4, 5), Rect2(11.6, -6.5, 5.4, 5), Rect2(11.6, 1.5, 5.4, 5), Rect2(-9.5, 7.6, 6, 5.4), Rect2(3.5, 7.6, 6, 5.4)]
const POOL := Rect2(-3.4, -5.2, 6.8, 9.6)
const STATIONS := {
	"board": {at = Vector3(0, 0, 5.6), name = "Breach board"},
	"chair": {at = Vector3(-7.5, 0, -6), name = "Augmentation chair"},
	"mirror": {at = Vector3(7.5, 0, -6), name = "Mirror"},
	"skins": {at = Vector3(5, 0, 0), name = "Submarine paint"},
	"den": {at = Vector3(-15.4, 0, -4), name = "Hacker den"},
	"workshop": {at = Vector3(-15.4, 0, 4), name = "Workshop"},
	"range": {at = Vector3(15.4, 0, -4), name = "Gun range"},
	"crew": {at = Vector3(15.4, 0, 4), name = "Crew quarters"},
	"aquarium": {at = Vector3(-6.5, 0, 11.4), name = "Aquarium"},
	"trophies": {at = Vector3(6.5, 0, 11.4), name = "Trophy wall"},
}

var save: Save
var layer: Control
var eye: Camera3D
var place := Vector3(0, 0, 7)
var yaw := 0.0
var pitch := 0.0
var near := ""
var menu: Menu
var prompt: Label
var purse: Label
var sub: Node3D
var clock := 0.0
var props := {}
var flood: MeshInstance3D

func start(from: Save, on: Control) -> void:
	save = from
	layer = on
	if Game.offers.is_empty():
		Game.refresh_offers()
	eye = Camera3D.new()
	eye.fov = save.data.settings.view
	add_child(eye)
	_build_shell()
	_build_props()
	prompt = Menu._label("", 20, Color.WHITE)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left = -400
	prompt.offset_right = 400
	prompt.offset_top = -130
	prompt.offset_bottom = -90
	layer.add_child(prompt)
	purse = Menu._label("", 20, Color(1, 0.85, 0.4))
	purse.position = Vector2(22, 16)
	purse.size = Vector2(700, 80)
	layer.add_child(purse)
	_refresh()

func _open(room: String) -> bool:
	return not Data.ROOMS.has(room) or room in save.data.rooms

func _build_shell() -> void:
	var solid := SurfaceTool.new()
	solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood := Color(0.5, 0.36, 0.26)
	var wall := Color(0.36, 0.3, 0.32)
	# Floor around the pool, then the alcoves.
	for piece: Rect2 in [Rect2(-12, -8, 8.6, 16), Rect2(3.4, -8, 8.6, 16), Rect2(-3.4, -8, 6.8, 2.8), Rect2(-3.4, 4.4, 6.8, 3.6)] + FLOORS.slice(1):
		Looks.box(solid, Vector3(piece.get_center().x, -0.1, piece.get_center().y), Vector3(piece.size.x, 0.2, piece.size.y), wood)
	Looks.box(solid, Vector3(0, 4.6, 2), Vector3(35, 0.2, 23), wall.darkened(0.3))
	for z in [-5.0, 0.0, 5.0]:
		Looks.box(solid, Vector3(0, 4.35, z), Vector3(24, 0.3, 0.4), wood.darkened(0.35))
	# Outer walls. The north side is glass.
	Looks.box(solid, Vector3(0, 0.4, -8.1), Vector3(24, 0.8, 0.2), wall)
	Looks.box(solid, Vector3(0, 4.2, -8.1), Vector3(24, 0.8, 0.2), wall)
	for i in 7:
		Looks.box(solid, Vector3(-12 + i * 4, 2.3, -8.1), Vector3(0.25, 4.6, 0.3), wood.darkened(0.3))
	for side in [-1, 1]:
		for part in [[-7.25, 1.5], [0.0, 3.0], [7.25, 1.5]]:
			Looks.box(solid, Vector3(side * 12.1, 2.3, part[0]), Vector3(0.2, 4.6, part[1]), wall)
		Looks.box(solid, Vector3(side * 17.1, 2.3, 0), Vector3(0.2, 4.6, 14), wall)
		for z in [-6.6, -1.4, 1.4, 6.6]:
			Looks.box(solid, Vector3(side * 14.6, 2.3, z), Vector3(5, 4.6, 0.2), wall)
	for part in [[-10.75, 2.5], [0.0, 7.0], [10.75, 2.5]]:
		Looks.box(solid, Vector3(part[0], 2.3, 8.1), Vector3(part[1], 4.6, 0.2), wall)
	for x in [-9.6, -3.4, 3.4, 9.6]:
		Looks.box(solid, Vector3(x, 2.3, 10.4), Vector3(0.2, 4.6, 5), wall)
	Looks.box(solid, Vector3(0, 2.3, 13.1), Vector3(20, 4.6, 0.2), wall)
	# Pool rim and basin.
	for edge in [[Vector3(0, 0.12, -5.3), Vector3(7.2, 0.25, 0.3)], [Vector3(0, 0.12, 4.5), Vector3(7.2, 0.25, 0.3)], [Vector3(-3.5, 0.12, -0.4), Vector3(0.3, 0.25, 10)], [Vector3(3.5, 0.12, -0.4), Vector3(0.3, 0.25, 10)], [Vector3(0, -3, -0.4), Vector3(7, 0.2, 10)]]:
		Looks.box(solid, edge[0], edge[1], Color(0.3, 0.38, 0.4))
	var mesh := solid.commit()
	mesh.surface_set_material(0, Paint.solid("wall"))
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	add_child(shown)

	_sheet(Vector3(0, -0.35, -0.4), Vector2(6.9, 9.8), Color(0.02, 0.2, 0.25), Color(0.3, 0.9, 0.9))
	flood = _sheet(Vector3(0, 0.3, 2), Vector2(34, 22), Color(0.02, 0.14, 0.18), Color(0.2, 0.6, 0.65))
	var world := WorldEnvironment.new()
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0.008, 0.045, 0.07)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.5, 0.5, 0.6)
	air.ambient_light_energy = 0.4
	air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	air.glow_enabled = true
	air.glow_intensity = 0.6
	air.adjustment_enabled = true
	air.adjustment_brightness = save.data.settings.brightness
	world.environment = air
	add_child(world)
	for at in [Vector3(-8, 3.6, -2), Vector3(8, 3.6, -2), Vector3(-8, 3.6, 5), Vector3(8, 3.6, 5), Vector3(0, 3.8, 6)]:
		_lamp(at, Color(1, 0.7, 0.42), 11, 1.6)
	_lamp(Vector3(0, -0.2, -0.4), Color(0.25, 0.9, 1), 9, 1.8)
	_lamp(Vector3(0, 3, -12), Color(0.2, 0.7, 0.8), 14, 1.4)
	# The trench: rock shelves, weeds and far city lights.
	var rock := SurfaceTool.new()
	rock.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 60:
		var far := rng.randf_range(10, 60)
		Looks.box(rock, Vector3(rng.randf_range(-45, 45), -7 - far * 0.18, -10 - far), Vector3(rng.randf_range(2, 9), rng.randf_range(4, 14), rng.randf_range(2, 8)), Color(0.05, 0.11, 0.14).lerp(Color(0.02, 0.06, 0.09), far / 60))
	for i in 26:
		Looks.box(rock, Vector3(rng.randf_range(-16, 16), rng.randf_range(-1, 0.6), rng.randf_range(-14, -10)), Vector3(0.14, rng.randf_range(1.5, 4.5), 0.14), Color(0.08, 0.3, 0.22))
	var rocks := rock.commit()
	rocks.surface_set_material(0, Paint.solid("road"))
	var outside := MeshInstance3D.new()
	outside.mesh = rocks
	add_child(outside)
	for colour in [Color(1, 0.2, 0.7), Color(0.2, 0.95, 1), Color(1, 0.75, 0.3)]:
		var lights := SurfaceTool.new()
		lights.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 40:
			Looks.box(lights, Vector3(rng.randf_range(-50, 50), rng.randf_range(-6, 9), rng.randf_range(-78, -70)), Vector3(rng.randf_range(0.2, 0.9), rng.randf_range(0.2, 2), 0.2), Color.WHITE)
		var city := MeshInstance3D.new()
		city.mesh = lights.commit()
		city.material_override = Paint.glow(colour, 0.6)
		add_child(city)

func _sheet(at: Vector3, wide: Vector2, tint: Color, shine: Color) -> MeshInstance3D:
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
	add_child(sheet)
	return sheet

func _lamp(at: Vector3, colour: Color, reach: float, power: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = colour
	lamp.omni_range = reach
	lamp.light_energy = power
	add_child(lamp)

func _build_props() -> void:
	var steel := Color(0.3, 0.34, 0.38)
	var dark := Color(0.14, 0.15, 0.18)
	var shapes := {
		"board": [Color(1, 0.75, 0.3), [[Vector3(0, 0.55, 0), Vector3(2.2, 1.1, 0.5), dark], [Vector3(0, 1.5, 0.1), Vector3(2.4, 0.9, 0.1), steel], [Vector3(0, 1.5, 0.17), Vector3(2.2, 0.7, 0.03), null]]],
		"chair": [Color(1, 0.35, 0.5), [[Vector3(0, 0.45, 0), Vector3(0.9, 0.3, 1.3), Color(0.4, 0.14, 0.18)], [Vector3(0, 1.1, -0.6), Vector3(0.9, 1.3, 0.25), Color(0.4, 0.14, 0.18)], [Vector3(0.9, 1.2, -0.3), Vector3(0.14, 2.4, 0.14), steel], [Vector3(0.5, 2.3, -0.1), Vector3(0.9, 0.12, 0.12), steel], [Vector3(0.1, 2.1, -0.1), Vector3(0.08, 0.4, 0.08), null], [Vector3(0, 0.15, 0), Vector3(0.5, 0.3, 0.5), dark]]],
		"mirror": [Color(0.6, 0.9, 1), [[Vector3(0, 1.4, 0), Vector3(1.5, 2.6, 0.16), dark], [Vector3(0, 1.4, 0.1), Vector3(1.25, 2.3, 0.03), Color(0.35, 0.55, 0.62)], [Vector3(0, 2.75, 0.1), Vector3(1.4, 0.06, 0.06), null]]],
		"skins": [Color(1, 0.5, 0.2), [[Vector3(0, 0.5, 0), Vector3(0.7, 1.0, 1.4), steel], [Vector3(0, 1.1, 0.4), Vector3(0.26, 0.3, 0.26), Color(0.9, 0.3, 0.2)], [Vector3(0, 1.1, 0), Vector3(0.26, 0.3, 0.26), Color(0.2, 0.7, 0.9)], [Vector3(0, 1.1, -0.4), Vector3(0.26, 0.3, 0.26), Color(0.95, 0.8, 0.2)], [Vector3(-0.36, 0.8, 0), Vector3(0.03, 0.06, 1.2), null]]],
		"den": [Color(0.35, 1, 0.55), [[Vector3(0, 0.5, 0), Vector3(0.9, 1.0, 3), dark], [Vector3(-0.1, 1.6, 0), Vector3(0.1, 0.9, 1.3), steel], [Vector3(-0.03, 1.6, 0), Vector3(0.03, 0.75, 1.15), null], [Vector3(-0.1, 1.7, 1.2), Vector3(0.1, 0.8, 0.7), steel], [Vector3(-0.03, 1.7, 1.2), Vector3(0.03, 0.65, 0.55), null]]],
		"workshop": [Color(1, 0.85, 0.35), [[Vector3(0, 0.5, 0), Vector3(1, 1.0, 3), Color(0.4, 0.3, 0.2)], [Vector3(0, 1.2, -0.6), Vector3(0.5, 0.4, 0.5), steel], [Vector3(0.4, 1.2, -0.6), Vector3(0.5, 0.1, 0.1), dark], [Vector3(-0.5, 2.2, 0), Vector3(0.06, 1.0, 2.6), steel], [Vector3(-0.44, 2.2, 0.4), Vector3(0.06, 0.5, 0.1), null]]],
		"range": [Color(1, 0.4, 0.3), [[Vector3(0, 0.5, 0), Vector3(0.8, 1.0, 3.4), dark], [Vector3(0, 1.08, 0.6), Vector3(0.12, 0.12, 0.9), steel], [Vector3(0, 1.08, -0.6), Vector3(0.12, 0.12, 0.7), steel], [Vector3(1.0, 2.0, 0), Vector3(0.06, 1.2, 1.2), Color(0.8, 0.8, 0.75)], [Vector3(0.95, 2.0, 0), Vector3(0.04, 0.35, 0.35), null]]],
		"crew": [Color(0.5, 0.8, 1), [[Vector3(0.6, 0.6, -1.2), Vector3(1.4, 0.25, 2), Color(0.25, 0.35, 0.5)], [Vector3(0.6, 1.9, -1.2), Vector3(1.4, 0.25, 2), Color(0.5, 0.25, 0.3)], [Vector3(0.6, 0.45, 1.2), Vector3(0.9, 0.9, 0.9), Color(0.4, 0.3, 0.2)], [Vector3(0.6, 1.0, 1.2), Vector3(0.2, 0.2, 0.2), null]]],
		"aquarium": [Color(0.3, 0.8, 1), [[Vector3(0, 0.4, 0), Vector3(4, 0.8, 1), dark], [Vector3(0, 1.6, 0), Vector3(3.8, 1.5, 0.8), Color(0.08, 0.3, 0.38)], [Vector3(0, 2.4, 0), Vector3(4, 0.12, 1), null]]],
		"trophies": [Color(1, 0.85, 0.4), [[Vector3(0, 1.7, 0.5), Vector3(4.4, 2.8, 0.15), Color(0.32, 0.2, 0.14)], [Vector3(0, 0.95, 0.3), Vector3(4.2, 0.08, 0.4), dark], [Vector3(0, 2.0, 0.3), Vector3(4.2, 0.08, 0.4), dark], [Vector3(0, 3.0, 0.4), Vector3(3.6, 0.05, 0.05), null]]],
	}
	for id in STATIONS:
		var holder := Node3D.new()
		var mesh := MeshInstance3D.new()
		mesh.mesh = Looks._mesh("house_" + id, shapes[id][1], shapes[id][0])
		holder.add_child(mesh)
		holder.position = STATIONS[id].at
		if STATIONS[id].at.x > 14:
			mesh.rotation.y = 0.0
		add_child(holder)
		props[id] = holder
		if Data.ROOMS.has(id):
			var shutter := MeshInstance3D.new()
			shutter.name = "shutter"
			var on_side: bool = absf(STATIONS[id].at.x) > 12
			shutter.mesh = Looks._mesh("shutter_%s" % on_side, [[Vector3(0, 1.7, 0), Vector3(0.12, 3.4, 5) if on_side else Vector3(6, 3.4, 0.12), Color(0.2, 0.23, 0.25)], [Vector3(0, 1.8, 0), Vector3(0.16, 0.12, 4.6) if on_side else Vector3(5.6, 0.12, 0.16), null]], Color(1, 0.5, 0.15))
			add_child(shutter)
			shutter.position = Vector3(signf(STATIONS[id].at.x) * 12.3, 0, STATIONS[id].at.z) if on_side else Vector3(STATIONS[id].at.x, 0, 8.3)
			props[id + "_shutter"] = shutter
	props["figures"] = Node3D.new()
	add_child(props.figures)

func _refresh() -> void:
	for id in Data.ROOMS:
		props[id + "_shutter"].visible = not _open(id)
		props[id].visible = _open(id)
	flood.position.y = 0.32 - 0.075 * save.data.rooms.size()
	flood.visible = flood.position.y > 0.02
	if sub:
		sub.queue_free()
	sub = CityView.submarine(Data.SKINS[save.data.skin])
	sub.position = Vector3(0, -0.2, -0.4)
	add_child(sub)
	for child in props.figures.get_children():
		child.queue_free()
	var stand := 0
	if _open("crew"):
		for id in save.data.crew:
			_person(Data.CREW[id].glow, Vector3(12.6 + stand % 2 * 1.3, 0, 2.2 + stand * 0.65), PI / 2)
			stand += 1
	stand = 0
	for id in save.data.people:
		if id != save.data.person:
			_person(Data.PEOPLE[id].colour, Vector3(-10.5 + stand * 1.7, 0, 6.6), PI)
			stand += 1
	if _open("aquarium"):
		for i in save.data.pets.size():
			var pet := Looks.item("creature", save.data.pets[i])
			pet.position = Vector3(-7.9 + i * 0.7, 1.25, 10.9)
			props.figures.add_child(pet)
	if _open("trophies"):
		for i in save.data.bosses.size():
			var boss: Dictionary = Data.BOSSES[save.data.bosses[i]]
			var head := Looks.figure("boss_" + save.data.bosses[i], Color(0.25, 0.25, 0.3), boss.glow, 0.45)
			head.position = Vector3(4.9 + i * 0.8, 1.0, 11.6)
			head.rotation.y = 0
			props.figures.add_child(head)
	purse.text = "Salvage %d     %s\nEscapes %d     Deaths %d     Reputation %+d" % [save.data.salvage, Data.PEOPLE[save.data.person].name, save.data.escapes, save.data.deaths, save.data.reputation]

func _person(glow: Color, at: Vector3, turn: float) -> void:
	var figure := Looks.figure("diver", Color(0.25, 0.28, 0.33), glow, 1.0)
	figure.position = at
	figure.rotation.y = turn
	props.figures.add_child(figure)

func _stands(at: Vector3) -> bool:
	const R := 0.35
	var spot := Vector2(at.x, at.z)
	if POOL.grow(R).has_point(spot):
		return false
	for id in Data.ROOMS:
		if not _open(id):
			var middle: Vector3 = STATIONS[id].at
			var alcove := Rect2(middle.x - 3, middle.z - 3, 6, 6)
			if alcove.has_point(spot) and (absf(at.x) > 11.8 or at.z > 7.8):
				return false
	for id in STATIONS:
		if _open(id) and Vector2(STATIONS[id].at.x, STATIONS[id].at.z).distance_to(spot) < 1.0:
			return false
	for corner in [Vector2(R, R), Vector2(-R, R), Vector2(R, -R), Vector2(-R, -R)]:
		if not FLOORS.any(func(f: Rect2): return f.has_point(spot + corner)):
			return false
	return true

func _process(delta: float) -> void:
	clock += delta
	sub.position.y = -0.2 + sin(clock * 0.9) * 0.08
	sub.rotation.z = sin(clock * 0.7) * 0.015
	for figure in props.figures.get_children():
		if figure.get_child_count() > 2:
			figure.get_child(0).position.y = sin(clock * 1.6 + figure.position.x) * 0.015
	var free := menu == null
	if free and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var on := func(key: Key) -> float: return 1.0 if Input.is_physical_key_pressed(key) else 0.0
		var move := Vector3(on.call(KEY_D) - on.call(KEY_A), 0, on.call(KEY_S) - on.call(KEY_W)).limit_length(1).rotated(Vector3.UP, yaw) * 5.2 * delta
		for step in [move, Vector3(move.x, 0, 0), Vector3(0, 0, move.z)]:
			if _stands(place + step):
				place += step
				break
	eye.position = place + Vector3.UP * EYES
	eye.rotation = Vector3(pitch, yaw, 0)
	near = ""
	var closest := 2.9
	for id in STATIONS:
		var at: Vector3 = STATIONS[id].at
		if not _open(id):
			at = props[id + "_shutter"].position
		var gap := at.distance_to(place)
		if gap < closest:
			closest = gap
			near = id
	prompt.text = "" if near == "" or not free else ("[E] %s" % STATIONS[near].name if _open(near) else "[E] Repair the %s   %d salvage" % [Data.ROOMS[near].name.to_lower(), Data.ROOMS[near].cost])

func _unhandled_input(event: InputEvent) -> void:
	if menu:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.screen_relative.x * 0.0022 * save.data.settings.mouse
		pitch = clampf(pitch - event.screen_relative.y * 0.0022 * save.data.settings.mouse, -1.4, 1.4)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E and near:
		use(near)

func _show(title: String, about: String, rows: Array) -> void:
	if menu:
		menu.queue_free()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu = Menu.open(layer, title, about, rows)
	menu.closed.connect(func():
		menu = null
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)

func _pay(cost: int) -> bool:
	if save.data.salvage < cost:
		return false
	save.data.salvage -= cost
	Sfx.play("level")
	return true

func _changed(again: String) -> void:
	save.store()
	_refresh()
	use(again)

func use(id: String) -> void:
	var data := save.data
	if not _open(id):
		var room: Dictionary = Data.ROOMS[id]
		_show(room.name, "Flooded and broken. %s once repaired. You have %d salvage." % [room.about, data.salvage], [{text = "Pump it out and repair it", price = room.cost, off = data.salvage < room.cost, do = func():
			if _pay(room.cost):
				data.rooms.append(id)
				_changed(id)}])
		return
	match id:
		"board":
			var rows := []
			for offer in Game.offers:
				var note := Board.details(offer)
				var best: Dictionary = data.daily.get(Game.today(), {})
				if offer.get("daily", "") and best:
					note += "\nYour best today: %d" % int(best.score)
				rows.append({text = Board.title(offer), note = note, do = func():
					menu = null
					leave.emit(offer)})
			_show("Breach board", "Pick where the submarine takes you. A Hot Breach has already started: less time to grow stronger, and a smaller share.", rows)
		"chair":
			var rows := []
			for part in Data.PARTS:
				rows.append({text = Data.PARTS[part], colour = Color(1, 0.55, 0.65)})
				var before := true
				for aug in Data.AUGMENTATIONS:
					var from: Dictionary = Data.AUGMENTATIONS[aug]
					if from.part != part:
						continue
					var owned: bool = aug in data.augmentations
					rows.append({text = from.name + ("  (installed)" if owned else "   [%d]" % from.cost), note = from.about, picked = owned, off = owned or not before or data.salvage < from.cost, do = func():
						if _pay(from.cost):
							data.augmentations.append(aug)
							_changed("chair")})
					before = owned
			_show("Augmentation chair", "Yours forever. Each body part goes in order. You have %d salvage." % data.salvage, rows)
		"mirror":
			_choose("Who goes in", "Team up with a diver, or free one from a cage, to be able to play as them.", Data.PEOPLE, data.people, "person", id, func(p): return "%s. Starts with: %s" % [p.about, Data.GUNS[p.gun].name], "Not met yet")
		"skins":
			_choose("Submarine paint", "Only looks. Earned, never sold.", Data.SKINS, data.skins, "skin", id, func(s): return s.need, "")
		"range":
			_choose("Gun range", "Pick the gun you start with.", Data.GUNS, Data.GUNS.keys(), "gun", id, func(g): return "Damage %d x%d   %.1f shots a second   %d in the magazine" % [g.damage, g.pellets, g.rate, g.magazine], "")
		"den":
			_choose("Hacker den", "Pick the hack that runs by itself.", Data.HACKS, Data.HACKS.keys(), "hack", id, func(h): return "%s. Every %d seconds" % [h.about, h.cooldown], "")
		"workshop":
			_choose("Workshop", "Pick what fights beside you.", {turret = {name = "Turret", about = "Tough. Place it with F"}, drone = {name = "Drone", about = "Follows you and shoots what you shoot"}}, ["turret", "drone"], "helper", id, func(h): return h.about, "")
		"trophies":
			_choose("Trophy wall", "Install one boss power. Use it with G.", Data.POWERS, data.powers, "power", id, func(p): return "%s. Every %d seconds" % [p.about, p.cooldown], "Beat its boss first")
		"aquarium":
			var rows := []
			for pet in Data.PETS:
				var owned: bool = pet in data.pets
				rows.append({text = "%s: %s" % [Data.PETS[pet].name, Data.PETS[pet].about] if owned else "An empty tank", colour = Color(0.5, 1, 0.9) if owned else Color(0.5, 0.55, 0.6)})
			_show("Aquarium", "Creatures you catch in a Breach help you from here.", rows)
		"crew":
			var rows := []
			var room := 2 if "seventh_chip" in data.augmentations else 1
			for member in Data.CREW:
				var from: Dictionary = Data.CREW[member]
				if member not in data.crew:
					rows.append({text = "Hire %s" % from.name, note = from.about, price = from.cost, off = data.salvage < from.cost, do = func():
						if _pay(from.cost):
							data.crew.append(member)
							if data.team.size() < room:
								data.team.append(member)
							_changed("crew")})
				else:
					var hurt: bool = member in data.hurt
					rows.append({text = from.name + ("  (hurt, misses the next Breach)" if hurt else ("  (coming with you)" if member in data.team else "")), note = from.about, picked = member in data.team, do = func():
						if member in data.team:
							data.team.erase(member)
						else:
							while data.team.size() >= room:
								data.team.pop_front()
							data.team.append(member)
						_changed("crew")})
			_show("Crew quarters", "%d can come with you. They never die for good. You have %d salvage." % [room, data.salvage], rows)

func _choose(title: String, about: String, all: Dictionary, owned: Array, key: String, again: String, note: Callable, locked: String) -> void:
	var rows := []
	for id in all:
		var mine: bool = id in owned
		rows.append({text = all[id].name, note = note.call(all[id]) if mine or locked == "" else locked, picked = save.data[key] == id, off = not mine, do = func():
			save.data[key] = id
			if key == "person" and "range" not in save.data.rooms:
				save.data.gun = Data.PEOPLE[id].gun
			_changed(again)})
	_show(title, about, rows)
