extends "res://tests/suite.gd"
## Chests, bars, the alarm and the cameras.

const DT := 1 / 60.0

func _run(number := 3) -> Run:
	var save := Save.new("user://test_things.json")
	save.data = Save.DEFAULTS.duplicate(true)
	var run := Run.new()
	run.manual = true
	run.quiet = true
	run.setup(save, {number = number, objective = "data", boss = "warden", event = "calm", district = "", rivals = []})
	var bot := Bot.new(run)
	bot.idle = true
	run.player.bot = bot
	for body in run.bodies.duplicate():
		if body != run.player:
			run.remove(body)
	return run

func _step(run: Run, seconds: float) -> void:
	for i in ceili(seconds / DT):
		run.step(DT)

func _stand(run: Run, place: Vector3) -> void:
	run.player.place = place
	run.player.position = place

func _first(run: Run, kind: String) -> Item:
	return run.items.filter(func(i): return i.kind == kind)[0]

func _front(item: Item) -> Vector3:
	return item.position + item.basis.z * 1.4

func test_a_chest_opens_with_one_press() -> void:
	for kind in ["chest", "crate"]:
		var run := _run()
		var chest := _first(run, kind)
		_stand(run, _front(chest))
		var before := run.pot
		run.player.controls.use = true
		run.step(DT)
		check(chest.done, "%s: one step is enough" % kind)
		if kind == "chest":
			check(run.pot > before, "the salvage is yours at once")
			check(run.loot.coins.size() > 5, "and you see it fly")
			_step(run, 3)
			same(run.loot.coins.size(), 0, "all of it reached you")
		run.free()

func test_holding_the_key_does_not_open_the_next_chest() -> void:
	var run := _run()
	var chest := _first(run, "chest")
	_stand(run, _front(chest))
	run.player.controls.use = true
	run.step(DT)
	var other := run.add_item("chest", "", "Open", _front(chest), 1.0)
	_step(run, 0.5)
	check(not other.done, "it waits for a new press")
	run.free()

func test_what_jumps_out_of_a_chest_can_be_seen_and_taken() -> void:
	var count := 0
	for number in range(1, 9):
		var run := _run(number)
		for chest: Item in run.items.filter(func(i): return i.kind in ["chest", "crate"]):
			var from := chest.position
			run._finish_item(chest, run.player)
			for item: Item in run.items.filter(func(i): return i.kind in ["chip", "gun"]):
				count += 1
				var where := "map %d, %s, from %s to %s" % [number, item.kind, from, item.position]
				check(item.flying(), "%s: it jumps out" % where)
				check(not run.usable(item), "%s: not while it flies" % where)
				check((item.position + item.on_the_way()).distance_to(from) < 1.4, "%s: it starts inside" % where)
				var floor := run.city.top_under(item.position + Vector3.UP * City.STEP)
				check(absf(item.position.y - floor) < 0.05, "%s: on the floor, not %.2f under it" % [where, floor - item.position.y])
				check(not run.city.blocks(item.position.x, item.position.z, item.position.y, 1.4), "%s: in something solid" % where)
				check(run.city.depth(item.position + Vector3.UP * 0.9) > 0.2, "%s: in the hull" % where)
				check(item.position.distance_to(from) < 3.2, "%s: too far" % where)
				item.flight = Item.FLIGHT
				check(run.usable(item), "%s: and then you can take it" % where)
				run.remove_item(item)
		run.free()
	check(count > 40, "looked at %d things" % count)

func test_what_falls_on_stairs_or_under_a_table_is_moved_to_a_good_place() -> void:
	var bad := 0
	var count := 0
	for number in [4, 9]:
		var run := _run(number)
		for node in range(0, run.city.count(), 37):
			var place := run.city.node_position(node)
			if run.city.home[node] < 0 or place.y < -0.5:
				continue
			var item := run.drop("chip", "ricochet", place - Vector3.UP * 0.3)
			var floor := run.city.top_under(item.position + Vector3.UP * City.STEP)
			count += 1
			bad += int(item.position.y < floor - 0.05 or run.city.blocks(item.position.x, item.position.z, item.position.y, 1.0))
			run.remove_item(item)
		run.free()
	check(count > 100 and bad <= count * 0.01, "%d of %d are in the floor" % [bad, count])

func test_a_bar_goes_back_when_you_let_go() -> void:
	var run := _run()
	var terminal := _first(run, "terminal")
	_stand(run, _front(terminal))
	run.player.controls.use = true
	_step(run, 3)
	var most := run.work_done()
	check(most > 0.35, "it fills: %.2f" % most)
	run.player.controls.use = false
	_step(run, 0.5)
	check(run.work_done() < most and run.work_done() > 0, "it goes back slowly: %.2f" % run.work_done())
	_step(run, 3)
	same(run.work_done(), 0.0, "to nothing")
	same(terminal.worked, 0.0, "and you start again")
	run.player.controls.use = true
	_step(run, terminal.hold + 0.2)
	check(not is_instance_valid(terminal) or terminal.done, "in one go it works")
	run.free()

func test_picking_someone_up_goes_back_too() -> void:
	var run := _run()
	var friend := run._add_diver("FRIEND", Color.WHITE, "glock", run.city.walk(run.player.place, Vector3(1.2, 0, 0)))
	friend.team = "diver"
	friend.down = true
	run.player.controls.use = true
	_step(run, 1)
	check(friend.bleed > 0.8, "on the way: %.2f" % friend.bleed)
	run.player.controls.use = false
	_step(run, 2)
	same(friend.bleed, 0.0, "back to nothing")
	run.player.controls.use = true
	_step(run, Run.REVIVE + 0.2)
	check(not friend.down, "up again")
	run.free()

func test_the_alarm_rings_and_brings_them_and_can_be_cut() -> void:
	var run := _run()
	run.ring_alarm(run.player.place, "Test", [4, 4])
	check(run.alarm_left > 0, "it rings")
	check(_first(run, "relay").marked > 0, "and shows you where to stop it")
	var before := run.bodies.size()
	run.player.health = 1e6
	_step(run, 3)
	check(run.bodies.size() > before, "a group comes")
	same(run.alarm_waves.size(), 1, "and one more is on its way")
	run._finish_item(_first(run, "relay"), run.player)
	check(run.alarm_left <= 0 and run.alarm_waves.is_empty(), "cut: silence, and nobody else comes")
	run.ring_alarm(run.player.place, "Test", [4])
	check(run.alarm_left <= 0 and run.alarm_waves.is_empty(), "and it never rings again")
	run.free()

func test_every_market_has_an_alarm_post_and_cameras() -> void:
	for number in range(20, 32):
		var run := _run(number)
		same(run.items.filter(func(i): return i.kind == "relay").size(), 1, "map %d: one alarm post" % number)
		check(run.cameras.all().size() >= 3, "map %d: cameras" % number)
		for item in run.items:
			if item.kind in ["relay", "vault", "bomb", "prisoner", "camera"]:
				for tunnel in run.city.tunnels:
					for mouth in tunnel.mouths:
						check(item.position.distance_to(mouth.at) > 3, "map %d: %s in a doorway at %s" % [number, item.kind, item.position])
		run.free()

## Puts you where a camera looks.
func _before(run: Run, item: Item) -> void:
	for far: float in [5.0, 6.0, 7.0, 4.0]:
		for turn in 24:
			var place := run.city.walk(item.position, Vector3.FORWARD.rotated(Vector3.UP, turn * TAU / 24) * far)
			_stand(run, place)
			var gap := run.player.chest() - Cameras.eye(item)
			if place.distance_to(item.position) > far - 0.6 and run.city.sees(Cameras.eye(item) + gap.normalized() * 0.5, run.player.chest()):
				item.look.set_meta("yaw", atan2(-gap.x, -gap.z) - item.rotation.y)
				item.look.set_meta("pitch", atan2(gap.y, Vector2(gap.x, gap.z).length()))
				return

func test_a_camera_that_sees_you_rings_the_alarm() -> void:
	var run := _run()
	run.quiet = false
	run.spawn_wait = 999
	var camera := run.cameras.all()[0]
	_before(run, camera)
	check(run.cameras.sees_you(camera), "in its light")
	for i in 30:
		run.cameras.tick(DT)
	check(camera.notice > 0.2 and run.alarm_left <= 0, "it takes a moment: %.2f" % camera.notice)
	for i in 80:
		run.cameras.tick(DT)
	check(run.alarm_left > 0, "and then the alarm")
	run.free()

func test_a_camera_can_be_shot() -> void:
	var run := _run()
	var camera := run.cameras.all()[0]
	_before(run, camera)
	var before := run.pot
	var many := run.cameras.all().size()
	run.bullet(run.player, run.player.eyes(), (Cameras.eye(camera) - run.player.eyes()).normalized(), run.player.gun(), run.build)
	same(run.cameras.all().size(), many - 1, "it is gone")
	check(run.pot > before, "and it was worth something")
	run.free()

func test_a_camera_that_you_took_marks_enemies() -> void:
	var run := _run()
	var camera := run.cameras.all()[0]
	_before(run, camera)
	var enemy := run.spawn("scrapper", run.player.place)
	_stand(run, _front(camera))
	run.player.controls.use = true
	_step(run, camera.hold + 0.2)
	check(camera.mine, "it is yours")
	check(not run.usable(camera), "and there is nothing left to do at it")
	run.cameras.tick(DT)
	check(enemy.marked > 0, "it marks what it sees")
	var health := enemy.health
	run._bullet_hit(run.player, enemy, enemy.chest(), 10, false, run.player.gun(), run.build)
	near(health - enemy.health, 12.5, "marked ones are hit harder")
	run.quiet = false
	_before(run, camera)
	for i in 200:
		run.cameras.tick(DT)
	check(run.alarm_left <= 0, "it does not tell on you any more")
	run.free()

func test_everything_you_use_has_its_own_sounds() -> void:
	var sounds: Node = tree.root.get_node("Sfx")
	for kind in ["valve", "terminal", "seal", "reactor", "vault", "bomb", "prisoner", "relay", "idol", "bench", "creature", "camera", "dock", "revive", "cradle", "hatch"]:
		check(sounds.SOUNDS.has("work_" + kind), "nothing to hear while you work at a %s" % kind)
		check(kind == "idol" or sounds.SOUNDS.has("done_" + kind), "nothing to hear when a %s is done" % kind)
	for kind in ["chest", "crate", "gun", "lift", "market"]:
		check(sounds.SOUNDS.has("done_" + kind), "a silent %s" % kind)
	for kind in Item.LOOSE:
		check(sounds.SOUNDS.has("settle_" + kind), "a %s lands without a sound" % kind)
