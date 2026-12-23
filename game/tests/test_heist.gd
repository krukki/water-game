extends "res://tests/suite.gd"
## Carrying the core to the submarine.
const DT := 1.0 / 60.0

func _run(breach := {}) -> Run:
	var save := Save.new("user://test_heist.json")
	save.data = Save.DEFAULTS.duplicate(true)
	var run := Run.new()
	run.manual = true
	run.quiet = true
	run.setup(save, {number = 7, objective = "heist", boss = "warden", event = "calm", rivals = []}.merged(breach, true))
	tree.root.add_child(run)
	run.hack_wait = 9999
	run.player.guns = [Gun.new(Data.gun("ak47")), Gun.new(Data.gun("shotgun"))] as Array[Gun]
	run.player.bot = Bot.new(run)
	run.player.bot.idle = true
	run.player.bot.tough = true
	return run

func _step(run: Run, seconds: float) -> void:
	for i in roundi(seconds / DT):
		run.step(DT)

func _first(run: Run, kind: String) -> Item:
	return run.items.filter(func(i): return i.kind == kind)[0]

func _go(run: Run, item: Item) -> void:
	run.player.place = item.position
	run.player.position = item.position
	run.player.controls.use = false
	_step(run, 0.1)

func _take(run: Run) -> void:
	_go(run, _first(run, "cradle"))
	run.player.controls.use = true
	_step(run, 4.2)
	run.player.controls.use = false

func test_the_core_goes_to_the_submarine_and_then_comes_the_boss() -> void:
	var run := _run()
	same(run.goals_left(), 2, "take it, bring it")
	check(not run.usable(_first(run, "hatch")), "nothing to put in yet")
	_take(run)
	check(run.carrying, "you have it")
	same(run.player.gun().data.name, "Glock", "only a pistol")
	check(run.boss == null, "no boss yet")
	_go(run, _first(run, "hatch"))
	run.player.controls.use = true
	_step(run, 1.8)
	check(not run.carrying, "it is in")
	same(run.player.gun().data.name, "AK-47", "your own gun again")
	same(run.goals_left(), 0, "all done")
	check(run.boss != null, "the boss wakes up")
	run.free()

func test_putting_it_down_and_taking_it_again() -> void:
	var run := _run()
	_take(run)
	run.player.hold(1)
	check(not run.carrying, "put down")
	same(run.player.held, 0, "the key only puts it down")
	same(run.goals_left(), 2, "it still has to go home")
	_step(run, 1.2)
	var core := _first(run, "core")
	check(core.position.distance_to(run.player.place) < 2.9, "in front of you")
	run.player.controls.use = true
	_step(run, 0.1)
	check(run.carrying, "and up again")
	check(not run.items.any(func(i): return i.kind == "core"), "there is only one")
	run.free()

func test_it_falls_to_the_floor_when_you_let_go_in_the_air() -> void:
	var run := _run()
	_take(run)
	var floor_at := run.player.place.y
	run.player.place.y += 5
	run.put_down()
	near(_first(run, "core").position.y, floor_at, "on the floor", 0.6)
	run.free()

func test_everyone_near_comes_for_the_core() -> void:
	var run := _run()
	for body in run.bodies.duplicate():
		if body is Enemy:
			run.remove(body)
	var node := run.city.node_at(run.player.place)
	var one := run.spawn("gunner", run.player.place + Vector3(-9, 0, 0))
	one.hunting = false
	run.carrying = true
	_step(run, 0.6)
	check(one.hunting and one.awake, "it comes")
	check(node >= 0, "a place")
	run.free()

func test_friends_leave_the_core_to_you() -> void:
	var run := _run()
	var friend := Body.new()
	friend.place = _first(run, "cradle").position
	var errand := run.errand_for(friend)
	check(errand == null or errand.kind not in ["cradle", "core", "hatch"], "not theirs")
	friend.free()
	run.free()

func test_a_late_start_has_a_shorter_way() -> void:
	var far := []
	for elapsed in [0.0, Clock.LENGTH * 0.6]:
		var run := _run({elapsed = elapsed})
		same(run.goals_left(), 2, "both goals are there")
		far.append(_first(run, "cradle").position.distance_to(run.city.dock))
		run.free()
	check(far[1] < far[0], "%.0f and %.0f metres" % [far[0], far[1]])

func test_leaving_early_with_the_core_still_pays() -> void:
	var run := _run()
	run.pot = 0
	run.carrying = true
	run.clock.left = 0
	run.escape()
	check(run.result.pot >= Run.BOUNTY / 2, "it is worth %d" % run.result.pot)
	check(not run.result.won, "but it is no victory")
	run.free()
