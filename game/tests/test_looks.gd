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
	check(rig.joints.shinR.rotation.x < -0.9, "and shins hang down")
	check(rig.joints.hips.position.y < 0.8, "hips are on the seat")
	rig.free()

func test_the_fallen_lie_there_for_a_while() -> void:
	var run := _run()
	var enemy := run.spawn("scrapper", Vector3(44.5, 0, 40.5))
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
	var enemy := run.spawn("gunner", Vector3(44.5, 0, 40.5))
	var part: MeshInstance3D = enemy.look.meshes[0]
	var edge := part.material_overlay
	check(edge != null, "a bright edge")
	enemy.look.hurt()
	check(part.material_overlay != edge, "a flash when hit")
	for i in 8:
		enemy.look.pose(0.03)
	same(part.material_overlay, edge, "then the edge again")
	run.free()

## Every triangle of one surface of a model, as three corners seen from the part it belongs to.
func _faces(model: String, part: String, surface: String) -> Array:
	var whole: Node = load("res://art/models/%s.glb" % model).instantiate()
	var piece: MeshInstance3D = whole.find_child(part, true, false)
	var found := []
	for i in piece.mesh.get_surface_count():
		if piece.mesh.surface_get_material(i).resource_name == surface:
			var arrays := piece.mesh.surface_get_arrays(i)
			var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for k in range(0, order.size(), 3):
				found.append([arrays[Mesh.ARRAY_VERTEX][order[k]], arrays[Mesh.ARRAY_VERTEX][order[k + 1]], arrays[Mesh.ARRAY_VERTEX][order[k + 2]]])
	whole.free()
	return found

func test_nothing_shows_through_the_visor() -> void:
	check(_faces("diver", "head", "glass").size() > 20, "there is glass")
	for face in _faces("diver", "head", "plate"):
		var middle: Vector3 = (face[0] + face[1] + face[2]) / 3
		if middle.z < -0.09 and Vector2(middle.x, middle.y - 0.18).length() < 0.095:
			check(false, "the skull lies in front of or inside the glass at %s" % middle)
			return

func test_the_windows_of_the_submarine_lie_on_its_hull() -> void:
	var seen := 0
	for face in _faces("submarine", "body", "lit"):
		for spot: Vector3 in face:
			if spot.y > -0.6:
				seen += 1
				if pow(spot.x / 1.4, 2) + pow(spot.y / 1.33, 2) + pow(spot.z / 3.5, 2) < 0.985:
					check(false, "a window is buried in the hull at %s" % spot)
					return
				for hoop in [-1.6, -0.5, 0.6, 1.7]:
					if absf(spot.z - hoop) < 0.06:
						check(false, "a hoop runs across a window at %s" % spot)
						return
	check(seen > 60, "there are windows: %d" % seen)
