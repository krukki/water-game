extends "res://tests/suite.gd"
## Small things that make the game kinder, without changing how a Breach is won.

func _run() -> Run:
	var save := Save.new("user://test_small.json")
	save.data = Save.DEFAULTS.duplicate(true)
	Game.save = save
	var run := Run.new()
	run.manual = true
	run.setup(save, {number = 7, objective = "reactor", boss = "warden", event = "calm", rivals = [], halls = ["BAZAAR", "THE SINK"]})
	tree.root.add_child(run)
	run.quiet = true
	for body in run.bodies.duplicate():
		if body is Enemy:
			run.remove(body)
	run.player.place = run.city.spot_in("BAZAAR", Vector3(24.5, 0, 12.5))
	run.player.position = run.player.place
	return run

func test_a_jump_just_before_you_land_still_counts() -> void:
	var run := _run()
	var me := run.player
	for early in [2, 5, 20]:
		me.on_floor = true
		me.fall_speed = 0
		me.controls.jump = true
		me.tick(0.02)
		me.jumps_left = 0
		var ticks := 0
		# Up, and down again until you are nearly there.
		while not me.on_floor and ticks < 200:
			ticks += 1
			me.tick(0.02)
		var whole := ticks
		me.controls.jump = true
		me.tick(0.02)
		me.jumps_left = 0
		for i in whole - early:
			me.tick(0.02)
		me.controls.jump = true
		me.tick(0.02)
		var again := false
		for i in early + 3:
			me.tick(0.02)
			again = again or me.fall_speed > 5
		same(again, early < 6, "pressed %.2f s before the floor" % (early * 0.02))
		for i in 100:
			me.tick(0.02)
	run.free()

## The deagle fires once for each click. A click that comes a little early waits for the gun.
func test_an_early_click_waits_for_the_gun() -> void:
	var run := _run()
	var me := run.player
	me.guns[0] = Gun.new(Data.gun("deagle"))
	var gun := me.gun()
	me.click()
	me.tick(0.02)
	same(gun.ammo, gun.most - 1, "the first click fires, even if the button is up again")
	me.tick(0.02)
	while gun.wait > 0.08:
		me.tick(0.02)
	me.click()
	for i in 10:
		me.tick(0.02)
	same(gun.ammo, gun.most - 2, "the early click fires once")
	me.click()
	me.tick(0.02)
	for i in 40:
		me.tick(0.02)
	same(gun.ammo, gun.most - 2, "a click that is far too early does nothing")
	run.free()

func test_the_mouse_is_calmer_while_you_aim() -> void:
	var run := _run()
	var me := run.player
	me.aiming = 0
	var free := me.mouse_calm()
	me.aiming = 1
	check(absf(me.mouse_calm() / free - (1 - me.gun().data.get("zoom", 0.24))) < 0.01, "it is %.2f of the usual" % (me.mouse_calm() / free))
	run.free()

func test_vending_machines_sell_cans() -> void:
	var run := _run()
	var machines := run.items.filter(func(item): return item.kind == "snack")
	var props := run.city.props.filter(func(prop): return prop[0] == "vending")
	check(machines.size() > 0 and machines.size() <= props.size(), "%d of %d machines work" % [machines.size(), props.size()])
	var item: Item = machines[0]
	var me := run.player
	me.health = 20
	run.pot = 0
	run._finish_item(item, me)
	check(not item.done and me.health == 20, "nothing for nothing")
	run.pot = 100
	me.health = me.max_health
	run._finish_item(item, me)
	check(not item.done and run.pot == 100, "it takes no money from someone who is not hurt")
	me.health = 20
	var kept := 0
	for i in 40:
		if item.done:
			break
		var before := me.health
		var had := run.pot
		run._finish_item(item, me)
		same(run.pot, had - Run.CAN, "you pay")
		kept += int(me.health == before)
	check(item.done and item not in run.items, "it is empty after two cans")
	same(me.health, 20.0 + 2 * Run.CAN_HEALS, "two cans, and %d times it kept the money" % kept)
	run.free()

## Not every machine stands free, but you can buy from nearly all of them, and never from behind.
func test_you_can_reach_the_machines() -> void:
	var all := 0
	var good := 0
	var odd := 0
	for number in 5:
		var run := Run.new()
		run.manual = true
		run.setup(Game.save, {number = 900 + number, objective = "reactor", boss = "warden", event = "calm", rivals = []})
		tree.root.add_child(run)
		run.quiet = true
		var near := {}
		for node in run.city.count():
			var at := run.city.node_position(node)
			for item in run.items:
				if item.kind == "snack" and at.distance_to(item.position) < 2.2:
					near.get_or_add(item, []).append(at)
		for item in run.items.duplicate():
			if item.kind != "snack":
				continue
			all += 1
			for at: Vector3 in near.get(item, []):
				run.player.place = at
				run.player.position = at
				run.player.look_at_point(item.position + Vector3.UP * 1.1)
				run._tick_items(0.0)
				if run.focus == item:
					good += 1
					if (at - item.position).dot(item.basis.z) < 0:
						odd += 1
					break
		run.free()
	print("   machines: %d, you can buy from %d" % [all, good])
	check(all > 20 and good > all * 0.93, "%d of %d can be used" % [good, all])
	same(odd, 0, "used from behind")

func test_the_way_there_tells_you_something() -> void:
	check(Board.TIPS.size() >= 12, "enough of them")
	for tip in Board.TIPS:
		check(Portuguese.WORDS.has(tip), "in Portuguese: " + tip)
		check(tip.length() < 110, "short: " + tip)

func test_the_colour_of_the_crosshair() -> void:
	var settings: Dictionary = Save.DEFAULTS.settings.duplicate(true)
	check(Data.CROSSHAIRS.has(settings.sight), "the first one")
	settings.sight = "nonsense"
	var file := FileAccess.open("user://test_sight_colour.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({settings = settings}))
	file.close()
	same(Save.new("user://test_sight_colour.json").data.settings.sight, Save.DEFAULTS.settings.sight, "a colour that does not exist")
