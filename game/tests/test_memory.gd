extends "res://tests/suite.gd"
## Nothing of a market stays behind once you leave it.

func _save() -> Save:
	var save := Save.new("user://test_memory.json")
	save.data = Save.DEFAULTS.duplicate(true)
	return save

func test_a_market_is_freed_when_nobody_needs_it() -> void:
	for number in 4:
		var city := City.new(number)
		var still := weakref(city) as WeakRef
		city = null
		check(still.get_ref() == null, "market %d stays in memory" % number)

func test_a_dive_leaves_nothing_behind() -> void:
	for number in 3:
		var run := Run.new()
		run.manual = true
		run.quiet = true
		run.setup(_save(), {number = number, objective = ["data", "reactor", "hunt"][number], boss = "warden", event = "calm", rivals = []})
		tree.root.add_child(run)
		var view := CityView.new()
		view.build(run)
		run.add_child(view)
		run.player.bot = Bot.new(run)
		for i in 240:
			run.step(1 / 30.0)
		var city := weakref(run.city) as WeakRef
		var bot := weakref(run.player.bot) as WeakRef
		var gun := weakref(run.player.gun()) as WeakRef
		var nodes := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
		run.free()
		await tree.process_frame
		check(city.get_ref() == null, "the market of dive %d stays in memory" % number)
		check(bot.get_ref() == null, "the bot of dive %d stays in memory" % number)
		check(gun.get_ref() == null, "a gun of dive %d stays in memory" % number)
		check(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) <= nodes, "dive %d leaves %d nodes without a parent" % [number, Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) - nodes])
