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
var ride_veil: ColorRect
var ride_offer := {}
var ride_sub: Node3D
## Dark while a market is built, which takes a second or two in which nothing moves.
var curtain: ColorRect
const DOCKING := 0.35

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
	process_mode = PROCESS_MODE_INHERIT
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
	var waits: Dictionary = Game.save.data.dive
	world = _sea(waits.offer.depth if waits else 1)
	add_child(world)
	Sfx.at_home()
	var first := [{text = "Go home", do = home}]
	if waits:
		# The submarine still lies at the dock, between two markets.
		first = [{text = Lang.t("Dive deeper: %s") % Board.title(waits.offer), note = Board.details(waits.offer), colour = Color(0.45, 1, 0.65), do = func(): ride(Dive.offer(Game.save))},
			{text = Lang.t("Go home with %d salvage") % waits.pot, note = "The chips burn out.", do = func():
				Dive.leave(Game.save)
				Sfx.play("win")
				home()}]
	menu = Menu.open(root, "WATER GAME", note if note else ("Your submarine waits at the dock. Everything is where you left it." if waits else "Sunken cities. Bad chips. One submarine."), first + [
		{text = "How to play", do = _help}, {text = "Settings", do = func(): _settings(title)}, {text = "Quit", do = _quit}], "")
	menu.heading.add_theme_font_size_override("font_size", 64)
	menu.to_the_left(444)
	world.get_node("eye").h_offset = -4.5

func _help() -> void:
	menu.queue_free()
	menu = Menu.open(root, "How to play", "", [
		{text = "Take the submarine to a sunken city. Finish the objective, beat the boss, and get back to the dock."},
		{text = "The clock makes everything harder: more enemies, and at the end the glass breaks and the sea comes in. Your helmet closes by itself under water. Kills heal you, most of all up close. Fighting raises your Surge, which makes you stronger until the Breach ends."},
		{text = "At the submarine you can go home, or dive deeper into another market with everything you carry. It is worth more down there, and it is worse."},
		{text = "Other divers may show up. Talk to them for a deal and split everything, or fight them for it."},
		{text = "W A S D move    Space jump    Shift slide    Ctrl crouch\nLeft mouse shoot    Right mouse aim    R reload    1 2 3 or wheel change gun\nE use, talk, pick up    Tab see your chips    M map\nQ possess the enemy you aim at    F turret    G boss power\nC crew ability    X crew follow or stay    Esc pause", colour = Color(0.5, 1, 0.9)}])
	menu.closed.connect(func(): title())

func _settings(back: Callable) -> void:
	if menu:
		menu.queue_free()
	var settings: Dictionary = Game.save.data.settings
	var set_to := func(key: String) -> Callable: return func(value: float):
		settings[key] = value
		Game.apply_settings()
		if key == "view" and run:
			run.eye.fov = value
	var turn_sight := func(by: int):
		settings.sight = Video.next(Data.CROSSHAIRS.keys(), settings.sight, by)
		menu.refresh()
	menu = Menu.open(root, "Settings", "", [
		{text = "Video", note = "Resolution, gamma, quality and speed.", do = func(): _video(back)},
		{text = Lang.t("Language: %s") % Lang.NAMES[Lang.now], do = func():
			settings.language = "en" if Lang.now == "pt" else "pt"
			Game.apply_settings()
			_say_it_again()
			_settings(back)},
		{text = "Mouse speed", slider = [0.2, 3.0, settings.mouse], do = set_to.call("mouse")},
		{text = "Field of view", slider = [60.0, 110.0, settings.view, 1.0], do = set_to.call("view")},
		{text = "", say = func(): return Lang.t("Crosshair: %s") % Lang.t(Data.CROSSHAIRS[settings.sight][0]), hint = Callable(), turn = turn_sight, do = turn_sight.bind(1)},
		{text = "Screen shake", slider = [0.0, 1.5, settings.shake], do = set_to.call("shake")},
		{text = "Volume", slider = [0.0, 1.0, settings.volume], do = set_to.call("volume")},
		{text = "Music", slider = [0.0, 1.0, settings.music], do = set_to.call("music")},
		], "Done")
	menu.closed.connect(func():
		Game.save.store()
		menu = null
		back.call())

## Resolution, light and how much work the picture may be. Everything shows at once behind the menu.
func _video(back: Callable) -> void:
	menu.queue_free()
	var settings: Dictionary = Game.save.data.settings
	var screen := DisplayServer.screen_get_size(get_window().current_screen)
	var yes := func(is_on: bool) -> String: return Lang.t("Yes") if is_on else Lang.t("No")
	var part := func(name: String) -> Variant: return (settings.parts if settings.quality == "own" else Video.PRESETS[Video.level(settings)])[name]
	# A row that goes one step further with every click, and both ways with the arrow keys.
	var row := func(words: Callable, turn: Callable, note := Callable()) -> Dictionary:
		var turned := func(by: int):
			turn.call(by)
			Game.apply_settings()
			menu.refresh()
		return {text = "", say = words, hint = note, turn = turned, do = turned.bind(1)}
	var whether := func(words: String, name: String) -> Dictionary:
		return row.call(func(): return Lang.t(words) % yes.call(part.call(name)), func(_by): Video.change(settings, name, not part.call(name)))
	var set_to := func(key: String) -> Callable: return func(value: float):
		settings[key] = value
		Game.apply_settings()
	menu = Menu.open(root, "Video", "", [
		row.call(func(): return Lang.t("Quality: %s") % Lang.t(Video.NAMES[settings.quality]) + (" (%s)" % Lang.t(Video.NAMES[Video.level(settings)]) if settings.quality == "auto" else ""),
			func(by: int):
				settings.quality = Video.next(Video.QUALITIES, settings.quality, by)
				settings.guess = "",
			func(): return Lang.t(Video.ABOUT[settings.quality])),
		row.call(func(): return Lang.t("Resolution: %s") % ("%d x %d" % [Video.wanted(settings, screen).x, Video.wanted(settings, screen).y]),
			func(by: int):
				var one: Vector2i = Video.next(Video.sizes(screen), Video.wanted(settings, screen), by)
				settings.screen = "%dx%d" % [one.x, one.y]),
		row.call(func(): return Lang.t("Fullscreen: %s") % Lang.t("on" if settings.fullscreen else "off"), func(_by): settings.fullscreen = not settings.fullscreen),
		{text = "Brightness", slider = [0.6, 2.0, settings.brightness], do = set_to.call("brightness")},
		{text = "Gamma", slider = [0.6, 1.8, settings.gamma], do = set_to.call("gamma")},
		row.call(func(): return Lang.t("The world is drawn at %d%%") % roundi(part.call("scale") * 100),
			func(by: int): Video.change(settings, "scale", Video.next(Video.SCALES, Video.nearest(Video.SCALES, part.call("scale")), by)),
			func(): return Lang.t("Less is faster. Words stay sharp.")),
		row.call(func(): return Lang.t("Details: %s") % Lang.t(Video.NAMES[part.call("detail")]), func(by: int): Video.change(settings, "detail", Video.next(Video.DETAILS, part.call("detail"), by))),
		whether.call("Reflections: %s", "mirrors"),
		whether.call("Glow: %s", "glow"),
		whether.call("Light in the air: %s", "haze"),
		whether.call("Shadows: %s", "shadows"),
		row.call(func(): return Lang.t("Smooth edges: %s") % Lang.t(Video.EDGES[part.call("edges")]), func(by: int): Video.change(settings, "edges", Video.next(Video.EDGES.keys(), part.call("edges"), by))),
		row.call(func(): return Lang.t("V-Sync: %s") % yes.call(settings.vsync), func(_by): settings.vsync = not settings.vsync),
		row.call(func(): return Lang.t("Most frames a second: %s") % (str(settings.limit) if settings.limit else Lang.t("No limit")), func(by: int): settings.limit = Video.next(Video.LIMITS, settings.limit, by)),
		row.call(func(): return Lang.t("Show frames a second: %s") % yes.call(settings.counter), func(_by): settings.counter = not settings.counter),
		], "Done")
	menu.closed.connect(func():
		Game.save.store()
		_settings(back))

## After a change of language: what hangs on the walls is written again.
func _say_it_again() -> void:
	if stage == "house" and world is House:
		world.speak()
	elif stage == "breach" and run and run.view:
		run.view.speak()

## The open sea with your submarine in it, for the title.
func _sea(depth := 1) -> Node3D:
	var sea := Sea.new()
	sea.start({seed = 21, floor = -8.0, middle = Vector3(0, 0, -60), keep_out = Rect2(-3.9, -150, 7.8, 175), reach = 150.0, plants = 420, bubbles = 9, fish = 1.4, pass_high = 7.0})
	if depth > 1:
		# Darker and greener, the further down you go.
		var much := minf(1, 0.65 + 0.2 * (depth - 2))
		sea.down = much
		sea.environment.fog_light_color = sea.environment.fog_light_color.lerp(Color(0.01, 0.13, 0.09), much)
		sea.environment.ambient_light_color = sea.environment.ambient_light_color.lerp(Color(0.25, 0.75, 0.5), much)
		sea.environment.fog_depth_end = lerpf(125, 70, much)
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
	ride_left = Ride.LONG
	Sfx.on_the_way()
	world = Ride.new()
	add_child(world)
	world.start(offer, Data.SKINS[Game.save.data.skin])
	world.eye.make_current()
	ride_veil = ColorRect.new()
	ride_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ride_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(ride_veil)
	_ride_on(0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var words := Menu._label("%s\n%s\n\n%s" % [Board.title(offer), Board.details(offer), Lang.t(Board.TIPS.pick_random())], 22, Color(0.8, 1, 0.97))
	Menu.outlined(words)
	words.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	words.offset_left = 60
	words.offset_right = -60
	words.offset_top = -210
	root.add_child(words)
	curtain = _curtain(0.0)
	var docking := Menu._label(Lang.t("Docking..."), 22, Color(0.45, 0.9, 1))
	docking.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	docking.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	docking.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	curtain.add_child(docking)

func _curtain(shut: float) -> ColorRect:
	var made := ColorRect.new()
	made.color = Color(0.005, 0.01, 0.03)
	made.modulate.a = shut
	made.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(made)
	return made

func _ride_on(delta: float) -> void:
	ride_left -= delta
	world.tick(delta)
	ride_veil.color = Color(world.colour() * 0.6, world.veil())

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
	run.trade.connect(_trade)
	run.docked.connect(_docked)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Game.offers = []
	curtain = _curtain(1.0)
	curtain.create_tween().tween_property(curtain, "modulate:a", 0.0, 0.5)
	if not Game.save.data.taught:
		hud.teach()
		get_tree().paused = true
		# The lesson moves and hears your clicks from here, while everything else stands still.
		process_mode = PROCESS_MODE_ALWAYS

## The world waits as long as you learn what the bowl is, and not while a menu is open.
func _teach(delta: float) -> void:
	if menu and is_instance_valid(menu):
		return
	if not run.over:
		hud.lesson.live(delta)
	if run.over or hud.lesson.over:
		hud.taught()
		Game.save.data.taught = 1
		Game.save.store()
		process_mode = PROCESS_MODE_INHERIT
		_wake()

## Back to the game from whatever stopped it.
func _wake() -> void:
	menu = null
	get_tree().paused = hud != null and hud.lesson != null
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## The counter of the black market. The world waits while you look around.
func _trade() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Stall.open(root, run, func(now: Menu): menu = now, func():
		menu = null
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)

## Home, or deeper? Nothing is settled before you choose.
func _docked() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var below := Dive.below(run.breach, Game.save.data.bosses)
	var share: int = Bargain.split(run.pot, run._weights())[0]
	var down := func(then: Callable):
		get_tree().paused = false
		run.dive()
		Sfx.play("win")
		then.call()
	menu = Menu.open(root, "The submarine is ready", Lang.t("You carry %d salvage. Boss powers and creatures are yours from here on.") % share, [
		{text = Lang.t("Go home with %d salvage") % share, note = "Safe. The chips burn out.", do = func():
			menu.queue_free()
			menu = null
			get_tree().paused = false
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			run.escape()},
		{text = Lang.t("Dive deeper: %s") % Board.title(below), colour = Color(0.45, 1, 0.65),
			note = Board.details(below) + "\n" + Lang.t("You keep your chips, guns, Surge and health. If you die down there, half of everything you carry is lost."),
			do = down.bind(func(): ride(Dive.offer(Game.save)))},
		{text = "Dive deeper on another day", note = "The submarine waits at the dock. You can close the game.", do = down.bind(title)}], "Stay here for now")
	menu.closed.connect(func():
		menu = null
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)

func _result() -> void:
	stage = "result"
	await get_tree().create_timer(1.6 if run.player.alive else 3.0).timeout
	if stage != "result":
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var r: Dictionary = run.result
	var rows := [{text = Lang.t("Salvage brought home: %d%s") % [r.salvage, "" if r.shares < 2 else "   " + Lang.t("(%d shared between %d divers)") % [r.pot, r.shares]], colour = Color(1, 0.85, 0.4)},
		{text = Lang.t("Surge %d     %d kills     %d:%02d inside     Score %d") % [r.level, r.kills, int(r.time) / 60, int(r.time) % 60, r.score]}]
	if r.killer:
		rows.append({text = Lang.t("What killed you: %s") % Lang.t(r.killer), colour = Color(1, 0.45, 0.4)})
	if r.best:
		rows.append({text = Lang.t("Best moment: %s") % Moments.say(r.best), colour = Color(1, 0.6, 0.85)})
	if r.chips or r.blacks:
		rows.append({text = Lang.t("Your chips: %s") % Run.list_of(r.blacks, r.chips), colour = Color(0.75, 0.7, 1)})
	if r.left:
		for pair in [[r.powers, Data.POWERS, "New boss power"], [r.pets, Data.PETS, "New creature"]]:
			for id in pair[0]:
				rows.append({text = "%s: %s" % [Lang.t(pair[2]), Lang.t(pair[1][id].name)], colour = Color(0.5, 1, 0.9)})
	if not r.left and run.chips:
		rows.append({text = "A copy of you will carry your chips next time. Take them back.", colour = Color(0.6, 0.9, 1)})
	rows.append({text = "Go home", do = home})
	var day: String = run.breach.get("daily", "")
	if day:
		rows.append({text = "Copy your daily result to send to friends", do = func():
			DisplayServer.clipboard_set(Lang.t("Water Game daily %s: %s, depth %d, score %d, %d kills") % [day, Lang.t("escaped" if r.won else "sank"), r.depth, r.score, r.kills])})
	menu = Menu.open(root, (Lang.t("ESCAPED FROM DEPTH %d") % r.depth if r.depth > 1 else "ESCAPED") if r.won else ("BARELY OUT" if r.left else "YOU DIED"), "The chips burn out. Everything at home is yours." if r.left else "You keep half of the salvage. Everything at home is safe.", rows, "")

func _process(delta: float) -> void:
	if stage == "breach" and run and not run.over and not get_tree().paused and get_window().has_focus():
		if Video.watch(delta, Game.save.data.settings, get_tree()):
			run.say("The picture is simpler now, so that the game runs smoothly.", Color(0.6, 1, 0.9))
	if run and hud and hud.lesson:
		_teach(delta)
	if stage == "title" and world:
		ride_sub.find_child("screw", true, false).rotation.z += delta * 2
		ride_sub.position.y = sin(Time.get_ticks_msec() * 0.0008) * 0.3
		ride_sub.rotation.z = sin(Time.get_ticks_msec() * 0.0006) * 0.03
	if stage == "ride":
		_ride_on(delta)
		# Only after it was dark for one picture.
		if curtain.modulate.a >= 1:
			breach(ride_offer)
		else:
			curtain.modulate.a = clampf(1 - ride_left / DOCKING, 0, 1)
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
	if stage == "ride" and event is InputEventMouseButton and event.pressed and ride_left < Ride.LONG - 0.7:
		ride_left = minf(ride_left, DOCKING)
	elif stage == "breach" and hud and hud.lesson and (menu == null or not is_instance_valid(menu)):
		if (event is InputEventMouseButton and event.pressed) or event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			hud.lesson.next()
			return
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
	menu.closed.connect(_wake)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and stage == "breach" and menu == null and run and run.player.human and not run.player.bot:
		pause()

func _quit() -> void:
	Game.save.store()
	get_tree().quit()
