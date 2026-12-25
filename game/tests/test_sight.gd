extends "res://tests/suite.gd"

func _run(number: int) -> Run:
	var save := Save.new("user://test_sight.json")
	save.data = Save.DEFAULTS.duplicate(true)
	Game.save = save
	var run := Run.new()
	run.manual = true
	run.setup(save, {number = number, objective = "data", boss = "warden", event = "calm", rivals = []})
	tree.root.add_child(run)
	return run

## Whoever you can see is drawn, most of those behind walls are not, and to find that out takes no time.
func test_only_what_you_can_see_is_drawn() -> void:
	var shown := 0
	var all := 0
	var spent := 0
	var ticks := 0
	for number in [1, 7]:
		var run := _run(number)
		for i in 10:
			run.call_group_in(4, true)
		for hall in run.city.halls.size():
			var there := Array(run.city.nodes).filter(func(at): return run.city.hall_at(at + Vector3.UP) == hall)
			run.eye.position = there[there.size() / 2] + Vector3.UP * 1.6
			run.sight.last_eye = run.eye.position
			for i in 30:
				var from := Time.get_ticks_usec()
				run.sight.tick(1 / 60.0)
				spent += Time.get_ticks_usec() - from
				ticks += 1
			for one: Node3D in run.bodies + run.items:
				if one == run.player:
					continue
				all += 1
				shown += int(one.visible)
				check(one.visible or not run.city.sees(run.eye.position, one.position + Vector3.UP), "market %d: %s at %s is hidden from %s" % [number, one, one.position, run.eye.position])
		run.free()
	print("  %d%% of all is drawn, %.2f ms each time" % [100 * shown / all, spent / 1000.0 / ticks])
	check(shown < all * 0.7, "%d of %d are drawn" % [shown, all])
	check(spent / 1000.0 / ticks < 1.5, "it takes %.2f ms" % (spent / 1000.0 / ticks))

## You turn a corner, or the enemy does, and nobody is missing.
func test_nobody_pops_up_in_front_of_you() -> void:
	var run := _run(3)
	for i in 6:
		run.call_group_in(4, true)
	var luck := RandomNumberGenerator.new()
	luck.seed = 4
	var late := 0
	var looked := 0
	for go in 14:
		var node := luck.randi() % run.city.count()
		if run.city.home[node] < 0:
			continue
		var place := run.city.node_position(node)
		run.eye.position = place + Vector3.UP * 1.6
		run.sight.last_eye = run.eye.position
		for i in 180:
			# Towards the submarine, as fast as you run.
			var next := run.city.next_step(run.city.home, run.city.node_at(place))
			place = place.move_toward(run.city.node_position(next), 7.5 / 60)
			run.eye.position = place + Vector3.UP * 1.6
			run.sight.tick(1 / 60.0)
			if i % 5 == 0:
				for body in run.bodies:
					if body != run.player and run.city.sees(run.eye.position, body.position + Vector3.UP):
						looked += 1
						late += int(not body.visible)
	print("  %d of %d seen too late" % [late, looked])
	check(looked > 100, "only %d were in sight" % looked)
	check(late <= looked * 0.01, "%d of %d were drawn too late" % [late, looked])
	run.free()
