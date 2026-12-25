extends "res://tests/suite.gd"
## Figures bend, fall and hold things. Whether they look good is judged from pictures.

func _run() -> Run:
	var save := Save.new("user://test_looks.json")
	save.data = Save.DEFAULTS.duplicate(true)
	var run := Run.new()
	run.manual = true
	run.quiet = true
	run.setup(save, {number = 7, objective = "data", boss = "warden", event = "calm", rivals = [], halls = ["BAZAAR"]})
	tree.root.add_child(run)
	for body in run.bodies.duplicate():
		if body is Enemy:
			run.remove(body)
	return run

func test_every_figure_can_be_made_and_moved() -> void:
	for kind in Data.ENEMIES.keys() + ["diver", "raider", "hero", "turret", "drone"] + Data.BOSSES.keys().map(func(id): return "boss_" + id):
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
	var enemy := run.spawn("scrapper", run.city.spot_in("BAZAAR", Vector3(24.5, 0, 12.5)))
	enemy.hurt(9999, run.player)
	check(enemy not in run.bodies, "out of the fight")
	same(run.fallen.size(), 1, "a body is left")
	for i in 60:
		run.step(0.033)
	check(run.fallen[0].fall.tilt > 0.8, "lying down")
	for i in 400:
		run.step(0.033)
	same(run.fallen.size(), 0, "then it is gone")
	run.free()

func test_every_gun_has_a_model_with_moving_parts() -> void:
	same(Data.GUNS.keys(), ["glock", "deagle", "shotgun", "ak47", "harpoon", "launcher"], "the six guns")
	for id in Data.GUNS:
		var gun := Models.make(id)
		for part in ["slide", "mag", "muzzle", "handR", "handL"]:
			check(gun.find_child(part, true, false) != null, "%s has no %s" % [id, part])
		gun.free()

func test_every_thing_you_can_use_has_a_look() -> void:
	for kind in ["chest", "reactor", "terminal", "valve", "seal", "vault", "bomb", "prisoner", "relay", "bench", "idol", "camera", "chip", "health", "dock", "market", "cradle", "core", "hatch"]:
		var one := Looks.item(kind, "")
		check(one.find_children("*", "MeshInstance3D", true, false).size() > 0, "%s is invisible" % kind)
		one.free()
	for id in Data.PETS:
		var one := Looks.item("creature", id)
		check(one.find_children("*", "MeshInstance3D", true, false).size() > 0, "%s is invisible" % id)
		one.free()

func test_closed_chests_shine_and_open_ones_do_not() -> void:
	for kind in ["chest", "crate"]:
		var one := Looks.item(kind, "")
		var other := Looks.item(kind, "")
		var shine: Shine = one.get_node_or_null("shine")
		check(shine != null, "the %s shines" % kind)
		for i in shine.sheets.size():
			var twin: Shine = other.get_node("shine")
			check(shine.sheets[i].mesh == twin.sheets[i].mesh and shine.sheets[i].material_override == twin.sheets[i].material_override, "all chests share it")
		Looks.burst_open(one, Color.WHITE)
		check(one.get_node_or_null("shine") == null, "an open %s does not" % kind)
		one.free()
		other.free()

func test_the_wheel_of_a_valve_turns_flat() -> void:
	var run := _run()
	var valve := run.add_item("valve", "", "Shut the cooling valve", run.player.place + run.player.facing() * 1.6, 5)
	var wheel: Node3D = valve.look.find_child("wheel", true, false)
	var before := 0.0
	run.player.controls.use = true
	for i in 60:
		run.focus = valve
		run.step(0.05)
		check(wheel.basis.y.normalized().y > 0.999, "it never tips over")
		check(wheel.rotation.y <= before + 0.001, "it only goes the way that shuts it")
		before = wheel.rotation.y
	check(before < -TAU / 2, "it has gone around: %.1f" % before)
	run.player.controls.use = false
	for i in 120:
		run.step(0.05)
	near(wheel.rotation.y, 0.0, "and back when you let go", 0.01)
	near(Looks.wheel_turn(1), Looks.PULLS * Looks.PULL, "all the way")
	run.free()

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
	var enemy := run.spawn("gunner", run.city.spot_in("BAZAAR", Vector3(24.5, 0, 12.5)))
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

func test_everyone_can_die_in_every_way() -> void:
	var run := _run()
	for kind in Rig.WAYS:
		for how in Fall.ways_for(kind):
			var rig := Looks.figure(kind, Color.WHITE, Color.RED, 1.0)
			run.add_child(rig)
			rig.position = run.city.spot_in("BAZAAR", Vector3(24.5, 0, 12.5))
			for i in 10:
				rig.pose(0.03)
			rig.fall = Fall.new(rig, how, Vector3(7, 0, 0))
			var heights := []
			for i in 110:
				check(rig.fall.step(0.04, run.city, -9), "%s is still there" % kind)
			check(rig.fall.tilt > 0.4, "%s %s ends on the ground" % [kind, how])
			near(rig.position.y, run.city.top_under(rig.position + Vector3.UP * 0.4), "%s %s rests on the floor" % [kind, how], 0.05)
			check(not run.city.inside(rig.position + Vector3.UP * 0.5), "%s %s is not in a wall" % [kind, how])
			rig.fall.clear()
			rig.free()
	run.free()

func test_how_you_die_depends_on_what_hit_you() -> void:
	var run := _run()
	var here: Vector3 = run.city.spot_in("BAZAAR", Vector3(24.5, 0, 12.5))
	run.player.place = here
	run.player.position = here
	var kill := func(blow: String) -> Rig:
		var enemy := run.spawn("gunner", here + Vector3(3, 0, 0))
		enemy.blow = blow
		enemy.hurt(enemy.health, run.player)
		return run.fallen[-1]
	same(kill.call("heavy").fall.how, "thrown", "a shotgun throws you")
	same(kill.call("blast").fall.how, "thrown", "so does a blast")
	same(kill.call("head").fall.how, "spin", "a shot in the head turns you around")
	same(kill.call("shock").fall.how, "shock", "electricity shakes you")
	check(kill.call("").fall.how in ["knees", "stagger"], "anything else: to your knees, or a few steps back")
	var thrown: Rig = kill.call("heavy")
	var from := thrown.position
	for i in 40:
		run.step(0.033)
	check(thrown.position.x > from.x + 1.0, "thrown %.1f m, away from the shot" % (thrown.position.x - from.x))
	run.free()

func test_a_boss_dies_slowly() -> void:
	var run := _run()
	run.wake_boss()
	var boss := run.boss
	boss.hurt(99999, run.player)
	check(run.slow > 0, "time slows down")
	var rig: Rig = run.fallen[-1]
	for i in 50:
		run.step(0.033)
	check(rig.fall.tilt < 0.3, "still on its knees after a second and a half")
	for i in 80:
		run.step(0.033)
	check(rig.fall.tilt > 1.4, "then it falls")
	run.free()

func test_you_fall_when_you_die() -> void:
	var run := _run()
	run.step(0.033)
	var from := run.eye.position.y
	run.player.hurt(9999, null)
	check(run.over, "it is over")
	for i in 60:
		run.step(0.033)
	check(run.eye.position.y < from - 1.0, "the eyes are near the floor: %.2f" % (run.eye.position.y - from))
	check(absf(run.eye.rotation.z) > 0.7, "and the world lies on its side")
	run.free()

## Which pieces of a figure can be seen.
func _shown(rig: Rig) -> Array:
	return rig.joints.keys().filter(func(id): return rig.joints[id].visible)

func test_you_wear_what_you_picked() -> void:
	for part in ["helmet", "suit", "back"]:
		check(Data.LOOKS[part].size() >= 4, "%d kinds of %s" % [Data.LOOKS[part].size(), part])
		for id in Data.LOOKS[part]:
			var rig: Rig = Looks.hero(Save.DEFAULTS.look.merged({part: id}, true))
			var worn := _shown(rig).filter(func(name): return name.begins_with(part + "_"))
			check(not worn.is_empty() and worn.all(func(name): return name.begins_with("%s_%s" % [part, id])), "%s %s shows %s" % [part, id, worn])
			rig.free()

func _paint(rig: Rig, joint: String, surface: String) -> Color:
	var piece: MeshInstance3D = rig.joints[joint]
	for i in piece.mesh.get_surface_count():
		if piece.mesh.surface_get_material(i).resource_name == surface:
			return (piece.get_surface_override_material(i) as StandardMaterial3D).albedo_color
	return Color.BLACK

func test_your_colours_are_on_you() -> void:
	var one: Rig = Looks.hero(Save.DEFAULTS.look.merged({colour = "blue"}, true))
	var two: Rig = Looks.hero(Save.DEFAULTS.look.merged({colour = "lime"}, true))
	check(_paint(one, "armR", "tint") != _paint(two, "armR", "tint"), "the suit")
	one.free()
	two.free()
	var run := _run()
	run.save.data.look.colour = "blue"
	var hands := Hands.new()
	run.add_child(hands)
	hands.watch(run)
	hands.move(0.03)
	var sleeve: MeshInstance3D = hands.parts.handR
	var found := false
	for i in sleeve.mesh.get_surface_count():
		if sleeve.mesh.surface_get_material(i).resource_name == "tint":
			var paint: StandardMaterial3D = sleeve.get_surface_override_material(i)
			found = paint.albedo_color.b > paint.albedo_color.r
	check(found, "and your own sleeves")
	run.free()

func test_your_ghost_looks_like_you() -> void:
	var save := Save.new("user://test_looks.json")
	save.data = Save.DEFAULTS.duplicate(true)
	save.data.ghost = ["overwatch"]
	save.data.look.helmet = "octopus"
	var run := Run.new()
	run.manual = true
	run.setup(save, {number = 7, objective = "data", boss = "warden", event = "calm", rivals = [], halls = ["BAZAAR"]})
	tree.root.add_child(run)
	var ghost: Diver = run.bodies.filter(func(b): return b is Diver and b.ghost)[0]
	same(ghost.look.kind, "hero", "the model")
	check(ghost.look.joints.helmet_octopus.visible, "the helmet")
	run.free()

## The power of a number that is a hair below zero is no number at all. The glow makes a white sun out of such a dot.
func test_no_shader_takes_the_power_of_less_than_nothing() -> void:
	var risky := RegEx.create_from_string("\\b(pow|sqrt)\\((?!max\\(|clamp\\(|turn,)[^\\n]*;")
	for folder in ["art", "house", "ui", "run", "core"]:
		for file in DirAccess.get_files_at("res://" + folder):
			if not file.ends_with(".gd"):
				continue
			var code := FileAccess.get_file_as_string("res://%s/%s" % [folder, file])
			for part in code.split("\"\n"):
				var from := part.find("shader_type")
				if from < 0:
					continue
				for hit in risky.search_all(part.substr(from).split("\n}\"")[0]):
					check(false, "%s: %s" % [file, hit.get_string()])

## A hit shows as long on a fast computer as on a slow one, and does not flood the screen when someone large stands close.
func test_the_flash_of_a_hit_is_short_and_soft_close_by() -> void:
	for rate: int in [30, 60, 144]:
		var rig := Looks.figure("scrapper", Color.RED, Color.RED, 1.0)
		rig.hurt()
		var left := 0.0
		while rig.flash > 0 and left < 1:
			rig.pose(1.0 / rate)
			left += 1.0 / rate
		check(left >= 0.059 and left < 0.1, "at %d frames: %.3f s" % [rate, left])
		same(rig.meshes[0].material_overlay, rig.edge, "and then it is as before")
		rig.free()
	same(Paint.flash().distance_fade_mode, BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA, "weaker close by")
