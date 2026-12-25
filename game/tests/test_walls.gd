extends "res://tests/suite.gd"
## What you see is what stops you, and nothing stands inside a wall.

func _run(number: int, halls := []) -> Run:
	var save := Save.new("user://test_walls_%d.json" % number)
	save.data = Save.DEFAULTS.duplicate(true)
	var run := Run.new()
	run.manual = true
	run.quiet = true
	run.setup(save, {number = number, objective = ["data", "reactor", "hunt", "heist"][number % 4], boss = "warden", event = "calm", rivals = [], halls = halls})
	tree.root.add_child(run)
	return run

## A place in the tiles its hall was drawn in, to find it back.
func _where(city: City, at: Vector3) -> String:
	var hall := city.halls[city.hall_at(at)]
	var from := at - Vector3(hall.plot.origin.x, 0, hall.plot.origin.y)
	var ax: Vector2i = hall.plot.ax
	var az: Vector2i = hall.plot.az
	return "%s %s" % [hall.name, Vector3(from.x * ax.x + from.z * ax.y, from.y, from.x * az.x + from.z * az.y).snappedf(0.1)]

## Markets 4 to 8 were laid more than once, because a joint turned out too short for its stairs.
func test_nothing_stays_of_a_market_that_was_thrown_away() -> void:
	for number in range(4, 9):
		var city := City.new(number)
		var loose := city.beams.filter(func(each): return not city.shells.any(func(shell): return shell.has("half") and City.within(shell, (each[0] + each[1]) / 2) > -0.1))
		check(loose.is_empty(), "market %d: %d of %d beams belong to no room" % [number, loose.size(), city.beams.size()])

func test_the_sizes_of_things_are_those_of_their_models() -> void:
	for name: String in Things.SIZE:
		var one := Models.make(name)
		var box := AABB()
		var found := _corners(one)
		box.position = found[0]
		for each in found:
			box = box.expand(each)
		one.free()
		var size: Array = Things.SIZE[name]
		for pair in [[box.position.x, size[0]], [box.end.x, size[1]], [box.position.z, size[2]], [box.end.z, size[3]], [box.end.y, size[4]]]:
			near(pair[1], pair[0], name + " is as big as it looks", 0.04)

func _corners(node: Node, up := Transform3D.IDENTITY, found := PackedVector3Array()) -> PackedVector3Array:
	if node is Node3D:
		up = up * node.transform
	# Light may reach into a wall.
	if node is Shine:
		return found
	if node is MeshInstance3D:
		for i in node.mesh.get_surface_count():
			for each in node.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				found.append(up * each)
	for each in node.get_children():
		found = _corners(each, up, found)
	return found

## How much of something is in a wall or out in the sea. What rests on the floor may touch it.
func _lost(city: City, at: Vector3, turn: int, corners: PackedVector3Array, things_too: bool) -> float:
	var lost := 0
	for corner in corners:
		var place := at + corner.rotated(Vector3.UP, turn * PI / 2)
		if place.y < at.y + 0.1:
			continue
		if city.depth(place) < -0.01:
			lost += 1
			continue
		# Two centimetres of paint are no wall.
		place -= Vector3(signf(place.x - at.x), 0, signf(place.z - at.z)) * 0.02
		var tile := city._tile(place.x, place.z)
		for i in range(0, city.solid[tile].size(), 4):
			var top := city.solid[tile][i + 1] - absf(city.solid[tile][i + 2] + city.solid[tile][i + 3]) / 2
			if place.y > city.solid[tile][i] + 0.03 and place.y < top - 0.03 and (things_too or city.style[tile][i / 4] != City.look("hidden")):
				lost += 1
				break
	return float(lost) / corners.size()

func test_no_thing_stands_in_a_wall() -> void:
	var corners := {}
	for number in range(400, 408):
		var city := City.new(number)
		# A few find no room beside a tunnel, but no more than that.
		check(city.props.size() > city.wanted_things * 0.95, "market %d: only %d of %d things found room" % [number, city.props.size(), city.wanted_things])
		for prop in city.props:
			if not corners.has(prop[0]):
				var one := Models.make(prop[0])
				corners[prop[0]] = _corners(one)
				one.free()
			var lost := _lost(city, prop[1], prop[2], corners[prop[0]], false)
			check(lost == 0, "market %d: %.1f%% of a %s in a wall, %s" % [number, lost * 100, prop[0], _where(city, prop[1])])

## Every place of every chest, for both kinds of chest.
func test_no_place_of_a_chest_is_in_a_wall() -> void:
	var corners := {}
	for name in ["chest", "gun_chest"]:
		var one := Models.make(name)
		corners[name] = _corners(one)
		one.free()
	for number in range(400, 408):
		var city := City.new(number)
		var places := []
		for hall in city.halls:
			for five in hall.plot.chests:
				places.append_array(Array(five))
		for five in city.tunnel_chests:
			places.append_array(Array(five))
		check(places.size() > 60, "only %d places" % places.size())
		for place: Vector3 in places:
			for name: String in corners:
				var there := city.tuck(name, city._settle(place))
				var lost := _lost(city, there[0], there[1], corners[name], true)
				check(lost == 0, "market %d: %.1f%% of a %s in something, %s" % [number, lost * 100, name, _where(city, place)])
				check(there[0].distance_to(place) < 3, "a chest far from its place: %s" % _where(city, place))

## The same for all that a diver can use, where it really stands.
func test_nothing_to_use_stands_in_a_wall() -> void:
	for number in range(400, 406):
		var run := _run(number)
		for item in run.items:
			if item.kind in ["lift", "dock", "camera"]:
				continue
			# The machine around a can is part of the furniture, which has a test of its own.
			var lost := 0.0 if item.kind == "snack" else _lost(run.city, item.position, 0, _corners(item.look, Transform3D(item.basis)), true)
			check(lost == 0, "market %d: %.1f%% of a %s in something, %s" % [number, lost * 100, item.kind, _where(run.city, item.position)])
			check(run.city.nodes[run.city.node_at(item.position)].distance_to(item.position) < 2.4, "nobody can get to a %s, %s" % [item.kind, _where(run.city, item.position)])
		run.free()

## An aim whose tile was taken by a plant once stood at 0, 0, 0, where nobody could come.
func test_every_place_that_a_hall_asks_for_can_be_walked_to() -> void:
	for number in range(400, 412):
		var city := City.new(number)
		for hall in city.halls:
			var plot: Plot = hall.plot
			for place: Vector3 in Array(plot.goals) + Array(plot.bench) + Array(plot.creatures) + ([plot.boss] if hall.arena else []):
				var there := city._settle(place)
				check(there != Vector3.ZERO and absf(there.y - place.y) < 0.1, "market %d: nobody can get to %s" % [number, _where(city, place)])
		for kind in ["main", "bench", "boss", "chest", "idol", "extra"]:
			check(Vector3.ZERO not in city.spots[kind], "market %d: a %s is out in the sea" % [number, kind])

# --- Everything that is drawn becomes a shape for the physics of the engine, and a diver walks against it.

func _shapes(run: Run) -> Array:
	var view := CityView.new()
	view.build(run)
	run.add_child(view)
	var bodies := []
	var moving := view.swimmers.map(func(each): return each.node) + view.mascots + view.lifts
	for one: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false):
		var top: Node = one
		while top.get_parent() != view:
			top = top.get_parent()
		if top is Sea or top == view.water or top in moving or one.mesh == null:
			continue
		var paint := one.material_override if one.material_override else one.get_active_material(0)
		var picture := ""
		if paint is StandardMaterial3D and paint.albedo_texture:
			picture = paint.albedo_texture.resource_path.get_file()
		var shape := one.mesh.create_trimesh_shape()
		# Cloth, cables, lanterns, leaves and lines of light may touch you.
		if top.position != Vector3.ZERO and run.city.props.any(func(p): return p[0] == "planter" and p[1].is_equal_approx(top.position)):
			continue
		if shape == null or picture in ["cloth.png", "rubber.png"] or (paint is StandardMaterial3D and paint.emission_enabled and paint.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and picture == ""):
			continue
		shape.backface_collision = true
		var holds := CollisionShape3D.new()
		holds.shape = shape
		var body := StaticBody3D.new()
		body.add_child(holds)
		body.set_meta("hull", top == view.capsules and (one.mesh is CapsuleMesh or one.mesh is BoxMesh))
		body.set_meta("name", "%s of %s" % [picture if picture else "something", "the capsules" if top == view.capsules else ("the walls" if top == one else run.city.props.filter(func(p): return p[1].is_equal_approx(top.position)).map(func(p): return p[0]))])
		tree.root.add_child(body)
		body.global_transform = one.global_transform
		bodies.append(body)
	return bodies

## What is drawn between two places, or nothing.
func _drawn(run: Run, from: Vector3, to: Vector3) -> Dictionary:
	var ask := PhysicsRayQueryParameters3D.create(from, to)
	ask.hit_back_faces = true
	for i in 6:
		var hit := tree.root.world_3d.direct_space_state.intersect_ray(ask)
		if hit.is_empty():
			return {}
		# A hull is not drawn where another one opens into it. Floors do not count: you step on them.
		if absf(hit.normal.y) > 0.6 or (hit.collider.get_meta("hull") and run.city.shells.any(func(shell): return City.within(shell, hit.position) > 0.012)):
			ask.exclude = ask.exclude + [hit.rid]
			continue
		return hit
	return {}

func _walk_against(number: int) -> void:
	var run := _run(number)
	var bodies := _shapes(run)
	await tree.physics_frame
	await tree.physics_frame
	var city := run.city
	var diver := run.player
	var found := {}
	var all := 0
	for node in city.count():
		if city.home[node] < 0 or node % 3 != number % 3:
			continue
		for w in 8:
			var way := Vector3.RIGHT.rotated(Vector3.UP, w * PI / 4)
			diver.place = city.nodes[node]
			for step in 12:
				if not diver._fits(diver.place.x + way.x * 0.12, diver.place.z + way.z * 0.12):
					break
				diver.place += way * 0.12
				var floor := diver._floor(diver.place.x, diver.place.z, diver.place.y)
				if floor < diver.place.y - 0.6:
					break
				diver.place.y = floor
			all += 1
			for high in [0.8, 1.2, 1.6]:
				var hit := _drawn(run, city.nodes[node] + Vector3.UP * high, diver.place + Vector3.UP * high)
				if hit:
					var what: String = hit.collider.get_meta("name")
					found[what] = found.get(what, []) + [_where(city, hit.position)]
					break
	check(all > 4000, "only %d walks" % all)
	for what in found:
		check(false, "market %d: you walk through %s %d times, like at %s" % [number, what, found[what].size(), found[what].slice(0, 3)])
	for body in bodies:
		body.free()
	run.free()

func test_you_cannot_walk_through_what_you_see() -> void:
	await _walk_against(401)

func test_you_cannot_walk_through_what_you_see_elsewhere() -> void:
	await _walk_against(404)

## Runs, jumps, slides and crouches in any direction, and never ends up in a wall or in the sea.
func test_no_jump_or_slide_gets_you_into_a_wall() -> void:
	for number in [401, 404, 406]:
		var run := _run(number)
		var city := run.city
		var diver := run.player
		var luck := RandomNumberGenerator.new()
		luck.seed = number
		for go in 260:
			var node := luck.randi() % city.count()
			if city.home[node] < 0:
				continue
			diver.place = city.nodes[node]
			diver.fall_speed = 0
			diver.slide = Vector3.ZERO
			diver.push = Vector3.ZERO
			diver.low = 0
			diver.tall = Player.TALL
			diver.yaw = luck.randf() * TAU
			diver.controls.move = Vector2(0, 1)
			for step in 200:
				if step % 40 == 0:
					diver.yaw += luck.randf_range(-0.9, 0.9)
				diver.controls.jump = luck.randf() < 0.04
				diver.controls.dash = luck.randf() < 0.01
				diver.controls.crouch = step % 130 > 100
				diver.dash_wait -= 0.02
				diver._duck(0.02)
				diver._walk(0.02)
				if not diver._clear(diver.place.x, diver.place.z, diver.place.y, diver.tall):
					check(false, "market %d: stuck in something at %s, %.2f tall" % [number, _where(city, diver.place), diver.tall])
					break
		run.free()
