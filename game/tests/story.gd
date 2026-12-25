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

func _start(objective := "data", more := {}) -> void:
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
	run.setup(save, {number = int(OS.get_environment("NUMBER")) if OS.has_environment("NUMBER") else 7, objective = objective, boss = "warden", event = "calm", district = "", rivals = []}.merged(more, true))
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

## The same without drawing any of it.
func _skip(seconds: float) -> void:
	for i in ceili(seconds / DT):
		run.step(DT)
		hud._process(DT)
		hud.card.step(DT)
		hands.move(DT)

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout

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
	# SAY=pt takes the pictures in Portuguese.
	Lang.use(OS.get_environment("SAY") if OS.has_environment("SAY") else "en")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if OS.has_environment("LOOK"):
		Video.now = Video.PRESETS[OS.get_environment("LOOK")].duplicate()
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
			"screens":
				# Every menu, as the player meets them.
				Game.save = Save.new("user://story.json")
				Game.save.data = Save.DEFAULTS.duplicate(true)
				Game.save.data.merge({salvage = 700, looked = 1, taught = 1, rooms = ["range", "crew"], crew = ["breacher"], team = ["breacher"], daily = {Game.today(): {score = 1200, depth = 2}},
					bench = {ak47 = {owned = ["heavy", "scope", "coral"], barrel = "heavy", sight = "scope", paint = "coral"}, glock = {owned = ["long", "gold"], barrel = "long", sight = "", paint = "gold"}}}, true)
				var main: Node = load("res://main.tscn").instantiate()
				add_child(main)
				await _wait(1.0)
				await _picture("menu_title")
				main._help()
				await _wait(0.3)
				await _picture("menu_help")
				main._settings(main.title)
				await _wait(0.3)
				await _picture("menu_settings")
				main._video(main.title)
				await _wait(0.3)
				await _picture("menu_video")
				main.menu.column.get_parent().scroll_vertical = 900
				await _wait(0.2)
				await _picture("menu_video2")
				main.home()
				await _wait(1.0)
				await _picture("home")
				for id in ["board", "mirror", "range", "crew", "den"]:
					main.world.use(id)
					await _wait(2.5)
					await _picture("home_" + id)
					if id == "range":
						main.world._open_menu("bench")
						main.world.menu.column.get_child(4).grab_focus()
						await _wait(1.0)
						await _picture("home_bench")
						main.world._open_menu("bench ak47")
						await _wait(1.0)
						await _picture("home_bench_gun")
					main.world.menu.close()
					await _wait(1.0)
				# Another language while you stand there, and back.
				var spoken := Lang.now
				Lang.now = "en" if spoken == "pt" else "pt"
				main._say_it_again()
				main.world.place = Vector3(0, 0, 1)
				main.world.yaw = PI
				await _wait(0.6)
				await _picture("home_other")
				Lang.now = spoken
				main._say_it_again()
				var offer: Dictionary = Game.offers[2]
				offer.merge({objective = "heist", also = [], district = "market"}, true)
				main.ride(offer)
				await _wait(1.5)
				await _picture("ride")
				main.breach({number = 7, objective = "heist", boss = "warden", event = "toxic_leak" if Data.EVENTS.has("toxic_leak") else "calm", district = "market", rivals = [], elapsed = 0.0, daily = Game.today()})
				var there: Run = main.run
				there.player.bot = Bot.new(there)
				there.player.bot.idle = true
				await _wait(6.0)
				await _picture("breach")
				there.pot = 420
				for id in ["live_wire", "leaky_pipes", "ricochet", "ricochet", "echo"]:
					there.take_chip(id)
				await _wait(1.2)
				await _picture("breach_wake")
				await _wait(5.0)
				await _picture("breach_later")
				main._docked()
				await _wait(0.4)
				await _picture("menu_docked")
				main.menu.queue_free()
				main.menu = null
				get_tree().paused = false
				there.moments.boss("warden", 41, 300)
				there.player.hurt(9999, there.spawn("welder", there.player.place + Vector3(2, 0, 0)))
				await _wait(6.0)
				await _picture("menu_result")
				main.queue_free()
			"bench":
				# ONLY: one gun.
				for id in ([OS.get_environment("ONLY")] if OS.has_environment("ONLY") else Data.GUNS.keys()):
					var k := 0
					for set in [["long", "dot", "mint"], ["brake", "scope", "gold"], ["rapid", "hunter", "abyss"], ["heavy", "dot", "chrome"]]:
						_start("data", {halls = ["BAZAAR"]})
						run.hack_wait = 9999
						run.save.data.bench = {id: {owned = set, barrel = set[0], sight = set[1], paint = set[2]}}
						run.level = [0, 5, 10, 0][k]
						run.player.guns = [Gun.new(Bench.gun(run.save.data, id))] as Array[Gun]
						run.player.place = run.city.spot_in("BAZAAR", Vector3(16.5, 0, 12.5))
						run.player.position = run.player.place
						run.player.look_at_point(run.player.place + Vector3(6, 1.6, 0))
						await _play(1.2)
						await _picture("bench_%s_%d" % [id, k * 2])
						run.player.controls.aim = true
						await _play(0.6)
						await _picture("bench_%s_%d" % [id, k * 2 + 1])
						run.player.controls.aim = false
						k += 1
			"heist":
				_start("heist")
				run.hack_wait = 9999
				var stand := _first("cradle")
				_stand(stand, 3.2, 1.0)
				await _play(0.6)
				await _picture("heist_0")
				run.player.controls.use = true
				_stand(stand, 2.0, 1.0)
				await _play(4.2)
				run.player.controls.use = false
				await _play(0.7)
				await _picture("heist_1")
				run.player.controls.aim = true
				await _play(0.4)
				await _picture("heist_2")
				run.player.controls.aim = false
				run.player.hold(0)
				await _play(1.2)
				await _picture("heist_3")
				_press()
				await _play(0.3)
				run.player.place = run.city.dock + Vector3(1.5, 0, 0)
				run.player.look_at_point(run.city.dock + Vector3(-2.2, 1.5, 0))
				for body in run.bodies.duplicate():
					if body is Enemy:
						run.remove(body)
				await _play(0.8)
				await _picture("heist_4")
			"newguns":
				for id in ["harpoon", "launcher"]:
					_start("data", {halls = ["BAZAAR"]})
					run.hack_wait = 9999
					run.player.guns = [Gun.new(Data.gun(id))] as Array[Gun]
					run.player.place = run.city.spot_in("BAZAAR", Vector3(16.5, 0, 12.5))
					run.player.position = run.player.place
					var one := run.spawn("enforcer", run.city.spot_in("BAZAAR", Vector3(23.5, 0, 12.5)))
					one.stun = 99
					one.max_health = 999
					one.health = 999
					run.player.look_at_point(one.chest())
					await _play(1)
					await _picture(id + "_0")
					run.player.controls.aim = true
					await _play(0.3)
					await _picture(id + "_1")
					run.player.controls.aim = false
					await _play(0.3)
					run.player.look_at_point(one.chest())
					run.player.controls.fire = true
					await _play(DT * 2)
					run.player.controls.fire = false
					await _picture(id + "_2")
					await _play(0.17)
					await _picture(id + "_3")
					await _play(0.25)
					await _picture(id + "_4")
					await _play(0.6)
					run.player.gun().reload()
					for i in 4:
						await _play(run.player.gun().data.reload * 0.22)
						await _picture("%s_%d" % [id, 5 + i])
					await _play(1)
					if id == "harpoon":
						run.player.look_at_point(run.player.eyes() + Vector3(-9, 5, -3))
						run.player.controls.aim = true
						run.player.controls.fire = true
						await _play(DT * 2)
						run.player.controls.fire = false
						await _play(0.1)
						await _picture("harpoon_9")
			"kinds":
				# Each new enemy, close by and at work.
				_start("data", {halls = ["BAZAAR"]})
				run.hack_wait = 60
				run.player.bot = Bot.new(run)
				run.player.bot.idle = true
				run.save.data.met = Data.ENEMIES.keys()
				var spot := func(x: float, z: float) -> Vector3: return run.city.spot_in("BAZAAR", Vector3(x, 0, z))
				var see := func(x: float, z: float, tx: float, tz: float, high := 1.0) -> void:
					run.player.place = spot.call(x, z)
					run.player.position = run.player.place
					run.player.look_at_point(spot.call(tx, tz) + Vector3.UP * high)
				see.call(20, 12.5, 25, 12.5)
				var stand := func(kind: String, x: float, z: float, tx := 20.0, tz := 12.5) -> Enemy:
					var one := run.spawn(kind, spot.call(x, z))
					one.stun = 99
					one.turn_to(spot.call(tx, tz))
					return one
				for each in [["welder", 23.2, 11.6], ["mine_crab", 22.6, 12.8], ["scrapper", 24.4, 13.9]]:
					stand.call(each[0], each[1], each[2])
				for body in run.bodies:
					body.stun = 0
					if body is Enemy:
						body.speed = 0.0
						body.set_process(false)
				await _play(0.03)
				await _picture("kinds_0")
				run.bodies.filter(func(b): return b is MineCrab)[0].hurt(999, null)
				await _play(0.2)
				await _picture("kinds_1")
				for body in run.bodies.duplicate():
					if body is Enemy:
						run.remove(body)
				see.call(16, 12.5, 25, 12.5)
				var big: Enemy = stand.call("enforcer", 24.5, 13.2)
				big.health *= 0.3
				var welder := run.spawn("welder", spot.call(21.5, 14.0))
				welder.awake = true
				for i in 4:
					await _play(0.6)
					run.eye.fov = 40
					await _picture("kinds_2%s" % ["", "b", "c", "d"][i])
				for id in Data.HUNTERS:
					for body in run.bodies.duplicate():
						if body is Enemy or body is Diver:
							run.remove(body)
					run.hunter = null
					see.call(16, 12.5, 25, 12.5)
					run.player.health = 9999
					run.send_hunter(id)
					run.hunter.place = spot.call(23, 12.5)
					run.hunter.trick_wait = 0
					run.hunter.think = 0
					await _play(0.35 if id != "fingers" else 0.8)
					run.player.look_at_point(run.hunter.chest())
					await _play(0.02)
					await _picture("kinds_%s" % id)
			"eel":
				_start("data", {number = int(OS.get_environment("NUMBER")) if OS.has_environment("NUMBER") else 1})
				run.hack_wait = 9999
				run.player.bot = Bot.new(run)
				run.player.bot.idle = true
				var pool: Array = run.city.pools[0]
				var middle := Vector3(pool[0].x, 0, pool[0].y)
				var there := run._in_the_water(middle, 3)
				var eel: Eel = run.spawn("eel", there)
				# From the edge, as high as you stand.
				var best := INF
				for node in run.city.count():
					var place := run.city.node_position(node)
					var gap := place.distance_to(Vector3(there.x, 0, there.z))
					if place.y > -0.2 and place.y < 0.5 and gap < best and gap > 3.2 and run.city.sees(place + Vector3.UP * 1.6, Vector3(there.x, run.water, there.z)):
						best = gap
						run.player.place = place
				run.player.position = run.player.place
				for i in 3:
					await _play(0.7)
					run.player.look_at_point(eel.position + Vector3.UP * 0.4)
					await _play(0.02)
					await _picture("eel_%d" % i)
				run.player.place = run._in_the_water(eel.place, 5)
				run.player.position = run.player.place
				for i in 2:
					run.player.look_at_point(eel.position + Vector3.UP * 0.3)
					await _play(0.25)
					run.player.look_at_point(eel.position + Vector3.UP * 0.3)
					await _play(0.02)
					await _picture("eel_%d" % (3 + i))
			"second":
				# Every boss at the moment it changes, and what it does then.
				for id in Data.BOSSES:
					if OS.has_environment("ONLY") and id != OS.get_environment("ONLY"):
						continue
					_start("data", {boss = id, number = 3})
					run.hack_wait = 9999
					run.player.bot = Bot.new(run)
					run.player.bot.idle = true
					run.player.max_health = 9999
					run.player.health = 9999
					run.wake_boss()
					var one := run.boss
					run.player.place = run.city.walk(one.place, Vector3(-9, 0, 0))
					run.player.position = run.player.place
					run.player.look_at_point(one.chest())
					one.wake()
					one.hunting = true
					one.wait = 9
					await _play(0.3)
					one.health = one.max_health * 0.49
					await _play(0.5)
					await _picture("second_%s_0" % id)
					await _play(2.4)
					var pause := {"tide": 0.75, "sweep": 1.2, "anchors": 1.12, "feathers": 0.5}
					for trick in Data.BOSSES[id].second.attacks:
						one.doing = trick
						one._let_go()
						await _play(pause[trick])
						run.player.look_at_point(one.chest())
						await _play(0.02)
						await _picture("second_%s_%s" % [id, trick])
						await _play(0.9)
						await _picture("second_%s_%s_b" % [id, trick])
						await _play(3)
			"black":
				_start()
				var there := run.city.walk(run.player.place, run.player.facing() * 3)
				for id in ["hollow_point", "fat_wallet", "ricochet"]:
					run.take_chip(id)
					hud.card.queue.clear()
				for i in 6:
					await _play([0.2, 0.17, 0.09, 0.2, 0.5, 1.2][i])
					await _picture("black_%d" % i)
				run.take_chip("leaky_pipes")
				run.take_chip("live_wire")
				await _play(4)
				run.drop("chip", "backdoor", there)
				run.take_chip("contagion")
				run.black.overclock = 5
				for i in 4:
					run.add_puddle(run.city.walk(there, Vector3(2 + i * 2.5, 0, 3 * (i % 2))))
				await _play(1.0)
				await _picture("black_6")
			"map":
				_start()
				run.seen_halls = {0: true, 1: true, 2: true}
				run.market.opens = 0
				run.show_map = true
				await _play(1.5)
				await _picture("map_0")
				for i in run.city.halls.size():
					run.seen_halls[i] = true
				run.secret = true
				await _play(0.3)
				await _picture("map_1")
			"dive":
				# The choice at the dock, the title and the way down, in the real game with the save of these pictures.
				await _start("data")
				run.queue_free()
				layer.queue_free()
				run = null
				process_mode = PROCESS_MODE_ALWAYS
				var main: Node = load("res://main.gd").new()
				main.process_mode = PROCESS_MODE_PAUSABLE
				add_child(main)
				main.breach({number = 7, boss = "warden", objective = "data", event = "calm", rivals = []})
				main.run.quiet = true
				main.run.pot = 214
				main.run.complete()
				await get_tree().create_timer(1.0).timeout
				main._docked()
				await get_tree().create_timer(0.3).timeout
				await _picture("dive_0")
				get_tree().paused = false
				main.run.dive()
				main.title()
				await get_tree().create_timer(0.5).timeout
				await _picture("dive_1")
				main.ride(Dive.offer(Game.save))
				await get_tree().create_timer(2.5).timeout
				await _picture("dive_2")
				main._clear()
				main.stage = ""
				main.queue_free()
				var offer := {number = 7, boss = "static", objective = "data"}
				for depth in [2, 3]:
					offer = Dive.below(offer, [])
					await _start("data", offer.merged({event = "calm"}, true))
					var there: Vector3 = run.city.spots.boss[0]
					run.player.place = run.city.walk(there, Vector3(-12, 0, 0))
					run.player.look_at_point(there + Vector3.UP * 2)
					await _play(0.6)
					await _picture("dive_%d" % (depth * 2 - 1))
					run.wake_boss()
					for one in run.bosses:
						one.wake()
						one.hunting = true
					await _play(1.4)
					await _picture("dive_%d" % (depth * 2))
			"market":
				_start()
				run.pot = 130
				run.take_chip("live_wire")
				_stand(run.market.item, 5, 1.4)
				await _play(0.8)
				await _picture("market_0")
				run.market.opens = run.clock.elapsed() + 0.3
				await _play(0.65)
				await _picture("market_1")
				await _play(1.4)
				await _picture("market_2")
				_stand(run.market.item, 2.4, 1.5)
				await _play(0.5)
				await _picture("market_3")
				var shown := []
				Stall.open(hud.get_parent(), run, func(menu): shown.append(menu), func(): pass)
				await get_tree().create_timer(0.2).timeout
				await _picture("market_4")
				shown[-1].queue_free()
			"alarm":
				_start()
				run.quiet = false
				run.spawn_wait = 999
				_stand(_first("relay"), 5.5, 1.4)
				run.ring_alarm(run.player.place, "A camera saw you", [5, 4])
				await _play(1.1)
				await _picture("alarm_0")
				# Everything at once at the top: the alarm, a place to hold, and a boss.
				run.guard_spot = run.player.place
				run.guard_left = 28
				await _play(0.1)
				await _picture("alarm_hold")
				run.wake_boss()
				run.boss.awake = true
				await _play(0.1)
				await _picture("alarm_boss")
				# And with the eyes of an enemy.
				run.possess(run.spawn("gunner", run.city.walk(run.player.place, run.player.facing() * 4)))
				run.black.overclock = 3.0
				await _play(0.2)
				await _picture("alarm_possess")
				run.release()
				run.black.overclock = 0.0
				run.guard_left = 0
				run.boss.awake = false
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
			"display":
				# What the display shows in a fight.
				_start()
				run.player.max_health = 9999
				run.player.health = 9999
				for id in ["ricochet", "contagion", "contagion", "hollow_point"]:
					run.take_chip(id)
				hud.card.queue.clear()
				_skip(6)
				var me := run.player
				var spots := range(run.city.count()).map(func(i): return run.city.node_position(i)).filter(func(at): return at.y == 0 and at.distance_to(run.city.dock) > 20 and run.city.ray(at + Vector3.UP * 1.6, Vector3.RIGHT, 20).distance > 13)
				me.place = spots[spots.size() / 2]
				me.look_at_point(me.place + Vector3(10, 1.4, 0))
				var foes := []
				for i in 3:
					foes.append(run.spawn(["scrapper", "gunner", "scrapper"][i], run.city.nodes[run.city.node_at(me.place + Vector3(7 + i * 2, 0, i * 2 - 2))]))
				me.look_at_point(foes[1].chest())
				me.gun().ammo = 9
				_skip(0.25)
				await _play(0.05)
				foes[1].hurt(foes[1].max_health * 0.4, me)
				run.on_hurt(me, foes[0], 1500, false)
				run.fx.wound(me.place + Vector3(-5, 0, 4), 0.06)
				run.hack_wait = 4
				run.possess_wait = 9
				run.surge = run.surge_needed() * 0.6
				await _play(0.08)
				await _picture("display_0")
				for i in 5:
					me.look_at_point(foes[1].chest())
					await _play(0.02)
				run._take_gun("shotgun")
				me.gun().ammo = 1
				run.possess_wait = 0
				run.say("The market hears you", Color(1, 0.6, 0.4))
				run.alarm_left = 20
				run.alarm_waves.append({left = 7.0, size = 2, at = me.place})
				_skip(0.25)
				await _play(0.05)
				await _picture("display_1")
				for id in ["launcher", "harpoon", "ak47"]:
					run._take_gun(id)
					me.gun().ammo = maxi(1, me.gun().most / 2)
					_skip(0.35)
					await _play(0.05)
					await _picture("display_" + id)
				me.gun().reloading = me.gun().data.reload * 0.6
				run.wake_boss()
				run.boss.health *= 0.7
				_skip(0.25)
				await _play(0.05)
				run.boss.health *= 0.7
				await _play(0.15)
				await _picture("display_boss")
			"qualities":
				# The same places with each quality of the video menu, switched while the game runs.
				_start()
				run.quiet = true
				var settings: Dictionary = Game.save.data.settings
				for place in ["street", "chest"]:
					if place == "chest":
						_stand(_first("chest"), 5.0, 0.5)
					for quality in Video.LEVELS:
						settings.quality = quality
						Game.apply_settings()
						await _play(0.5)
						await _picture("quality_%s_%s" % [place, quality])
				settings.quality = "auto"
				Game.apply_settings()
			"shine":
				# A closed chest from near and far, from both sides and from above.
				_start()
				run.quiet = true
				for each in [["chest", 1.3], ["chest", 5.0], ["chest", 11.0], ["crate", 5.0]]:
					var item := _first(each[0], int(OS.get_environment("WHICH")))
					for side in [-0.9, 0.0, 0.9]:
						_stand(item, each[1], 0.5, side)
						await _play(0.3)
						await _picture("shine_%s_%d_%d" % [each[0], each[1], side * 10])
			"bowl":
				# Your health, from a whole bowl to an empty one, right after each hit and a while later.
				_start()
				run.quiet = true
				await _play(1)
				await _picture("bowl_0a")
				for part in [0.85, 0.6, 0.35, 0.12, 0.8]:
					run.player.health = run.player.max_health * part
					run.player.since_hurt = 0.0 if part < 0.8 or part > 0.82 else 9.0
					await _play(0.25)
					await _picture("bowl_%da" % (part * 100))
					run.player.since_hurt = 1.0
					await _play(2.0)
					await _picture("bowl_%db" % (part * 100))
			"snack":
				# A vending machine that sells, and one that is empty.
				_start()
				run.pot = 40
				_stand(_first("snack"), 1.6, 1.2)
				await _play(0.5)
				await _picture("snack")
			"readme":
				# The fights that the README shows: hall, boss, where you stand, where you look, and who is with them.
				for scene: Array in [
					["warden", "FOOD COURT", "warden", Vector3(14, 0, 21), Vector3(13.4, 0, 13), [["scrapper", 11.2, 15.6], ["gunner", 17.2, 14.5], ["scrapper", 9.0, 12.5]], "deagle", false],
					["anchor", "BAZAAR", "anchor", Vector3(16, 0, 12.5), Vector3(23, 0, 12.5), [["gunner", 24.5, 10.8], ["mine_crab", 20.5, 13.9]], "shotgun", false],
					["shooting", "FOOD COURT", "static", Vector3(14, 0, 21), Vector3(13, 0, 13.5), [["scrapper", 13.0, 16.8], ["gunner", 9.5, 14.5], ["scrapper", 16.5, 14.0], ["gunner", 19.0, 15.0]], "ak47", true],
				]:
					_start("data", {halls = [scene[1]], boss = scene[2]})
					var hall: String = scene[1]
					run.save.data.met = Data.ENEMIES.keys()
					run.pot = 118
					run.level = 6
					run.player.guns = [Gun.new(Data.gun(scene[6])), Gun.new(Data.gun("glock"))] as Array[Gun]
					run.player.held = 0
					run.player.place = run.city.node_position(run.city.node_at(run.city.spot_in(hall, scene[3])))
					run.player.position = run.player.place
					for each: Array in scene[5]:
						var one := run.spawn(each[0], run.city.node_position(run.city.node_at(run.city.spot_in(hall, Vector3(each[1], 0, each[2])))))
						one.speed = 0.0
						one.turn_to(run.player.place)
					var aim_at: Vector3 = run.city.spot_in(hall, scene[4]) + Vector3.UP * 1.6
					if scene[0] != "shooting":
						run.wake_boss()
						run.boss.place = run.city.node_position(run.city.node_at(run.city.spot_in(hall, scene[4])))
						run.boss.position = run.boss.place
						run.boss.speed = 0.0
						run.boss.health *= 0.8
					run.player.look_at_point(aim_at)
					_skip(4.2 if run.boss else 0.5)
					await _play(0.2)
					run.player.health = run.player.max_health * 0.74
					run.player.look_at_point(aim_at)
					run.player.controls.fire = scene[7]
					await _play(DT * 2)
					await _picture("readme_" + scene[0])
					run.player.controls.fire = false
			"flash":
				# How much of the target each gun hides as it fires, from the hip and aimed.
				_start()
				for id: String in Data.GUNS:
					run.player.guns = [Gun.new(Data.gun(id))] as Array[Gun]
					run.player.held = 0
					for aimed in [false, true]:
						run.player.controls.aim = aimed
						_skip(1.5)
						run.player.controls.fire = true
						await _play(DT * 2)
						run.player.controls.fire = false
						await _picture("flash_%s%s" % [id, "_aim" if aimed else ""])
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
				if what == "valve":
					run.player.controls.use = true
					for i in 40:
						await _play(item.hold * 0.05)
						if i % 2 == 0 and i < 12:
							await _picture("valve_turn%d" % (i / 2))
						if not is_instance_valid(item) or item.done or item not in run.items:
							break
					await _play(0.2)
					await _picture("valve_3")
					await _play(0.8)
					await _picture("valve_4")
	get_tree().quit()
