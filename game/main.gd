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
var sea_wait := 6.0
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
	menu.heading.add_theme_font_size_override("font_size", 64)
	menu.to_the_left()
	world.get_node("eye").h_offset = -4.5

func _help() -> void:
	menu.queue_free()
	menu = Menu.open(root, "How to play", "", [
		{text = "Take the submarine to a sunken city. Finish the objective, beat the boss, and get back to the dock."},
		{text = "The clock makes everything harder: more enemies, and at the end the glass breaks and the sea comes in. Your helmet closes by itself under water. Kills heal you, most of all up close. Fighting raises your Surge, which makes you stronger until the Breach ends."},
		{text = "Other divers may show up. Talk to them for a deal and split everything, or fight them for it."},
		{text = "W A S D move    Space jump    Shift slide    Ctrl crouch\nLeft mouse shoot    Right mouse aim    R reload    1 2 3 or wheel change gun\nE use, talk, pick up    Tab see your chips\nQ possess the enemy you aim at    F turret    G boss power\nC crew ability    X crew follow or stay    Esc pause", colour = Color(0.5, 1, 0.9)}])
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
		if key == "brightness" and world is House:
			world.sea.environment.adjustment_brightness = value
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

## The open sea with your submarine in it, for the title and the ride.
func _sea() -> Node3D:
	var sea := Sea.new()
	sea.start({seed = 21, floor = -8.0, middle = Vector3(0, 0, -60), keep_out = Rect2(-3.9, -150, 7.8, 175), reach = 150.0, plants = 420, bubbles = 9, fish = 1.4, pass_high = 7.0})
	sea.environment.adjustment_brightness = Game.save.data.settings.brightness
	# The market is the brightest thing down here.
	for part in [Rect2(-70, -200, 55, 90), Rect2(15, -200, 55, 90), Rect2(-60, -225, 120, 20)]:
		sea.add_city(part, 16)
	for i in 7:
		var side := 1 if i % 2 else -1
		var lamp := Models.make("sea_lamp")
		lamp.position = Vector3(side * 6.5, 0, 6 - i * 21)
		lamp.position.y = sea.height_at(lamp.position.x, lamp.position.z)
		lamp.rotation.y = PI if side > 0 else 0.0
		lamp.scale = Vector3.ONE * 1.5
		sea.add_child(lamp)
	var wreck := Models.make("wreck")
	wreck.position = Vector3(-19, sea.height_at(-19, -52), -52)
	wreck.rotation.y = 0.5
	wreck.scale = Vector3.ONE * 1.4
	sea.add_child(wreck)
	ride_sub = CityView.submarine(Data.SKINS[Game.save.data.skin])
	sea.add_child(ride_sub)
	for side in [-0.55, 0.55]:
		var beam := SpotLight3D.new()
		beam.position = Vector3(side, -0.95, -2.7)
		beam.rotation_degrees.x = -7
		beam.spot_range = 45
		beam.spot_angle = 24
		beam.light_energy = 7
		beam.light_color = Color(1, 0.95, 0.75)
		ride_sub.add_child(beam)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(6, 5, 3)
	lamp.omni_range = 16
	lamp.light_energy = 1.6
	lamp.light_color = Color(0.85, 1, 0.95)
	ride_sub.add_child(lamp)
	var eye := Camera3D.new()
	eye.position = Vector3(9, 3.2, 9)
	eye.rotation_degrees = Vector3(-8, 38, 0)
	eye.name = "eye"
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
	if not Game.save.data.looked:
		# The first thing anyone does here is decide who they are.
		Game.save.data.looked = 1
		house.use("mirror")
	Sfx.at_home()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if house.menu else Input.MOUSE_MODE_CAPTURED

func ride(offer: Dictionary) -> void:
	_clear()
	stage = "ride"
	ride_offer = offer
	ride_left = 5.0
	Sfx.on_the_way()
	world = _sea()
	add_child(world)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var words := Menu._label("%s\n%s" % [Board.title(offer), Board.details(offer)], 22, Color(0.8, 1, 0.97))
	Menu.outlined(words)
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
	await get_tree().create_timer(1.6 if run.player.alive else 3.0).timeout
	if stage != "result":
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var r: Dictionary = run.result
	var rows := [{text = "Salvage brought home: %d%s" % [r.salvage, "" if r.shares < 2 else "   (%d shared between %d divers)" % [r.pot, r.shares]], colour = Color(1, 0.85, 0.4)},
		{text = "Surge %d     %d kills     %d:%02d inside     Score %d" % [r.level, r.kills, int(r.time) / 60, int(r.time) % 60, r.score]}]
	if r.left:
		for pair in [[r.powers, Data.POWERS, "New boss power"], [r.pets, Data.PETS, "New creature"]]:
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
		ride_sub.find_child("screw", true, false).rotation.z += delta * (14 if stage == "ride" else 2)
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
		Sfx.in_market(run.under_water(), run.clock.danger(), player.health / player.max_health, float(run.fighting()), run.near_water())
		Sfx.loop("alarm_loop", 1.0 if run.alarm_left > 0 and not run.over else 0.0)
		_hear_the_sea(delta)

## Now and then something large bends or sings, somewhere outside the glass.
func _hear_the_sea(delta: float) -> void:
	sea_wait -= delta
	if sea_wait > 0:
		return
	sea_wait = randf_range(9, 20)
	var way := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(12, 26)
	Sfx.play(["creak", "creak", "bubble", "whale"][randi() % 4], run.player.position + way + Vector3.UP * 5, randf_range(0.5, 0.9))

func _unhandled_input(event: InputEvent) -> void:
	if stage == "ride" and event is InputEventMouseButton and event.pressed and ride_left < 4.3:
		ride_left = 0
	if event.is_action_pressed("ui_cancel") and stage in ["breach", "house"] and (menu == null or not is_instance_valid(menu)):
		get_viewport().set_input_as_handled()
		if stage == "house" and (world.menu or world.scene):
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
