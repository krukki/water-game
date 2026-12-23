extends "res://tests/suite.gd"
## Figures bend, fall and hold things. Whether they look good is judged from pictures.

func _run() -> Run:
	var save := Save.new("user://test_looks.json")
	save.data = Save.DEFAULTS.duplicate(true)
	var run := Run.new()
	run.manual = true
	run.quiet = true
	run.setup(save, {number = 7, objective = "data", boss = "warden", event = "calm", rivals = []})
	tree.root.add_child(run)
	for body in run.bodies.duplicate():
		if body is Enemy:
			run.remove(body)
	return run

func test_every_figure_can_be_made_and_moved() -> void:
	for kind in Data.ENEMIES.keys() + ["diver", "turret", "drone"] + Data.BOSSES.keys().map(func(id): return "boss_" + id):
		var rig := Looks.figure(kind, Color.WHITE, Color.RED, 1.0)
		check(rig.joints.has("hips"), "%s has no hips" % kind)
		for i in 30:
			rig.stride += 0.1
			rig.speed = 5
			rig.armed = i > 15
			rig.pose(0.03)
		# Mother Static floats.
		if rig.joints.has("legR") and rig.way != "float":
			check(absf(rig.joints.legR.rotation.x - rig.joints.legL.rotation.x) > 0.05, "%s does not walk" % kind)
		rig.free()

func test_someone_sits_down_all_the_way() -> void:
	var rig := Looks.figure("diver", Color.WHITE, Color.RED, 1.0)
	rig.sitting = true
	for i in 60:
		rig.pose(0.03)
	check(rig.joints.legR.rotation.x > 1.2, "thighs are level")
	check(rig.joints.shinR.rotation.x < -1.0, "and shins hang down")
	check(rig.joints.hips.position.y < 0.8, "hips are on the seat")
	rig.free()

func test_the_fallen_lie_there_for_a_while() -> void:
	var run := _run()
	var enemy := run.spawn("scrapper", Vector3(24.5, 0, 23.5))
	enemy.hurt(9999, run.player)
	check(enemy not in run.bodies, "out of the fight")
	same(run.fallen.size(), 1, "a body is left")
	for i in 60:
		run.step(0.033)
	check(absf(run.fallen[0].rotation.x) + absf(run.fallen[0].rotation.z) + run.fallen[0].tilt > 0.8, "lying down")
	for i in 400:
		run.step(0.033)
	same(run.fallen.size(), 0, "then it is gone")
	run.free()

func test_every_gun_has_a_model_with_moving_parts() -> void:
	same(Data.GUNS.keys(), ["glock", "deagle", "shotgun", "ak47"], "the four guns")
	for id in Data.GUNS:
		var gun := Models.make(id)
		for part in ["slide", "mag", "muzzle", "handR", "handL"]:
			check(gun.find_child(part, true, false) != null, "%s has no %s" % [id, part])
		gun.free()

func test_every_thing_you_can_use_has_a_look() -> void:
	for kind in ["chest", "reactor", "terminal", "valve", "seal", "vault", "bomb", "prisoner", "relay", "bench", "idol", "camera", "chip", "health", "dock"]:
		var one := Looks.item(kind, "")
		check(one.find_children("*", "MeshInstance3D", true, false).size() > 0, "%s is invisible" % kind)
		one.free()
	for id in Data.PETS:
		var one := Looks.item("creature", id)
		check(one.find_children("*", "MeshInstance3D", true, false).size() > 0, "%s is invisible" % id)
		one.free()

func test_the_hands_play_a_whole_reload() -> void:
	var run := _run()
	var hands := Hands.new()
	run.eye.add_child(hands)
	hands.watch(run)
	for id in Data.GUNS:
		run.player.guns = [Gun.new(Data.GUNS[id])] as Array[Gun]
		run.player.controls.fire = true
		for i in 3:
			run.step(0.033)
			hands.move(0.033)
		run.player.controls.fire = false
		run.player.gun().reload()
		var furthest := 0.0
		var rest: Vector3 = hands.parts.handL.position
		for i in 120:
			run.step(0.033)
			hands.move(0.033)
			furthest = maxf(furthest, rest.distance_to(hands.parts.handL.position))
		check(furthest > 0.04, "%s: the left hand reloads" % id)
		check(rest.distance_to(hands.parts.handL.position) < 0.02, "%s: and comes back" % id)
		same(run.player.gun().ammo, run.player.gun().data.magazine, "%s is full" % id)
	run.free()

func test_enemies_have_an_edge_that_comes_back_after_a_hit() -> void:
	var run := _run()
	var enemy := run.spawn("gunner", Vector3(24.5, 0, 23.5))
	var part: MeshInstance3D = enemy.look.meshes[0]
	var edge := part.material_overlay
	check(edge != null, "a bright edge")
	enemy.look.hurt()
	check(part.material_overlay != edge, "a flash when hit")
	for i in 8:
		enemy.look.pose(0.03)
	same(part.material_overlay, edge, "then the edge again")
	run.free()
