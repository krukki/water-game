extends Node3D
## Pictures of a fight, as the player sees it:
## godot --path game res://tests/fight.tscn -- <gun>[+gun] <name:moment[:look]> ...
## A moment is a number of steps of 1/60 s after everyone is in place. look is one of
## calm, shoot, reload, aim, dead (BLOW says from what), gone (you die). ENEMIES lists who is there, HP your health, BOSS a boss.
## Everyone stands in the street of the bazaar. AT=x,y,z puts them somewhere else, in HALL counted from its corner. GIVE="chip:ricochet deal:loud_heart" are yours from the start,
## NEAR="chip:ricochet chest:" lies in front of you, and CHIPS="id id" are already in your slots.
var here := Vector3.INF

func _ready() -> void:
	_go.call_deferred()

func _go() -> void:
	var words := OS.get_cmdline_user_args()
	if OS.has_environment("AT"):
		var at := OS.get_environment("AT").split_floats(",")
		here = Vector3(at[0], at[1], at[2])
	var hall := OS.get_environment("HALL").replace("_", " ") if OS.has_environment("HALL") else "BAZAAR"
	Sea.time = Sea.DAY * float(OS.get_environment("HOUR") if OS.has_environment("HOUR") else "0.4")
	var save := Save.new("user://fight.json")
	save.data = Save.DEFAULTS.duplicate(true)
	Game.save = save
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	var hud := Hud.new()
	root.add_child(hud)
	var run := Run.new()
	run.manual = true
	run.quiet = true
	run.setup(save, {number = 7, objective = "reactor", boss = OS.get_environment("BOSS") if OS.has_environment("BOSS") else "warden", event = OS.get_environment("EVENT") if OS.has_environment("EVENT") else "calm", district = OS.get_environment("DISTRICT"), rivals = [], halls = [hall]})
	here = run.city.spot_in(hall, Vector3(20.5, 0, 12.5) if here == Vector3.INF else here)
	hud.watch(run)
	hud.set_process(false)
	var hands := Hands.new()
	run.eye.add_child(hands)
	hands.watch(run)
	hands.set_process(false)
	add_child(run)
	run.eye.make_current()
	for body in run.bodies.duplicate():
		if body is Enemy:
			run.remove(body)
	run.player.place = here
	run.player.yaw = -PI / 2
	if run.event == "acid_rain":
		run.event_clock = 36
	run.player.health = float(OS.get_environment("HP")) if OS.has_environment("HP") else run.player.max_health
	var gun: Dictionary = Data.fuse(words[0].get_slice("+", 0), words[0].get_slice("+", 1)) if "+" in words[0] else Data.GUNS[words[0]]
	run.player.guns = [Gun.new(gun)] as Array[Gun]
	var kinds := OS.get_environment("ENEMIES").split(" ", false) if OS.has_environment("ENEMIES") else PackedStringArray(["scrapper", "gunner", "enforcer", "skimmer", "diver"])
	var there: Array[Body] = []
	for i in kinds.size():
		var spot := run.city.walk(here, Vector3(5 + (i % 2) * 2.5, 0, (i - (kinds.size() - 1) / 2.0) * 1.7))
		if kinds[i] == "diver":
			there.append(run.add_rival("hothead", 0.0))
			there[-1].place = spot
			there[-1].position = spot
			there[-1].team = "hunter"
		else:
			there.append(run.spawn(kinds[i], spot))
	if OS.has_environment("BOSS"):
		run.wake_boss()
		run.boss.place = run.city.walk(here, Vector3(7, 0, 0))
		run.boss.wait = 0.3
		there.append(run.boss)
	for each in there:
		each.heading = PI / 2
		each.rotation.y = PI / 2
	run.chips.assign(OS.get_environment("CHIPS").split(" ", false))
	run.refresh_build()
	for each in OS.get_environment("GIVE").split(" ", false):
		run.got.emit(each.get_slice(":", 0), each.get_slice(":", 1))
	var side := 0.0
	for each in OS.get_environment("NEAR").split(" ", false):
		var place := run.city.walk(here, Vector3(1.9, 0, side))
		side = -side + (1.6 if side <= 0 else 0.0)
		if each.get_slice(":", 0) in ["chip", "gun"]:
			run.drop(each.get_slice(":", 0), each.get_slice(":", 1), place)
		else:
			run.add_item(each.get_slice(":", 0), each.get_slice(":", 1), "Open", place, 1)
	hud.card.set_process(false)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var step := 0
	for word in words.slice(1):
		var bits := word.split(":")
		var doing := bits[2] if bits.size() > 2 else "calm"
		if doing == "reload":
			run.player.gun().ammo = 1
			run.player.gun().reload()
		while step < int(bits[1]):
			if not run.over:
				run.player.health = maxf(run.player.health, 5)
			run.player.controls.fire = doing == "shoot"
			run.player.controls.aim = doing == "aim"
			if doing == "shoot":
				run.player.gun().let_go = true
			if doing == "gone" and run.player.alive:
				run.player.hurt(9999, null)
			if doing == "dead":
				for each in there:
					if is_instance_valid(each) and each.alive:
						each.blow = OS.get_environment("BLOW")
						each.hurt(each.max_health * (randf_range(1.0, 2.2) if each.blow == "" else 1.0) + 1, run.player)
			run.step(1 / 60.0)
			hud._process(1 / 60.0)
			hud.card.step(1 / 60.0)
			hands.move(1 / 60.0)
			step += 1
			await get_tree().process_frame
		if doing == "shoot":
			hands.star.visible = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://../builds/pictures/f_%s.png" % bits[0])
	get_tree().quit()
