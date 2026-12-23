extends "res://tests/suite.gd"
## An automatic player tries whole Breaches. It checks that they can be finished, not that they are fun.

func test_whole_breaches_can_be_finished() -> void:
	var first := int(OS.get_environment("FIRST_MAP")) if OS.has_environment("FIRST_MAP") else 100
	var finished := 0
	for i in 3:
		var save := Save.new("user://test_whole_%d.json" % first)
		save.data = Save.DEFAULTS.duplicate(true)
		save.data.merge({crew = ["stitcher"], team = ["stitcher"], augmentations = ["steady", "quick_hands"]}, true)
		var run := Run.new()
		run.manual = true
		run.setup(save, {number = first + i, objective = Data.OBJECTIVES.keys()[i % Data.OBJECTIVES.size()], boss = ["warden", "static", "anchor", "kingfisher"][(first + i) % 4],
			event = Data.EVENTS.keys()[(first + i) % 5], rivals = ["honest"] if i == 1 else []})
		tree.root.add_child(run)
		run.player.bot = Bot.new(run)
		run.player.bot.tough = true
		var worst := 0
		while not run.over and run.clock.elapsed() < 1000:
			var started := Time.get_ticks_usec()
			run.step(1.0 / 20)
			worst = maxi(worst, Time.get_ticks_usec() - started)
		finished += int(run.won)
		print("  map %d %s: %s at %s, level %d, %d kills, damage taken %d, slowest step %.1f ms" % [first + i, run.breach.objective,
			"escaped" if run.won else "not finished (%s)" % run.player.bot.doing, run.clock.text(), run.level, run.kills, run.player.taken, worst / 1000.0])
		if not run.won:
			var node := run.city.node_at(run.player.place)
			print("  stuck at %s, dock %s, node height %.2f, steps left %d" % [run.player.place, run.city.dock, run.city.node_position(node).y, run._dock_steps()[node]])
		run.free()
	same(finished, 3, "breaches finished")
