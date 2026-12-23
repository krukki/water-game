extends "res://tests/suite.gd"
## Bosses change at half their health: a new attack, and a changed arena.
const DT := 1.0 / 30.0

func _run(id: String) -> Run:
	var save := Save.new("user://test_second.json")
	save.data = Save.DEFAULTS.duplicate(true)
	var run := Run.new()
	run.manual = true
	run.quiet = true
	run.setup(save, {number = 7, objective = "data", boss = id, event = "calm", rivals = []})
	tree.root.add_child(run)
	for body in run.bodies.duplicate():
		if body is Enemy:
			run.remove(body)
	run.hack_wait = 9999
	run.player.bot = Bot.new(run)
	run.player.bot.idle = true
	run.player.max_health = 99999
	run.player.health = 99999
	run.wake_boss()
	run.player.place = run.city.walk(run.boss.place, Vector3(-9, 0, 0))
	run.player.position = run.player.place
	run.boss.wake()
	run.boss.hunting = true
	run.boss.wait = 99
	return run

func _step(run: Run, seconds: float) -> void:
	for i in int(seconds / DT):
		run.step(DT)

func _changed(id: String) -> Run:
	var run := _run(id)
	_step(run, 0.3)
	check(not run.boss.second, "%s: one form at first" % id)
	run.boss.health = run.boss.max_health * 0.49
	_step(run, 2.2)
	run.boss.wait = 99
	return run

func test_every_boss_changes_at_half_its_health() -> void:
	for id in Data.BOSSES:
		var old: Array = Data.BOSSES[id].attacks
		var run := _run(id)
		var second: Dictionary = Data.BOSSES[id].second
		run.boss.health = run.boss.max_health * 0.49
		_step(run, 0.2)
		check(run.boss.second, "%s changed" % id)
		same(run.boss.title, second.name, "with another name")
		var before := run.boss.health
		run.boss.hurt(100, run.player)
		near(before - run.boss.health, 25.0, "hard to hurt while it changes", 0.1)
		_step(run, 2)
		before = run.boss.health
		run.boss.hurt(100, run.player)
		near(before - run.boss.health, 100.0, "and not after", 0.1)
		for what in second.attacks:
			check(what in run.boss.attacks and what not in old, "%s has a new attack: %s" % [id, what])
		for what in old:
			check(what in run.boss.attacks, "%s still knows %s" % [id, what])
		for what in second.arena:
			check(run.arena.has(what), "%s changes the arena: %s" % [id, what])
		run.boss.hurt(999999, run.player)
		for what in second.arena:
			check(not run.arena.has(what), "and it goes back when it falls")
		run.free()

func test_the_warden_floods_the_arena() -> void:
	var run := _changed("warden")
	_step(run, 2.5)
	near(run.water, run.boss.home.y + Arena.FLOOD, "the water stands high", 0.02)
	check(not run.under_water(), "but not over your eyes")
	near(run.boss.pace(), run.boss.speed, "its own water does not slow it")
	run.boss.hurt(999999, run.player)
	_step(run, 8)
	near(run.water, run.clock.water_goal(), "and it falls again", 0.05)
	run.free()

func test_you_jump_over_the_tide() -> void:
	for jumps in [false, true]:
		var run := _changed("warden")
		var health := run.player.health
		run.arena.tide(run.boss)
		var gap := run.player.place.distance_to(run.boss.place)
		for i in 60:
			run.boss.wait = 99
			var far: float = run.arena.tides[0].far if run.arena.tides else 99.0
			if jumps and absf(gap - far) < 3 and run.player.on_floor:
				run.player.controls.jump = true
			run.step(DT)
		same(run.player.health < health, not jumps, "jumping: %s" % jumps)
		run.free()

func test_you_crouch_under_the_lights() -> void:
	for crouches in [false, true]:
		var run := _changed("static")
		var health := run.player.health
		run.player.bot = null
		run.player.controls.crouch = crouches
		_step(run, 0.3)
		run.boss.wait = 99
		run.arena.sweep(run.boss)
		for i in 132:
			run.boss.wait = 99
			run.boss.place = run.boss.home
			run.step(DT)
		same(run.player.health < health, not crouches, "crouching: %s" % crouches)
		check(run.arena.lights.is_empty(), "they go out")
		run.free()

func test_anchors_fall_where_the_rings_are() -> void:
	var run := _changed("anchor")
	var health := run.player.health
	run.arena.drop_anchors(run.boss, 6)
	same(run.arena.anchors.size(), 6, "six of them")
	near(run.arena.anchors[0].at.distance_to(run.player.place), 0, "the first one is for you", 0.5)
	_step(run, 1.0)
	near(run.player.health, health, "there is time to walk away")
	_step(run, 0.3)
	check(run.player.health < health - 10, "but not for ever: %.0f" % (health - run.player.health))
	check(run.arena.fires.size() > 0, "and the floor burns")
	health = run.player.health
	run.player.place = run.arena.fires[0].at
	run.player.position = run.player.place
	_step(run, 1)
	check(run.player.health < health, "which hurts")
	_step(run, 14)
	check(run.arena.fires.is_empty() and run.arena.anchors.is_empty(), "nothing stays behind")
	run.free()

func test_blades_hang_in_the_air_first() -> void:
	var run := _changed("kingfisher")
	var health := run.player.health
	run.arena.feathers(run.boss, 11)
	var many := run.bolts.size()
	check(many > 6, "blades: %d" % many)
	_step(run, 0.6)
	same(run.bolts.size(), many, "they wait")
	near(run.player.health, health, "and do nothing yet")
	_step(run, 3)
	check(run.player.health < health, "then they fly")
	run.free()

func test_a_second_form_ends_with_the_boss() -> void:
	var run := _changed("owner")
	run.arena.tide(run.boss)
	run.arena.sweep(run.boss)
	run.arena.feathers(run.boss, 11)
	run.arena.drop_anchors(run.boss, 6)
	run.boss.hurt(999999, run.player)
	_step(run, 6)
	check(run.arena.tides.is_empty() and run.arena.lights.is_empty(), "waves and lights stop")
	run.free()
