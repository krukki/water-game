extends "res://tests/suite.gd"
## Friends and enemies find their way by themselves: from anywhere in a market to anywhere else, on their own feet.

const MAPS := [101, 406, 603, 704]

func test_a_walker_gets_everywhere_by_itself() -> void:
	var save := Save.new("user://follow.json")
	save.data = Save.DEFAULTS.duplicate(true)
	save.data.crew = ["breacher"]
	save.data.team = ["breacher"]
	var maps: Array = MAPS
	if OS.has_environment("FIRST_MAP"):
		maps = range(int(OS.get_environment("FIRST_MAP")), int(OS.get_environment("FIRST_MAP")) + int(OS.get_environment("EACH")))
	for number: int in maps:
		var run := Run.new()
		run.manual = true
		run.setup(save, {number = number, objective = "data", boss = "warden", event = "calm", rivals = []})
		tree.root.add_child(run)
		var city := run.city
		var who: Diver = run.crew[0]
		var dice := RandomNumberGenerator.new()
		dice.seed = number
		for i in 60 if OS.has_environment("FIRST_MAP") else 25:
			var from := dice.randi() % city.nodes.size()
			var to := dice.randi() % city.nodes.size()
			var aside := Vector3(dice.randf_range(-0.3, 0.3), 0, dice.randf_range(-0.3, 0.3))
			var start := city.nodes[from] + aside
			if city.home[from] < 0 or city.home[to] < 0 or city.ground(start.x, start.z, start.y) == City.NOWHERE:
				continue
			who.place = start
			who.last_steps = PackedInt32Array()
			who.look_wait = 0
			check(_walks(run, who, city.nodes[to]), "map %d, %s: from %s to %s, still at %s" % [number, city.room_at(who.place), start, city.nodes[to], who.place])
		run.free()

func _walks(run: Run, who: Diver, goal: Vector3) -> bool:
	var last := who.place
	var still := 0.0
	for k in 30 * 120:
		run.path_budget = 3
		if who.go_to(goal, 1 / 30.0, 1.2):
			return true
		still += 1 / 30.0
		if who.place.distance_to(last) > 0.8:
			last = who.place
			still = 0
		if still > 4:
			return false
	return false
