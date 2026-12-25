extends Node
## Plays through the real screens with real key presses and mouse moves, and says what did not work.
## godot --path game --audio-driver Dummy -- --hands

var main: Node
var wrong := 0
var seen := 0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		print("HANDS needs a window: without one there is no mouse and no picture")
		get_tree().quit(1)
		return
	_go.call_deferred()

func _check(fine: bool, what: String) -> void:
	seen += 1
	if not fine:
		wrong += 1
		print("HANDS wrong: ", what)

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout

func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)

func _press(code: Key, seconds := 0.08) -> void:
	_key(code, true)
	await _wait(seconds)
	_key(code, false)
	await _wait(0.08)

func _mouse(by: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = by
	event.screen_relative = by
	Input.parse_input_event(event)
	await _wait(0.08)

func _button(which: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = which
	event.pressed = down
	event.position = get_viewport().get_visible_rect().size / 2
	Input.parse_input_event(event)

func _go() -> void:
	Game.save = Save.new("user://hands.json")
	Game.save.data = Save.DEFAULTS.duplicate(true)
	Game.save.data.taught = 1
	Game.save.data.merge({salvage = 1000, rooms = ["trophies"], powers = ["quake"], power = "quake", crew = ["breacher"], team = ["breacher"]}, true)
	main.title()
	await _wait(0.4)
	await _press(KEY_ENTER)
	await _wait(0.3)
	_check(main.stage == "house", "Enter on the title goes home")
	var house: House = main.world
	_check(house.scene == "mirror" and house.menu != null, "the first visit starts at the mirror")
	await _wait(0.2)
	var worn: String = Game.save.data.look.helmet
	await _press(KEY_RIGHT)
	_check(Game.save.data.look.helmet != worn, "the right arrow changes the helmet")
	await _wait(0.1)
	await _press(KEY_LEFT)
	_check(Game.save.data.look.helmet == worn, "and the left arrow changes it back")
	await _press(KEY_ESCAPE)
	_check(house.menu == null and house.scene == "", "Escape leaves the mirror")
	_check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "the mouse steers at home")
	var before := house.place
	await _press(KEY_D, 0.5)
	_check(house.place.distance_to(before) > 1, "walking at home")
	var turned := house.yaw
	await _mouse(Vector2(200, 0))
	_check(house.yaw < turned, "looking around at home")
	# Every station opens, and Escape closes it again.
	for id in House.STATIONS:
		var at: Vector3 = House.STATIONS[id].at
		if house.view.shutters.has(id) and house.view.shutters[id].visible:
			at = house.view.shutters[id].position
		for i in 40:
			var spot := at + Vector3(1.5, 0, 0).rotated(Vector3.UP, i * TAU / 20) * (1.0 if i < 20 else 1.6)
			spot.y = 0
			if house._stands(spot):
				house.place = spot
				break
		await _wait(0.1)
		_check(house.near == id, "standing by the %s, got '%s'" % [id, house.near])
		await _press(KEY_E)
		if id == "chair":
			_check(house.menu == null and house.view.me.visible, "you sit down first")
			await _press(KEY_E)
		_check(house.menu != null, "E opens the %s" % id)
		await _press(KEY_ESCAPE)
		_check(house.menu == null and not get_tree().paused, "Escape closes the %s" % id)
		await _wait(1.8 if id == "chair" else 0.0)
		_check(house.scene == "", "free again after the %s" % id)
	# Buy a room and an augmentation with the keyboard.
	house.use("crew")
	await _wait(0.1)
	await _press(KEY_ENTER)
	_check("crew" in Game.save.data.rooms, "Enter repairs a room")
	await _press(KEY_ESCAPE)
	house.use("chair")
	await _wait(3.2)
	await _press(KEY_ENTER)
	_check(Game.save.data.augmentations.size() == 1, "Enter buys an augmentation")
	await _press(KEY_ESCAPE)
	await _wait(1.8)
	await _press(KEY_ESCAPE)
	_check(get_tree().paused and main.menu != null, "Escape pauses at home")
	await _press(KEY_ESCAPE)
	_check(not get_tree().paused, "Escape resumes at home")
	house.use("board")
	await _wait(0.1)
	await _press(KEY_ENTER)
	_check(main.stage == "ride", "picking a Breach starts the ride")
	await _wait(1.0)
	_button(MOUSE_BUTTON_LEFT, true)
	await _wait(0.1)
	_button(MOUSE_BUTTON_LEFT, false)
	await _wait(0.5)
	_check(main.stage == "breach", "a click skips the ride")
	var run: Run = main.run
	run.quiet = true
	for body in run.bodies.duplicate():
		if body is Enemy:
			run.remove(body)
	var me := run.player
	before = me.place
	await _press(KEY_W, 0.4)
	_check(me.place.distance_to(before) > 1, "W walks")
	turned = me.yaw
	await _mouse(Vector2(300, -40))
	_check(me.yaw < turned and me.pitch > 0, "the mouse looks right and up")
	_button(MOUSE_BUTTON_LEFT, true)
	await _wait(0.15)
	_button(MOUSE_BUTTON_LEFT, false)
	_check(me.gun().ammo < me.gun().data.magazine, "a click shoots")
	await _press(KEY_R)
	_check(me.gun().reloading > 0, "R reloads")
	before = me.place
	await _press(KEY_SPACE, 0.12)
	_check(me.place.y > before.y + 0.2 or me.position.y > before.y + 0.2, "Space jumps")
	await _wait(0.8)
	var slow := me.place
	await _press(KEY_SHIFT, 0.2)
	_check(me.place.distance_to(slow) > 1.5, "Shift slides")
	await _wait(0.8)
	_key(KEY_CTRL, true)
	await _wait(0.15)
	_check(me.low > 0.95, "Ctrl crouches at once")
	_key(KEY_CTRL, false)
	await _wait(0.15)
	_check(me.low < 0.05, "letting go of Ctrl stands up")
	_button(MOUSE_BUTTON_RIGHT, true)
	await _wait(0.2)
	_check(me.aiming > 0.5, "the right button aims")
	_button(MOUSE_BUTTON_RIGHT, false)
	me.guns.append(Gun.new(Data.GUNS.shotgun))
	await _press(KEY_2)
	_check(me.held == 1, "2 picks the second gun")
	_button(MOUSE_BUTTON_WHEEL_UP, true)
	await _wait(0.1)
	_check(me.held == 0, "the wheel changes gun")
	run.power_wait = 0
	await _press(KEY_G)
	_check(run.power_wait > 0, "G uses the boss power")
	await _press(KEY_F)
	_check(run.turrets.size() == 1, "F places the turret")
	run.crew[0].order_wait = 0
	await _press(KEY_C)
	_check(run.crew[0].order_wait > 0, "C orders the crew")
	await _press(KEY_X)
	_check(not run.crew[0].follow, "X makes the crew hold")
	await _press(KEY_X)
	_key(KEY_TAB, true)
	await _wait(0.1)
	_check(main.hud.show_build, "Tab shows the chips")
	_key(KEY_TAB, false)
	# Possess an enemy straight ahead.
	me.pitch = 0
	var enemy: Enemy = null
	for i in 16:
		me.yaw = i * TAU / 16
		if run.city.sees(me.eyes(), me.eyes() + me.facing() * 7 - Vector3.UP * 0.6):
			enemy = run.spawn("scrapper", run.city.walk(me.place, me.facing() * 5))
			enemy.stun = 5
			break
	me.look_at_point(enemy.chest())
	await _press(KEY_Q)
	_check(me.puppet == enemy, "Q possesses")
	await _press(KEY_Q)
	_check(me.puppet == null, "Q lets go")
	if is_instance_valid(enemy):
		run.remove(enemy)
	# One press takes a chip, and one press opens a chest.
	var chip: String = Data.CHIPS.keys()[8]
	run.drop("chip", chip, me.place)
	await _wait(0.15)
	await _press(KEY_E)
	_check(chip in run.chips, "E takes the chip")
	var chest := run.add_item("chest", "", "Open", me.place, 1.0)
	me.look_at_point(chest.position)
	await _wait(0.15)
	await _press(KEY_E)
	_check(not is_instance_valid(chest) or chest.done, "E opens a chest at once")
	await _wait(1.0)
	for item in run.items.duplicate():
		if item.kind == "chip":
			run.remove_item(item)
	await _press(KEY_ESCAPE)
	_check(get_tree().paused, "Escape pauses")
	var left := run.clock.left
	await _wait(0.4)
	_check(run.clock.left == left, "the clock stops while paused")
	await _video(run)
	await _press(KEY_ESCAPE)
	_check(not get_tree().paused and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "Escape resumes")
	me.guns = [me.guns[0]] as Array[Gun]
	me.held = 0
	# Finish, leave with E, and go home.
	run.complete()
	me.place = run.city.dock
	await _wait(0.2)
	await _press(KEY_E, 2.0)
	_check(main.menu != null and get_tree().paused and not run.over, "holding E at the dock asks: home, or deeper?")
	await _press(KEY_ESCAPE)
	_check(main.menu == null and not get_tree().paused and not run.over, "Escape stays in the market")
	await _wait(0.3)
	await _press(KEY_E, 2.0)
	await _press(KEY_ENTER)
	_check(run.over and run.won, "Enter goes home from there")
	await _wait(2.0)
	_check(main.menu != null, "the result shows")
	await _press(KEY_ENTER)
	await _wait(0.4)
	_check(main.stage == "house" and Game.save.data.escapes == 1, "Enter goes home, and it is saved")
	print("HANDS done: %d checks, %d wrong" % [seen, wrong])
	get_tree().quit(1 if wrong else 0)

## The video menu, over a paused Breach. Every change has to show in the real window.
func _video(run: Run) -> void:
	var settings: Dictionary = Game.save.data.settings
	await _press(KEY_ENTER)
	await _wait(0.2)
	await _press(KEY_ENTER)
	await _wait(0.2)
	_check(main.menu.heading.text == Lang.t("Video"), "two times Enter opens the video menu")
	var air := run.view.environment
	for wanted in Video.LEVELS:
		await _press(KEY_RIGHT)
		_check(settings.quality == wanted, "the right arrow chooses %s" % wanted)
		_check(air.glow_enabled == Video.PRESETS[wanted].glow and air.ssr_enabled == Video.PRESETS[wanted].mirrors and air.volumetric_fog_enabled == Video.PRESETS[wanted].haze, "%s shows at once" % wanted)
		_check(is_equal_approx(get_tree().root.scaling_3d_scale, Video.PRESETS[wanted].scale), "%s: the world is drawn smaller" % wanted)
		await _wait(0.25)
		await _picture("video_" + wanted)
	await _press(KEY_RIGHT)
	_check(settings.quality == "auto", "and around to automatic")
	await _press(KEY_DOWN)
	var root := get_tree().root
	var screen := DisplayServer.screen_get_size(root.current_screen)
	settings.screen = "1280x720"
	await _press(KEY_LEFT)
	await _press(KEY_RIGHT)
	await _wait(0.5)
	_check(settings.screen == "1280x720", "there and back again")
	_check(root.size == Vector2i(1280, 720) or screen.y < 800, "a small window: %s" % root.size)
	await _picture("video_window")
	await _press(KEY_DOWN)
	await _press(KEY_ENTER)
	await _wait(1.0)
	_check(root.mode == Window.MODE_FULLSCREEN, "the whole screen")
	_check(get_viewport().get_visible_rect().size.y == 720, "the menus keep their size: %s" % get_viewport().get_visible_rect().size)
	await _picture("video_small_on_whole_screen")
	await _press(KEY_ENTER)
	await _wait(0.8)
	_check(root.mode == Window.MODE_WINDOWED, "and a window again")
	settings.gamma = 1.8
	Game.apply_settings()
	await _wait(0.2)
	_check(air.adjustment_color_correction != null, "gamma")
	await _picture("video_gamma")
	settings.gamma = 1.0
	settings.counter = true
	Game.apply_settings()
	await _wait(0.6)
	_check("FPS" in Game.counter.text, "how fast it runs")
	settings.counter = false
	settings.screen = ""
	Game.apply_settings()
	_check(Game.counter == null, "and away with it")
	await _press(KEY_ESCAPE)
	_check(main.menu.heading.text == Lang.t("Settings"), "Escape goes back to the settings")
	await _press(KEY_ESCAPE)
	_check(main.menu.heading.text == Lang.t("Paused"), "and back to the pause")

func _picture(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://").path_join("../builds/pictures/h_%s.png" % name).simplify_path())
