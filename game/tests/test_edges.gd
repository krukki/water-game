extends "res://tests/suite.gd"
## The awkward moments: things ending, dying or drowning at the same time.

func _run(changes := {}, breach := {}) -> Run:
	var save := Save.new("user://test_edges.json")
	save.data = Save.DEFAULTS.duplicate(true)
	save.data.merge(changes, true)
	var run := Run.new()
	run.manual = true
	run.quiet = true
	var what := {number = 21, objective = "data", boss = "warden", event = "calm", rivals = []}
	what.merge(breach, true)
	run.setup(save, what)
	for body in run.bodies.duplicate():
		if body is Enemy:
			run.remove(body)
	return run

func _step(run: Run, seconds: float) -> void:
	for i in int(seconds * 30):
		run.step(1.0 / 30)

func _count_endings(run: Run) -> Array:
	var ends := [0]
	run.finished.connect(func(): ends[0] += 1)
	return ends

func test_dying_as_the_timer_ends_counts_once() -> void:
	var run := _run()
	var ends := _count_endings(run)
	run.pot = 100
	run.clock.left = 0.02
	run.player.hurt(9999, null)
	run.die()
	run.escape()
	_step(run, 1)
	same(ends[0], 1, "endings")
	check(not run.won, "a dead diver has not won")
	same(run.save.data.deaths, 1, "deaths")
	same(run.save.data.salvage, 50, "half the pot, once")
	var again := Save.new("user://test_edges.json")
	check(not again.settle_abandoned(), "starting the game again does not count it twice")
	same(again.data.deaths, 1, "deaths after a restart")
	run.free()

func test_escaping_as_the_timer_ends_counts_once() -> void:
	var run := _run()
	var ends := _count_endings(run)
	run.complete()
	run.clock.left = 0.01
	run.player.controls.use = true
	_step(run, 3)
	run.die()
	same(ends[0], 1, "endings")
	check(run.won, "finished and out")
	same(run.save.data.deaths, 0, "deaths")
	same(run.save.data.escapes, 1, "escapes")
	run.free()

func test_the_boss_falling_as_you_fall() -> void:
	var run := _run()
	var ends := _count_endings(run)
	run.wake_boss()
	run.player.hurt(9999, null)
	run.boss.hurt(99999, run.player)
	_step(run, 1)
	same(ends[0], 1, "endings")
	same(run.save.data.deaths, 1, "deaths")
	same(run.save.data.escapes, 0, "escapes")
	run.free()

func test_leaving_without_the_goal_is_allowed_once_the_glass_breaks() -> void:
	var run := _run()
	run.pot = 40
	run.player.controls.use = true
	_step(run, 2)
	check(not run.over, "the dock is shut before that")
	run.clock.left = 0.0
	run.player.controls.use = false
	_step(run, 0.1)
	run.player.controls.use = true
	_step(run, 2)
	check(run.over and not run.won and run.result.left, "out, without the win")
	same(run.save.data.salvage, 40, "keeps what was found")
	same(run.save.data.deaths, 0, "not a death")
	run.free()

func test_everyone_can_fall_while_in_use() -> void:
	var run := _run({crew = ["breacher"], team = ["breacher"]}, {rivals = ["honest", "greedy"]})
	var rivals := run.bodies.filter(func(b): return b.team == "rival")
	run.talk(rivals[0], 0.0)
	rivals[1].place = run.player.place + Vector3(0, 0, 1)
	_step(run, 0.1)
	var enemy := run.spawn("scrapper", run.city.walk(run.player.place, Vector3(3, 0, 0)))
	enemy.awake = true
	run.possess(enemy)
	_step(run, 0.2)
	for body in [enemy, rivals[0], rivals[1]]:
		body.hurt(99999, null)
	run.crew[0].hurt(99999, null)
	run.wake_boss()
	_step(run, 0.5)
	run.boss.hurt(99999, null)
	run.order_crew()
	_step(run, 2)
	check(run.player.puppet == null, "back in your own body")
	check(run.allies.is_empty(), "a dead partner takes no share")
	check(run.done, "the boss still counts")
	run.escape()
	same(run.result.shares, 1, "shares")
	run.free()

func test_the_highest_water_covers_nothing_you_need() -> void:
	for number in range(30, 34):
		for objective in Data.OBJECTIVES:
			var run := _run({}, {number = number, objective = objective})
			run.clock.left = 1.0
			run.water = Clock.WATER.max()
			# Only the water is on trial here, not the bomb or the boss.
			run.player.bot = Bot.new(run)
			run.player.bot.tough = true
			run.player.bot.idle = true
			for goal in run.items.filter(func(i): return i.goal):
				if not goal.done:
					run.player.place = goal.position
					run.player.position = goal.position
					run.player.controls.use = false
					_step(run, 0.1)
					run.player.controls.use = run.usable(goal)
					_step(run, 9)
			check(run.goals_left() == 0, "map %d %s: %d goals out of reach" % [number, objective, run.goals_left()])
			run.drop("chip", "contagion", run.player.place)
			run.player.controls.use = false
			_step(run, 0.1)
			run.player.controls.use = true
			_step(run, 1)
			check("contagion" in run.chips, "map %d: chip under water" % number)
			run.free()

func test_catching_your_breath_heals_only_to_half() -> void:
	var run := _run()
	var half: float = run.player.max_health / 2
	run.player.hurt(run.player.health - 10, null)
	_step(run, 4)
	check(run.player.health < 11, "not at once")
	_step(run, 20)
	check(absf(run.player.health - half) < 1, "got to %.0f of %.0f" % [run.player.health, run.player.max_health])
	run.player.health = half + 10
	_step(run, 10)
	same(run.player.health, half + 10, "never above half")
	run.free()

func test_enemies_start_softer_and_end_harder() -> void:
	var run := _run()
	var hits := []
	for danger in [1.0, 2.5, 4.0]:
		var enemy := Enemy.new()
		enemy.run = run
		enemy.become("scrapper", danger)
		hits.append(enemy.damage)
		enemy.free()
	check(hits[0] < 7 and hits[2] > hits[0] * 2.3 and hits[1] > hits[0], "damage %s" % [hits])
	run.free()

func test_a_downed_friend_under_water_can_be_helped() -> void:
	var run := _run({crew = ["breacher"], team = ["breacher"]})
	run.water = Clock.WATER.max()
	var friend: Diver = run.crew[0]
	friend.hurt(99999, null)
	check(friend.down, "down, not gone")
	run.player.controls.use = false
	friend.place = run.player.place + Vector3(0, 0, 1)
	_step(run, 0.1)
	run.player.controls.use = true
	_step(run, 3)
	check(not friend.down, "back up")
	run.free()
