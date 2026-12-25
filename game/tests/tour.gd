extends Node
## Shows the real game to a camera: walks through every screen, plays a Breach by itself,
## saves pictures and measures the frame rate. Uses its own save file.
## godot --path game --audio-driver Dummy -- --tour [map number] [event]

var main: Node
var frames: Array[float] = []
var measuring := false

func _ready() -> void:
	_go.call_deferred()

func _process(delta: float) -> void:
	if measuring:
		frames.append(delta)

func _picture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://").path_join("../builds/pictures").simplify_path()
	DirAccess.make_dir_recursive_absolute(folder)
	get_viewport().get_texture().get_image().save_png(folder.path_join(name + ".png"))

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

## Everyone in the game side by side, to judge their looks.
func _line_up() -> void:
	main._clear()
	var stage := Node3D.new()
	main.world = stage
	main.add_child(stage)
	var x := -9.0
	for kind in ["scrapper", "gunner", "skimmer", "enforcer", "turret", "drone", "diver", "raider"]:
		var glow: Color = Data.ENEMIES[kind].get("glow", Color(1, 0.4, 0.3)) if Data.ENEMIES.has(kind) else Color(0.4, 1, 0.8)
		var one := Looks.figure(kind, glow, glow, 1.0)
		one.position = Vector3(x, 0, 0)
		one.rotation.y = PI + 0.4
		stage.add_child(one)
		x += 2.0
	x = -9.0
	for id in Data.BOSSES:
		var one := Looks.figure("boss_" + id, Data.BOSSES[id].glow, Data.BOSSES[id].glow, Data.BOSSES[id].size)
		one.position = Vector3(x, 0, -6)
		one.rotation.y = PI + 0.3
		stage.add_child(one)
		x += 4.6
	x = -9.0
	for kind in ["chest", "reactor", "terminal", "seal", "valve", "vault", "bomb", "prisoner", "relay", "bench", "idol", "creature", "chip", "gun", "health"]:
		var one := Looks.item(kind, "lamp_squid" if kind == "creature" else "")
		one.position = Vector3(x * 1.5, 0, 4) if kind != "reactor" else Vector3(13, 0, -4)
		one.scale = Vector3.ONE * 0.7
		stage.add_child(one)
		x += 1.25
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 25, 0)
	stage.add_child(sun)
	var eye := Camera3D.new()
	eye.position = Vector3(0, 4.2, 13)
	eye.rotation_degrees.x = -11
	stage.add_child(eye)
	await _wait(0.4)
	await _picture("figures")

func _go() -> void:
	var words := OS.get_cmdline_user_args()
	var number := int(words[1]) if words.size() > 1 else 7
	var event: String = words[2] if words.size() > 2 else "calm"
	var tag := "%d_%s" % [number, event]
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Game.save = Save.new("user://tour_%s.json" % tag)
	Game.save.data = Save.DEFAULTS.duplicate(true)
	Game.save.data.taught = 1
	Game.save.data.merge({salvage = 400, rooms = ["crew", "range", "aquarium", "trophies"], crew = ["breacher", "stitcher"], team = ["breacher"], pets = ["lamp_squid", "coin_crab"],
		bosses = ["warden", "static"], powers = ["arc", "swarm"], power = "arc", people = ["moss", "vex", "juno"], augmentations = ["thermal", "steady", "quick_hands"]}, true)
	if event == "calm":
		main.title()
		await _wait(0.8)
		await _picture("title")
		Game.save.data.looked = 1
		main.home()
		main.world.place = Vector3(-6, 0, 6.8)
		main.world.yaw = -0.75
		main.world.pitch = -0.12
		await _wait(0.8)
		await _picture("house")
		main.world.place = Vector3(9, 0, 6)
		main.world.yaw = 0.9
		await _wait(0.4)
		await _picture("house2")
		main.world.use("board")
		await _wait(1.6)
		await _picture("board")
		main.world.menu.close()
		main.world.use("chair")
		await _wait(3.8)
		await _picture("chair")
		await _line_up()
	var offer := {number = number, objective = "reactor", boss = "anchor", event = event, rivals = ["greedy"], elapsed = 0.0, district = "blackwater" if event == "gang_war" else "market"}
	main.ride(offer)
	await _wait(1.6)
	if event == "calm":
		await _picture("ride")
	while main.stage == "ride":
		await get_tree().process_frame
	var run: Run = main.run
	await _wait(1.0)
	await _picture("dock_" + tag)
	run.player.bot = Bot.new(run)
	run.player.bot.tough = true
	measuring = true
	for i in 5:
		await _wait(5.0)
		await _picture("play%d_%s" % [i, tag])
	# Stand on an open street, with the boss and some enemies in plain sight.
	var bot := run.player.bot
	for tile in run.city.nodes.size():
		var spot := run.city.node_position(tile)
		if spot.y == 0 and run.city.leak.has_point(Vector2(spot.x, spot.z)) and run.city.sees(spot + Vector3.UP * 0.5, spot + Vector3(16, 0.5, 0)) and run.city.sees(spot + Vector3.UP * 0.5, spot + Vector3(9, 0.5, 4)) and run.city.sees(spot + Vector3.UP * 0.5, spot + Vector3(9, 0.5, -4)):
			run.player.place = spot
			break
	run.player.bot = null
	run.player.human = false
	run.player.controls.fire = false
	run.player.controls.move = Vector2.ZERO
	run.player.yaw = -PI / 2
	run.player.pitch = 0.06
	run.wake_boss()
	run.boss.place = run.player.place + Vector3(8, 0, 0)
	var kinds := Data.ENEMIES.keys()
	for i in kinds.size():
		run.spawn(kinds[i], run.city.walk(run.player.place + Vector3(8, 0, 0), Vector3(0, 0, [-3.5, 3.5, -2.2, 2.2, 5][i % 5]))).awake = true
	await _wait(0.35)
	await _picture("fight_" + tag)
	run.player.bot = bot
	await _wait(1.8)
	await _picture("boss_" + tag)
	run.clock.left = 100
	run.call_group_in(40, true)
	await _wait(7.0)
	await _picture("late_" + tag)
	measuring = false
	var bodies := run.bodies.size()
	frames.sort()
	var total := 0.0
	for each in frames:
		total += each
	print("TOUR %s: average %.0f frames a second, slowest 1%% below %.0f, slowest frame %.0f ms, %d bodies at the end" % [tag, frames.size() / total, 1 / frames[int(frames.size() * 0.99)], frames[-1] * 1000, bodies])
	run.boss = run.boss
	run.complete()
	run.escape()
	await _wait(2.2)
	await _picture("result_" + tag)
	get_tree().quit()
