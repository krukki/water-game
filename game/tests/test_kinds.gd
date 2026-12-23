extends "res://tests/suite.gd"
## The Welder, the Mine Crab, the Eel, and whoever hunts you by name.
const DT := 1.0 / 30.0

func _run(more := {}) -> Run:
	var save := Save.new("user://test_kinds.json")
	save.data = Save.DEFAULTS.duplicate(true)
	var run := Run.new()
	run.manual = true
	run.quiet = true
	var what := {number = 7, objective = "data", boss = "warden", event = "calm", rivals = [], halls = ["BAZAAR"]}
	what.merge(more, true)
	run.setup(save, what)
	tree.root.add_child(run)
	for body in run.bodies.duplicate():
		if body is Enemy:
			run.remove(body)
	run.hack_wait = 9999
	run.player.bot = Bot.new(run)
	run.player.bot.idle = true
	return run

func _at(run: Run, x: float, z: float) -> Vector3:
	return run.city.spot_in("BAZAAR", Vector3(x, 0, z))

func _step(run: Run, seconds: float) -> void:
	for i in int(seconds / DT):
		run.step(DT)

func test_a_welder_heals_and_plates_the_others() -> void:
	var run := _run()
	run.player.place = _at(run, 14, 12)
	run.player.position = run.player.place
	var friend := run.spawn("enforcer", _at(run, 24.5, 12.5))
	var welder := run.spawn("welder", _at(run, 28, 13))
	check(welder is Welder, "its own kind")
	friend.stun = 99
	friend.health = friend.max_health * 0.3
	welder.awake = true
	_step(run, 2)
	check(friend.health > friend.max_health * 0.5, "healed: %.0f of %.0f" % [friend.health, friend.max_health])
	check(friend.plate > friend.max_health * 0.2, "and plated: %.0f" % friend.plate)
	same(friend.look.edge, Paint.edge(Enemy.PLATED), "which you can see")
	var before := friend.health
	run.remove(welder)
	friend.hurt(friend.plate * 0.5, null)
	same(friend.health, before, "the plate takes it")
	friend.hurt(friend.plate + 5, null)
	near(before - friend.health, 5.0, "what is left goes through", 0.01)
	same(friend.look.edge, Paint.edge(friend.glow), "and the plate is gone")
	check("welder" in run.save.data.met, "you have read what it does")
	run.free()

func test_a_mine_crab_runs_at_you_and_blows_up() -> void:
	var run := _run()
	run.player.place = _at(run, 20, 12.5)
	run.player.position = run.player.place
	var crab := run.spawn("mine_crab", _at(run, 28, 12.5))
	crab.awake = true
	var health := run.player.health
	_step(run, 4)
	check(not is_instance_valid(crab) or not crab.alive, "it is gone")
	check(run.player.health < health - 8, "and it hurt: %.0f" % (health - run.player.health))
	same(run.kills, 0, "nobody pays you for that")
	run.free()

func test_a_mine_crab_takes_its_friends_with_it() -> void:
	var run := _run()
	run.player.place = _at(run, 12, 12.5)
	run.player.position = run.player.place
	var crab := run.spawn("mine_crab", _at(run, 26, 12.5))
	var next := run.spawn("mine_crab", _at(run, 28.5, 12.5))
	var friend := run.spawn("scrapper", _at(run, 30.5, 12.5))
	for each: Enemy in [crab, next, friend]:
		each.stun = 99
	var health := run.player.health
	crab.hurt(999, run.player)
	_step(run, 0.5)
	same(run.kills, 3, "one shot, all three")
	same(run.player.health, health, "far enough away")
	run.free()

func test_eels_live_in_the_canals_and_stay_there() -> void:
	var found := 0
	for number in [1, 2, 3, 5, 7, 11]:
		var save := Save.new("user://test_kinds.json")
		save.data = Save.DEFAULTS.duplicate(true)
		var run := Run.new()
		run.manual = true
		run.quiet = true
		run.setup(save, {number = number, objective = "data", boss = "warden", event = "calm", rivals = []})
		tree.root.add_child(run)
		var eels := run.bodies.filter(func(b): return b is Eel)
		found += eels.size()
		if run.city.pools:
			check(eels.size() > 0, "map %d has water, and something in it" % number)
		else:
			same(eels.size(), 0, "map %d is dry" % number)
		for i in 300:
			for eel: Eel in eels:
				eel.tick(DT)
		for eel: Eel in eels:
			check(eel.alive and eel.swims_at(eel.place), "map %d: still in the water" % number)
		run.free()
	check(found > 3, "there are eels: %d" % found)

func test_an_eel_bites_who_is_in_the_water() -> void:
	var run: Run
	for number in range(1, 20):
		run = _run({number = number, halls = []})
		if run.city.pools:
			break
		run.free()
	var middle := Vector3(run.city.pools[0][0].x, 0, run.city.pools[0][0].y)
	var spot := run._in_the_water(middle, 3)
	check(spot != Vector3.ZERO, "deep water")
	var eel := run.spawn("eel", spot)
	run.player.place = spot + Vector3.UP * 9
	run.player.position = run.player.place
	eel._notice()
	check(eel.target == null, "you are not in the water")
	run.player.place = run._in_the_water(middle, 3)
	run.player.position = run.player.place
	var health := run.player.health
	_step(run, 2.5)
	check(run.player.health < health, "now you are")
	check("eel" in run.save.data.met, "and you know what bit you")
	run.water = -9
	_step(run, 9)
	check(not is_instance_valid(eel) or not eel.alive, "without water it dies")
	run.free()

func test_the_third_time_someone_comes_for_you() -> void:
	var run := _run()
	for i in 3:
		run.ring_alarm(run.player.place, "A camera saw you", [])
		same(run.caught, i + 1, "caught")
		run.alarm_left = 0
	check(run.hunter == null, "not at once")
	_step(run, 9.5)
	check(run.hunter != null, "but soon")
	var hunter := run.hunter
	check(hunter.title in Data.HUNTERS.values().map(func(h): return h.name), "someone with a name: %s" % hunter.title)
	var guard := run.spawn("scrapper", hunter.place)
	check(run.hostile(hunter, run.player) and not run.hostile(hunter, guard) and not run.hostile(guard, hunter), "they only want you")
	var far := hunter.place.distance_to(run.player.place)
	_step(run, 3)
	check(hunter.place.distance_to(run.player.place) < far - 4, "and they come")
	hunter.hurt(99999, run.player)
	same(run.blacks.size(), 1, "beating them gives a black chip")
	check(run.hunter == null, "nobody hunts you now")
	run.free()

func test_work_on_the_objective_does_not_bring_a_hunter() -> void:
	var run := _run()
	for item in run.items.filter(func(i): return i.kind == "terminal"):
		run._finish_item(item, run.player)
		run.alarm_left = 0
	same(run.caught, 0, "that is only your job")
	run.free()

func test_every_hunter_fights_with_a_trick() -> void:
	for id in Data.HUNTERS:
		var run := _run()
		run.player.place = _at(run, 14, 12.5)
		run.player.position = run.player.place
		run.send_hunter(id)
		run.hunter.place = _at(run, 26, 12.5)
		run.hunter.position = run.hunter.place
		run.hunter.trick_wait = 0
		run.player.max_health = 9999
		run.player.health = 9999
		_step(run, 0.7)
		match id:
			"mako": check(run.hunter.rushing > 0, "runs at you")
			"lantern": check(run.player.blind > 0, "blinds you")
			"fingers": same(run.bodies.filter(func(b): return b is MineCrab).size(), 2, "brings two crabs")
		_step(run, 6)
		check(run.player.health < 9999, "%s hurts you" % id)
		run.blacks = Data.BLACK.keys()
		var chips := run.items.filter(func(i): return i.kind == "chip").size()
		run.hunter.hurt(99999, run.player)
		same(run.items.filter(func(i): return i.kind == "chip").size(), chips + 2, "with every black chip awake you get two others")
		run.free()

func test_all_kinds_turn_up() -> void:
	var run := _run()
	var seen := {}
	for i in 400:
		seen[run._pick_kind()] = true
	check(seen.has("welder") and seen.has("mine_crab"), "new faces: %s" % [seen.keys()])
	check(not seen.has("eel"), "but no eel on dry land")
	run.free()
