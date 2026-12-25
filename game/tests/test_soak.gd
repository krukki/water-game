extends "res://tests/suite.gd"
## Flaws that came to light when an automatic player went through many whole Breaches.

func _run(more := {}) -> Run:
	var save := Save.new("user://test_soak.json")
	save.data = Save.DEFAULTS.duplicate(true)
	save.data.merge(more, true)
	Game.save = save
	var run := Run.new()
	run.manual = true
	run.setup(save, {number = 7, objective = "reactor", boss = "warden", event = "calm", rivals = [], halls = ["BAZAAR", "THE SINK"]})
	tree.root.add_child(run)
	run.quiet = true
	for body in run.bodies.duplicate():
		if body is Enemy and body is not Boss:
			run.remove(body)
	return run

## Every place where you can stand with your face to a wall, and what you put down there.
func test_what_you_put_down_stays_on_your_side_of_the_wall() -> void:
	var run := _run()
	var luck := RandomNumberGenerator.new()
	luck.seed = 3
	var walls := 0
	for i in 400:
		var at := run.city.node_position(luck.randi() % run.city.count())
		var way := Vector3.FORWARD.rotated(Vector3.UP, luck.randf() * TAU)
		for far: float in [1.6, 14.0]:
			walls += int(run.city.ray(at + Vector3.UP, way, far).distance < far)
			var spot := run.in_front(at, way, far)
			check(spot.y < at.y + 1.01 and spot.y > -9 and run.city.airy(spot + Vector3.UP * 0.5, 0.15), "from %s, %.1f m ahead: %s" % [at, far, spot])
			check(run.city.sees(at + Vector3.UP, Vector3(spot.x, at.y + 1, spot.z)), "%s is behind a wall from %s" % [spot, at])
	check(walls > 50, "only %d walls" % walls)
	run.free()

func test_the_lure_and_the_turret_stay_inside() -> void:
	var run := _run({crew = ["siren"], team = ["siren"]})
	# Close to the hull, looking at it.
	var edge := run.city.spot_in("BAZAAR", Vector3(24.5, 0, 12.5))
	for i in 8:
		run.player.place = edge
		run.player.yaw = i * TAU / 8
		run.lure(run.in_front(edge, run.player.facing(), 14), 7)
		run.turret_wait = 0
		run.place_turret(run.in_front(edge, run.player.facing(), 1.6))
		run.player.yaw = i * TAU / 8
		for body in run.bodies:
			if body is Helper:
				check(body.place.y < edge.y + 4 and not run.city.inside(body.place + Vector3.UP * 0.3), "%s stands at %s" % [body, body.place])
	run.free()

## Its bite can end the fight at once: whoever it bit may be gone, or on its side, before it looks again.
func test_an_eel_that_loses_its_prey_as_it_bites() -> void:
	var run := _run()
	var eel := Eel.new()
	eel.run = run
	var prey := Prey.new()
	prey.run = run
	prey.eel = eel
	eel.look = Rig.new()
	eel.target = prey
	eel.reach = 3
	eel.wait = 0
	eel._fight(0.05)
	check(prey.bitten and eel.target == null, "the fight is over")
	eel.look.free()
	eel.free()
	prey.free()
	run.free()

## Two things side by side: you get the one that you look at, not the one that happens to be a hand closer.
func test_you_use_what_you_look_at() -> void:
	var run := _run()
	var here := run.city.spot_in("BAZAAR", Vector3(24.5, 0, 12.5))
	for item in run.items.duplicate():
		if item.position.distance_to(here) < 6:
			run.remove_item(item)
	run.player.place = here
	run.player.position = here
	var way := run.player.facing()
	var side := way.cross(Vector3.UP)
	var chest := run.add_item("chest", "", "Open", here + way * 1.6 + side * 0.9, 1)
	var cage := run.add_item("creature", Data.PETS.keys()[0], "Open", here + way * 1.2 - side * 0.9, 2)
	for each in [chest, cage, chest]:
		run.player.look_at_point(each.position + Vector3.UP * 0.6)
		run._tick_items(0.05)
		check(run.focus == each, "you look at the %s and get %s" % [each.kind, run.focus.kind if run.focus else "nothing"])
	# With your back to both, the nearer one will do.
	run.player.yaw += PI
	run._tick_items(0.05)
	check(run.focus != null, "you still reach them")
	run.free()

## A boss with a wall between you and itself goes around it, however near you are.
func test_a_boss_walks_around_the_wall() -> void:
	var run := _run()
	run.wake_boss()
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	var tried := 0
	for i in 4000:
		if tried >= 8:
			break
		var a := run.city.node_position(luck.randi() % run.city.count())
		var b := a + Vector3.RIGHT.rotated(Vector3.UP, luck.randf() * TAU) * 4.5
		b = run.city.node_position(run.city.node_at(b))
		if absf(a.y - b.y) > 1 or a.distance_to(b) < 3.5 or a.distance_to(b) > 5.8 or run.city.sees(a + Vector3.UP * 1.2, b + Vector3.UP * 1.2) or run.city.sees(a + Vector3.UP * 2, b + Vector3.UP * 1.2):
			continue
		var steps := run.city.reach_from(run.city.node_at(a))
		if steps[run.city.node_at(b)] < 0 or steps[run.city.node_at(b)] > 40:
			continue
		tried += 1
		var boss: Boss = run.boss
		boss.place = b
		boss.position = b
		boss.awake = true
		boss.target = run.player
		run.player.place = a
		run.player.position = a
		boss.sees_target = false
		var before := b
		for k in 40:
			boss.wait = 9
			boss.target = run.player
			boss.sees_target = false
			run.path_budget = 9
			boss._fight(0.05)
			boss.position = boss.place
		check(boss.place.distance_to(before) > 0.5, "the boss stays at %s, and you are at %s behind a wall" % [b, a])
	check(tried >= 5, "only %d walls" % tried)
	run.free()

class Prey extends Body:
	var eel: Eel
	var bitten := false
	func hurt(_much: float, _from: Body, _head := false) -> void:
		bitten = true
		eel.target = null

## Two weapon chests could give the same gun, and the workbench cannot join a gun with itself.
func test_the_same_gun_twice_becomes_salvage() -> void:
	var run := _run()
	var me := run.player
	var own := run._gun_id(me.guns[0])
	var before := run.pot
	run._finish_item(run.drop("gun", own, me.place), me)
	same(me.guns.size(), 1, "guns")
	check(run.pot > before, "it is worth something")
	for i in 30:
		run._open_crate(run.add_item("crate", "", "", me.place, 1.0))
	var kinds := {}
	for item in run.items:
		if item.kind == "gun":
			kinds[item.id] = kinds.get(item.id, 0) + 1
	check(kinds.size() == Data.CRATE_GUNS.filter(func(id): return id != own).size(), "every other gun: %s" % kinds)
	run.free()

func test_two_guns_in_one_are_not_thrown_away() -> void:
	var run := _run()
	var me := run.player
	var fused := Gun.new(Data.fuse("ak47", "glock"))
	me.guns = [fused, Gun.new(Data.gun("shotgun"))]
	me.held = 0
	run._take_gun("deagle")
	check(fused in me.guns, "you still have it")
	same(me.guns[me.held].data.name, Data.GUNS.deagle.name, "you hold the new one")
	# With a third slot, the bench takes the two that are still plain.
	me.guns.append(Gun.new(Data.gun("glock")))
	run._finish_item(run.items.filter(func(i): return i.kind == "bench")[0], me)
	same(me.guns.size(), 2, "guns after the bench")
	check(fused in me.guns and me.gun().data.has("about") and me.gun() != fused, "two pairs")
	run.free()

## Every tick of slow time once wrote an error, because an enemy is no helper.
func test_slow_time_slows_enemies_and_not_your_machines() -> void:
	var run := _run()
	run.black.overclock = 5.0
	var turret := Helper.new()
	var enemy := Enemy.new()
	same(run.black.pace(enemy), 0.3, "an enemy")
	same(run.black.pace(turret), 1.0, "a turret")
	same(run.black.pace(run.player), 1.0, "you")
	turret.free()
	enemy.free()
	run.free()

## It used to lie there as a plain Glock.
func test_two_guns_in_one_look_like_both_on_the_floor() -> void:
	for id: String in Data.FUSIONS.keys() + Data.GUNS.keys():
		var look := Looks.item("gun", id)
		same(look.find_children("muzzle", "", true, false).size(), id.split("+").size(), id)
		var hands := look.find_children("hand?", "", true, false)
		same(hands.size(), 2 * id.split("+").size(), "each model comes with two hands: " + id)
		for hand in hands:
			check(not hand.visible, "no hands on it: " + id)
		look.free()
