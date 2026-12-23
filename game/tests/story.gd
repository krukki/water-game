extends Node3D
## Pictures of what happens when you use things, as the player sees it:
## godot --path game res://tests/story.tscn -- <what> ...
## what is chest, crate, chips, alarm, camera, taken, shot, list, gun, reload, or the kind of a thing with a bar. NUMBER is the market.

const DT := 1 / 60.0
var run: Run
var hud: Hud
var hands: Hands
var layer: CanvasLayer

func _ready() -> void:
	_go.call_deferred()

func _start(objective := "data") -> void:
	if run:
		run.queue_free()
		layer.queue_free()
	var save := Save.new("user://story.json")
	save.data = Save.DEFAULTS.duplicate(true)
	Game.save = save
	layer = CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	hud = Hud.new()
	root.add_child(hud)
	run = Run.new()
	run.manual = true
	run.quiet = true
	run.setup(save, {number = int(OS.get_environment("NUMBER")) if OS.has_environment("NUMBER") else 7, objective = objective, boss = "warden", event = "calm", district = "", rivals = []})
	hud.watch(run)
	hud.set_process(false)
	hud.card.set_process(false)
	hands = Hands.new()
	run.eye.add_child(hands)
	hands.watch(run)
	hands.set_process(false)
	add_child(run)
	run.eye.make_current()
	# They step by hand. This only works once they are in the tree.
	hud.set_process(false)
	hud.card.set_process(false)
	hands.set_process(false)
	run.player.human = false
	for body in run.bodies.duplicate():
		if body != run.player:
			run.remove(body)
	# The list of goals flies in first.
	for i in 500:
		hud.goals.step(DT, run.goals(), false)

func _play(seconds: float) -> void:
	for i in ceili(seconds / DT):
		run.step(DT)
		hud._process(DT)
		hud.card.step(DT)
		hands.move(DT)
		await get_tree().process_frame

func _picture(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://../builds/pictures/s_%s.png" % name)

func _first(kind: String, which := 0) -> Item:
	return run.items.filter(func(i): return i.kind == kind)[which]

func _stand(item: Item, far: float, high := 0.8, aside := 0.0) -> void:
	var me := run.player
	var ahead := item.basis.z.rotated(Vector3.UP, aside)
	var best := -INF
	for node in run.city.count():
		var place := run.city.node_position(node)
		var gap := place - item.position
		if gap.length() < (far + 0.5 if far > 3 else 2.7) and absf(gap.y) < 0.8 and run.city.sees(place + Vector3.UP * 1.6, item.position + Vector3.UP * maxf(high, 0.6)):
			var fit := gap.normalized().dot(ahead) * 2 - absf(gap.length() - far)
			if fit > best:
				best = fit
				me.place = place
	me.position = me.place
	me.look_at_point(item.position + Vector3.UP * high)

func _press() -> void:
	run.player.controls.use = true
	await _play(DT)
	run.player.controls.use = false

func _go() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for what in OS.get_cmdline_user_args():
		match what:
			"chest", "crate":
				_start()
				run.rng.seed = 5
				var item := _first(what, int(OS.get_environment("WHICH")))
				_stand(item, 2.6)
				await _play(0.8)
				await _picture(what + "_0")
				await _press()
				for i in 7:
					await _play([0.08, 0.1, 0.14, 0.2, 0.3, 0.5, 1.2][i])
					await _picture("%s_%d" % [what, i + 1])
				# Then you walk up to what came out.
				var loose := run.items.filter(func(i): return i.kind in ["chip", "gun"])
				if loose:
					run.player.look_at_point(loose[0].position + Vector3.UP * 1.1)
					await _play(0.5)
					await _picture(what + "_8")
					await _press()
					await _play(0.9)
					await _picture(what + "_9")
			"chips":
				_start()
				var item := _first("vault") if run.items.any(func(i): return i.kind == "vault") else _first("chest")
				if item.kind != "vault":
					item = run.add_item("vault", "", "Crack the vault", item.position, 6)
				_stand(item, 3.4)
				run._finish_item(item, run.player)
				run.alarm_left = 0
				run.alarm_waves.clear()
				await _play(2)
				await _picture("chips_0")
				var chip := _first("chip")
				_stand(chip, 7.5, 1.2)
				await _play(0.5)
				await _picture("chips_1")
			"list":
				_start()
				for id in Data.CHIPS:
					run.take_chip(id)
				run.take_chip("ricochet")
				run.accept_deal("loud_heart")
				await _play(0.4)
				hud.card.queue.clear()
				await _play(1.2)
				await _picture("list_0")
				run._take_gun("shotgun")
				hud.card.queue.clear()
				await _play(4)
				hud.show_build = true
				hud.queue_redraw()
				await get_tree().process_frame
				hud.show_build = true
				await _picture("list_1")
			"alarm":
				_start()
				run.quiet = false
				run.spawn_wait = 999
				_stand(_first("relay"), 5.5, 1.4)
				run.ring_alarm(run.player.place, "A camera saw you", [5, 4])
				await _play(1.1)
				await _picture("alarm_0")
				_stand(_first("relay"), 2.2, 1.2)
				run.player.controls.use = true
				await _play(2.1)
				await _picture("alarm_1")
				run.player.controls.use = false
				await _play(0.6)
				await _picture("alarm_2")
				run.player.controls.use = true
				await _play(4)
				run.player.controls.use = false
				await _play(0.6)
				await _picture("alarm_3")
			"camera", "taken", "shot":
				_start()
				var item := _first("camera")
				_stand(item, 6.5, 2.2, 0.3)
				if what == "taken":
					run.cameras.take(item)
				elif what == "camera":
					run.quiet = false
					run.spawn_wait = 999
				var enemy := run.spawn("gunner", run.city.walk(item.position, item.basis.z * 3))
				enemy.stun = 99
				run.player.guns = [Gun.new(Data.GUNS.ak47)] as Array[Gun]
				await _play(0.9)
				await _picture(what + "_0")
				if what == "shot":
					run.player.look_at_point(Cameras.eye(item))
					await _play(0.1)
					run.bullet(run.player, run.player.eyes(), run.player.aim_way(), run.player.gun(), run.build)
					await _play(0.15)
				else:
					await _play(0.9)
				await _picture(what + "_1")
			"gun":
				_start()
				run.player.guns = [Gun.new(Data.GUNS[OS.get_environment("GUN") if OS.has_environment("GUN") else "deagle"])] as Array[Gun]
				await _play(0.08)
				for i in 4:
					await _picture("gun_%d" % i)
					await _play(0.08)
				await _play(0.6)
				await _picture("gun_4")
				run.player.controls.fire = true
				await _play(DT * 2)
				for i in 5:
					await _picture("gun_%d" % (5 + i))
					run.player.controls.fire = false
					await _play(DT * 3)
				await _play(0.5)
				run.player.controls.move = Vector2(0, 1)
				await _play(0.9)
				await _picture("gun_10")
				run.player.controls.move = Vector2.ZERO
				await _play(10.6)
				await _picture("gun_11")
			"reload":
				for id in ["glock", "deagle", "ak47", "shotgun"]:
					_start()
					run.player.guns = [Gun.new(Data.GUNS[id])] as Array[Gun]
					await _play(0.8)
					run.player.gun().ammo = 1
					await _play(1)
					run.player.gun().reload()
					for i in 5:
						await _play(Data.GUNS[id].reload * 0.19)
						await _picture("reload_%s_%d" % [id, i])
			_:
				_start({valve = "reactor", reactor = "reactor", seal = "hunt"}.get(what, "data"))
				var item: Item = _first(what) if run.items.any(func(i): return i.kind == what) else run.add_item(what, "lamp_squid" if what == "creature" else ("loud_heart" if what == "idol" else ""), Data.EXTRAS.get(what, {name = "Use it"}).name, _first("chest").position, 4)
				_stand(item, 2.4, 1.1)
				if what == "bench":
					run.player.guns.append(Gun.new(Data.GUNS.ak47))
				await _play(0.6)
				await _picture(what + "_0")
				run.player.controls.use = true
				await _play(item.hold * 0.6)
				await _picture(what + "_1")
				run.player.controls.use = false
				await _play(0.5)
				await _picture(what + "_2")
	get_tree().quit()
