extends Node
## Moves between the title, the ocean house, the ride, a Breach and its result.
## Extra start words for checking without a person: -- --tour, or -- --hands

var layer: CanvasLayer
var root: Control
var world: Node
var hud: Hud
var run: Run
var menu: Menu
var stage := ""
var ride_left := 0.0
var ride_offer := {}
var ride_sub: Node3D

func _ready() -> void:
	get_tree().auto_accept_quit = false
	layer = CanvasLayer.new()
	layer.process_mode = PROCESS_MODE_ALWAYS
	add_child(layer)
	var words := OS.get_cmdline_user_args()
	if "--tour" in words or "--hands" in words:
		var tour: Node = load("res://tests/tour.gd" if "--tour" in words else "res://tests/hands.gd").new()
		tour.main = self
		add_child(tour)
		return
	var left_early: bool = Game.save.settle_abandoned()
	title("You left a Breach before escaping. That counts as dying in it." if left_early else "")

func _clear() -> void:
	get_tree().paused = false
	for each in [world, root]:
		if each and is_instance_valid(each):
			each.queue_free()
	world = null
	hud = null
	run = null
	menu = null
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

func title(note := "") -> void:
	_clear()
	stage = "title"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	world = _sea()
	add_child(world)
	Sfx.at_home()
	menu = Menu.open(root, "WATER GAME", note if note else "Sunken cities. Bad chips. One submarine.", [
		{text = "Go home", do = home}, {text = "How to play", do = _help}, {text = "Settings", do = func(): _settings(title)}, {text = "Quit", do = _quit}], "")
	menu.to_the_left()
	world.get_node("eye").h_offset = -4.5

func _help() -> void:
	menu.queue_free()
	menu = Menu.open(root, "How to play", "", [
		{text = "Take the submarine to a sunken city. Finish the objective, beat the boss, and get back to the dock."},
		{text = "The clock makes everything harder: more enemies, and higher water. Kills heal you, most of all up close. Fighting raises your Surge, which makes you stronger until the Breach ends."},
		{text = "Other divers may show up. Talk to them for a deal and split everything, or fight them for it."},
		{text = "W A S D move    Space jump    Shift slide\nLeft mouse shoot    Right mouse aim    R reload    1 2 3 or wheel change gun\nE use, talk, pick up    Tab see your chips\nQ possess the enemy you aim at    F turret    G boss power\nC crew ability    X crew follow or stay    Esc pause", colour = Color(0.5, 1, 0.9)}])
	menu.closed.connect(func(): title())

func _settings(back: Callable) -> void:
	if menu:
		menu.queue_free()
	var settings: Dictionary = Game.save.data.settings
	var set_to := func(key: String) -> Callable: return func(value: float):
		settings[key] = value
		Game.apply_settings()
		if key == "brightness" and run and run.view:
			run.view.environment.adjustment_brightness = value
		if key == "view" and run:
			run.eye.fov = value
	menu = Menu.open(root, "Settings", "", [
		{text = "Mouse speed", slider = [0.2, 3.0, settings.mouse], do = set_to.call("mouse")},
		{text = "Field of view", slider = [60.0, 110.0, settings.view], do = set_to.call("view")},
		{text = "Brightness", slider = [0.6, 2.0, settings.brightness], do = set_to.call("brightness")},
		{text = "Screen shake", slider = [0.0, 1.5, settings.shake], do = set_to.call("shake")},
		{text = "Volume", slider = [0.0, 1.0, settings.volume], do = set_to.call("volume")},
		{text = "Music", slider = [0.0, 1.0, settings.music], do = set_to.call("music")},
		{text = "Fullscreen: %s" % ("on" if settings.fullscreen else "off"), do = func():
			settings.fullscreen = not settings.fullscreen
			Game.apply_settings()
			_settings(back)}], "Done")
	menu.closed.connect(func():
		Game.save.store()
		menu = null
		back.call())

func _sea() -> Node3D:
	var sea := Node3D.new()
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0.008, 0.05, 0.075)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.3, 0.6, 0.65)
	air.ambient_light_energy = 0.5
	air.fog_enabled = true
	air.fog_mode = Environment.FOG_MODE_DEPTH
	air.fog_depth_end = 70
	air.fog_light_color = Color(0.01, 0.09, 0.12)
	air.fog_density = 0.95
	air.glow_enabled = true
	var holder := WorldEnvironment.new()
	holder.environment = air
	sea.add_child(holder)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, 30, 0)
	sun.light_color = Color(0.5, 1, 0.95)
	sun.light_energy = 1.5
	sea.add_child(sun)
	ride_sub = CityView.submarine(Data.SKINS[Game.save.data.skin])
	sea.add_child(ride_sub)
	for side in [-0.6, 0.6]:
		var beam := SpotLight3D.new()
		beam.position = Vector3(side, 0.1, -4.4)
		beam.spot_range = 40
		beam.spot_angle = 24
		beam.light_energy = 6
		beam.light_color = Color(0.7, 1, 0.95)
		ride_sub.add_child(beam)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var rock := SurfaceTool.new()
	rock.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 150:
		var x := rng.randf_range(8, 45) * (1 if i % 2 else -1)
		Looks.box(rock, Vector3(x, rng.randf_range(-16, -6), rng.randf_range(-190, 20)), Vector3(rng.randf_range(3, 10), rng.randf_range(6, 26), rng.randf_range(3, 10)), Color(0.12, 0.2, 0.24))
	var rocks := MeshInstance3D.new()
	rocks.mesh = rock.commit()
	rocks.material_override = Paint.solid("road")
	sea.add_child(rocks)
	for colour in [Color(1, 0.2, 0.7), Color(0.2, 0.95, 1), Color(1, 0.75, 0.3)]:
		var lights := SurfaceTool.new()
		lights.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 60:
			Looks.box(lights, Vector3(rng.randf_range(-26, 26), rng.randf_range(-12, 12), rng.randf_range(-215, -200)), Vector3(rng.randf_range(0.4, 1.4), rng.randf_range(0.4, 3.5), 0.3), Color.WHITE)
		var city := MeshInstance3D.new()
		city.mesh = lights.commit()
		city.material_override = Paint.glow(colour, 1.4)
		sea.add_child(city)
	var eye := Camera3D.new()
	eye.position = Vector3(9, 3.2, 9)
	eye.rotation_degrees = Vector3(-8, 38, 0)
	eye.name = "eye"
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(6, 5, 3)
	lamp.omni_range = 16
	lamp.light_energy = 2.5
	lamp.light_color = Color(0.75, 1, 0.95)
	ride_sub.add_child(lamp)
	sea.add_child(eye)
	return sea

func home() -> void:
	_clear()
	stage = "house"
	var house := House.new()
	world = house
	add_child(house)
	house.start(Game.save, root)
	house.leave.connect(ride)
	Sfx.at_home()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func ride(offer: Dictionary) -> void:
	_clear()
	stage = "ride"
	ride_offer = offer
	ride_left = 5.0
	world = _sea()
	add_child(world)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var words := Menu._label("%s\n%s" % [Board.title(offer), Board.details(offer)], 22, Color(0.8, 1, 0.97))
	words.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	words.offset_left = 60
	words.offset_right = -60
	words.offset_top = -150
	root.add_child(words)

func breach(offer: Dictionary) -> void:
	_clear()
	stage = "breach"
	run = Run.new()
	world = run
	run.process_mode = PROCESS_MODE_PAUSABLE
	hud = Hud.new()
	root.add_child(hud)
	run.said.connect(func(text, colour): if hud and hud.run == null: hud.say(text, colour))
	run.setup(Game.save, offer)
	hud.watch(run)
	var hands := Hands.new()
	run.eye.add_child(hands)
	hands.watch(run)
	add_child(run)
	run.eye.make_current()
	run.player.human = true
	run.finished.connect(_result)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Game.offers = []

func _result() -> void:
	stage = "result"
	await get_tree().create_timer(1.6).timeout
	if stage != "result":
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var r: Dictionary = run.result
	var rows := [{text = "Salvage brought home: %d%s" % [r.salvage, "" if r.shares < 2 else "   (%d shared between %d divers)" % [r.pot, r.shares]], colour = Color(1, 0.85, 0.4)},
		{text = "Surge %d     %d kills     %d:%02d inside     Score %d" % [r.level, r.kills, int(r.time) / 60, int(r.time) % 60, r.score]}]
	if r.left:
		for pair in [[r.powers, Data.POWERS, "New boss power"], [r.pets, Data.PETS, "New creature"], [r.people, Data.PEOPLE, "Now playable"]]:
			for id in pair[0]:
				rows.append({text = "%s: %s" % [pair[2], pair[1][id].name], colour = Color(0.5, 1, 0.9)})
	if not r.left and run.chips:
		rows.append({text = "A copy of you will carry your chips next time. Take them back.", colour = Color(0.6, 0.9, 1)})
	var day: String = run.breach.get("daily", "")
	if day:
		rows.append({text = "Copy your daily result to send to friends", do = func():
			DisplayServer.clipboard_set("Water Game daily %s: %s, score %d, %d kills" % [day, "escaped" if r.won else "sank", r.score, r.kills])})
	rows.append({text = "Go home", do = home})
	menu = Menu.open(root, "ESCAPED" if r.won else ("BARELY OUT" if r.left else "YOU DIED"), "The chips burn out. Everything at home is yours." if r.left else "You keep half of the salvage. Everything at home is safe.", rows, "")

func _process(delta: float) -> void:
	if stage in ["ride", "title"] and world:
		ride_sub.position.y = sin(Time.get_ticks_msec() * 0.0008) * 0.3
		ride_sub.rotation.z = sin(Time.get_ticks_msec() * 0.0006) * 0.03
	if stage == "ride":
		ride_left -= delta
		ride_sub.position.z -= delta * 26
		var eye: Camera3D = world.get_node("eye")
		eye.position.z = ride_sub.position.z + 9
		if ride_left <= 0:
			breach(ride_offer)
	elif stage == "breach" and run:
		var player := run.player
		var fighting := 1.0 if (run.boss and run.boss.alive) or run.enemies_near(player.place, 22).any(func(e): return e.awake) else 0.0
		Sfx.in_market(run.water > run.eye.position.y, run.clock.danger(), player.health / player.max_health, fighting)

func _unhandled_input(event: InputEvent) -> void:
	if stage == "ride" and event is InputEventMouseButton and event.pressed and ride_left < 4.3:
		ride_left = 0
	if event.is_action_pressed("ui_cancel") and stage in ["breach", "house"] and (menu == null or not is_instance_valid(menu)):
		get_viewport().set_input_as_handled()
		if stage == "house" and world.menu:
			return
		pause()

func pause() -> void:
	if stage == "breach" and run.over:
		return
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var rows := [{text = "Settings", do = func(): _settings(pause)}]
	if stage == "breach":
		rows.append({text = "Give up this Breach", note = "Counts as dying. You keep half of the salvage.", do = func():
			menu.queue_free()
			menu = null
			get_tree().paused = false
			run.die()})
	else:
		rows.append({text = "Title screen", do = title})
	rows.append({text = "Quit the game", note = "Leaving now counts as dying in this Breach." if stage == "breach" else "", do = _quit})
	menu = Menu.open(root, "Paused", "", rows, "Back")
	menu.closed.connect(func():
		menu = null
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and stage == "breach" and menu == null and run and run.player.human and not run.player.bot:
		pause()

func _quit() -> void:
	Game.save.store()
	get_tree().quit()
