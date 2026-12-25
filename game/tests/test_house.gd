extends "res://tests/suite.gd"

var root: Control

func _house(rooms := []) -> House:
	root = Control.new()
	Engine.get_main_loop().root.add_child(root)
	root.size = Vector2(1280, 720)
	var save := Save.new("user://test_house.json")
	save.data = Save.DEFAULTS.duplicate(true)
	save.data.merge({salvage = 500, rooms = rooms, bosses = ["warden", "static"], pets = ["lamp_squid"], crew = ["breacher"], people = ["moss", "vex"]}, true)
	Game.save = save
	Game.refresh_offers()
	var house := House.new()
	house.manual = true
	Engine.get_main_loop().root.add_child(house)
	house.start(save, root)
	house.step(0.05)
	return house

func _wait(house: House, seconds: float) -> void:
	for i in int(seconds / 0.05):
		house.step(0.05)

func _end(house: House) -> void:
	house.free()
	root.free()

func test_sitting_in_the_chair_shows_you_sitting() -> void:
	var house := _house()
	check(not house.view.me.visible, "you do not see yourself while walking")
	house.use("chair")
	check(house.menu == null, "the menu waits until you sit")
	_wait(house, 1.6)
	check(house.view.me.visible and house.view.me.sitting, "you see your diver sitting")
	check(house.eye.position.distance_to(house.view.me.position) > 1.5, "the camera stands away from the chair")
	_wait(house, 2.0)
	check(house.menu != null, "then the menu opens")
	house.menu.close()
	_wait(house, 2.0)
	check(house.scene == "" and not house.view.me.visible, "you stand up again")
	check(house.eye.position.distance_to(house.place + Vector3.UP * House.EYES) < 0.05, "and look through your own eyes")
	check(house._stands(house.place), "on free floor")
	_end(house)

## How deep a spot is inside a box that is part of the chair. Below zero it is outside.
func _inside(spot: Vector3, middle: Vector3, size: Vector3, tilt: float) -> float:
	var at := (Basis(Vector3.RIGHT, tilt).inverse() * (spot - middle)).abs()
	return minf(size.x / 2 - at.x, minf(size.y / 2 - at.y, size.z / 2 - at.z))

func test_you_sit_on_the_chair_and_not_in_it() -> void:
	var house := _house()
	house.use("chair")
	_wait(house, 4.0)
	var chair: Node3D = house.view.chair.back.get_parent()
	var lowest := {}
	for joint in ["hips", "legR", "legL", "shinR", "shinL", "footR", "footL"]:
		var part: MeshInstance3D = house.view.me.joints[joint]
		lowest[joint] = 9.0
		for i in part.mesh.get_surface_count():
			for corner in part.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				var spot: Vector3 = chair.global_transform.affine_inverse() * (part.global_transform * corner)
				lowest[joint] = minf(lowest[joint], spot.y)
				for each in SEAT:
					var deep := _inside(spot, each[0], each[1], each[2])
					if deep > 0.045:
						problems.append("%s is %.0f cm inside the %s" % [joint, deep * 100, each[3]])
						_end(house)
						return
	near(lowest.legR, 0.60, "thighs rest on the seat", 0.05)
	near(lowest.footR, 0.235, "feet rest on the plate", 0.05)
	_end(house)

## The same boxes as in tools/models/things.py.
const SEAT := [
	[Vector3(0, 0.52, 0.065), Vector3(0.66, 0.16, 0.45), 0.0, "seat"],
	[Vector3(0, 0.418, -0.228), Vector3(0.54, 0.36, 0.10), 0.5, "leg rest"],
	[Vector3(0, 0.20, -0.53), Vector3(0.6, 0.07, 0.34), 0.0, "foot plate"],
]

func test_the_chair_can_be_skipped() -> void:
	var house := _house()
	house.use("chair")
	_wait(house, 0.3)
	house.skip()
	house.step(0.05)
	check(house.menu != null and house.view.me.sitting, "straight to the menu")
	_end(house)

func test_buying_in_the_chair_puts_the_arm_to_work() -> void:
	var house := _house()
	house.use("chair")
	house.skip()
	house.step(0.05)
	for button in house.menu.column.get_children():
		if button is Button and not button.disabled:
			button.pressed.emit()
			break
	same(house.save.data.augmentations.size(), 1, "augmentations bought")
	check(house.menu != null and house.scene == "chair", "you stay in the chair")
	check(house.view.working > 0, "the arm works on you")
	_end(house)

func test_the_board_has_a_card_for_every_breach() -> void:
	var house := _house()
	same(house.view.cards.size(), Game.offers.size(), "cards")
	for i in Game.offers.size():
		var words := ""
		for label in house.view.cards[i].find_children("*", "Label3D", true, false):
			words += label.text + " "
		var offer: Dictionary = Game.offers[i]
		check(words.contains(Data.BOSSES[offer.boss].name.to_upper()), "card %d names the boss: %s" % [i, words])
		check(words.contains(Data.OBJECTIVES[offer.objective].name.to_upper()), "card %d names the objective: %s" % [i, words])
	house.use("board")
	var buttons := house.menu.column.get_children()
	buttons[2].grab_focus()
	same(house.view.picked, 2, "the card you are reading about")
	var before: Vector3 = house.eye.position
	_wait(house, 1.5)
	check(house.eye.position.distance_to(before) > 0.5, "the camera leans in to it")
	_end(house)

func test_outside_is_alive() -> void:
	var house := _house()
	check(house.sea.schools.size() >= 6, "fish")
	check(house.sea.find_children("*", "GPUParticles3D", true, false).size() >= 5, "bubbles")
	for kind in ["submarine", "freighter", "whale"]:
		var before: int = house.sea.passing.size()
		house.sea.send_past(kind)
		same(house.sea.passing.size(), before + 1, "a passing %s" % kind)
	_end(house)

func test_the_clock_runs_though_it_is_always_night() -> void:
	var house := _house()
	var kept := Sea.time
	var power := []
	for part in [0.25, 0.75]:
		Sea.time = Sea.DAY * part
		house.sea.light()
		house.step(0.05)
		power.append(house.sea.sun.light_energy)
		same(house.view.wall_clock.text, Sea.clock_text(), "the clock on the wall")
	near(power[0], power[1], "no sunrise", 0.01)
	Sea.time = kept
	_end(house)

## Every place you can walk to from where you start, a quarter of a metre at a time.
func _walk(house: House) -> Array:
	var from := Vector2i(roundi(house.place.x * 4), roundi(house.place.z * 4))
	var seen := {from: true}
	var next := [from]
	while next:
		var at: Vector2i = next.pop_back()
		for way in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var to: Vector2i = at + way
			if not seen.has(to) and house._stands(Vector3(to.x / 4.0, 0, to.y / 4.0)):
				seen[to] = true
				next.append(to)
	return seen.keys()

func test_you_can_walk_to_everything() -> void:
	for rooms in [[], Data.ROOMS.keys()]:
		var house := _house(rooms)
		check(house._stands(house.place), "you start on free floor")
		var spots := _walk(house)
		check(spots.size() > 500, "room to walk: %d" % spots.size())
		for id in House.STATIONS:
			check(spots.any(func(s): return house._nearest(Vector3(s.x / 4.0, 0, s.y / 4.0)) == id), "%s with %d rooms open" % [id, rooms.size()])
		_end(house)

func test_every_station_opens() -> void:
	for rooms in [[], Data.ROOMS.keys()]:
		var house := _house(rooms)
		for id in House.STATIONS:
			house.use(id)
			house.skip()
			house.step(0.05)
			check(house.menu != null, "%s opens" % id)
			house.menu.close()
			_wait(house, 2.0)
			same(house.scene, "", "%s lets go" % id)
		_end(house)

func test_the_only_water_in_the_house_is_the_basin_of_the_submarine() -> void:
	for rooms in [[], ["crew", "range"]]:
		var house := _house(rooms)
		var seen := 0
		for one in house.view.find_children("*", "MeshInstance3D", true, false):
			if one.mesh is PlaneMesh and one.material_override is ShaderMaterial and one.material_override.shader.code == CityView.WATER_SHADER:
				seen += 1
				var size: Vector2 = one.mesh.size
				check(House.POOL.grow(0.01).encloses(Rect2(Vector2(one.global_position.x, one.global_position.z) - size / 2, size)), "water lies on the floor")
				check(one.global_position.y < 0, "water stands above the floor")
		same(seen, 1, "one sheet of water")
		for label in house.view.find_children("*", "Label3D", true, false):
			check("FLOOD" not in label.text, "a sign says %s" % label.text)
		_end(house)

func _row(house: House, words: String) -> Button:
	for button in house.menu.column.get_children():
		if button is Button and words in button.text:
			return button
	return null

func test_you_make_your_own_diver_at_the_mirror() -> void:
	var house := _house()
	house.use("mirror")
	for part in [["Helmet", "helmet"], ["Suit", "suit"], ["On your back", "back"], ["Colour", "colour"], ["Lights", "light"]]:
		var row := _row(house, part[0])
		check(row != null, "a row for the %s" % part[0])
		if row == null:
			continue
		var before: String = house.save.data.look[part[1]]
		row.pressed.emit()
		check(house.save.data.look[part[1]] != before, "%s changes" % part[0])
		house.menu.column.get_child(row.get_index()).turned.call(-1)
		same(house.save.data.look[part[1]], before, "%s goes back" % part[0])
	house.save.data.look.helmet = "brass"
	house._refresh()
	same(house.view.double.kind, "hero", "that is you")
	check(house.view.double.joints.helmet_brass.visible, "with your helmet on")
	_end(house)

func test_friends_are_hired_at_home() -> void:
	var house := _house()
	house.use("mirror")
	_row(house, "Friends").pressed.emit()
	var row := _row(house, "Juno")
	check(row != null and not row.disabled, "you can hire Juno")
	if row:
		var before: int = house.save.data.salvage
		row.pressed.emit()
		check("juno" in house.save.data.people, "hired")
		check(house.save.data.salvage < before, "for a price")
	house.save.data.salvage = 0
	house._open_menu("friends")
	check(_row(house, "Tally").disabled, "not without money")
	_row(house, "Juno").pressed.emit()
	same(house.save.data.person, "juno", "Juno teaches you")
	_end(house)

func test_the_menu_stays_on_the_row_you_were_on() -> void:
	var house := _house()
	house.use("mirror")
	var row := _row(house, "On your back")
	var at := row.get_index()
	row.grab_focus()
	row.pressed.emit()
	same(house.menu.kept, at, "the same row")
	_end(house)

func test_no_lamp_hangs_in_front_of_a_sign() -> void:
	var house := _house([])
	var signs := house.view.find_children("*", "Label3D", true, false).filter(func(one): return one.get_meta("english", "") in ["DEN", "WORKSHOP", "GUNS", "CREW", "AQUARIUM", "TROPHIES"])
	same(signs.size(), 6, "a sign for every room")
	check(house.view.lanterns.size() >= 4, "lamps hang there")
	for from: Vector3 in [house.eye.position, Vector3(-3.6, 1.7, 0), Vector3(3.6, 1.7, 0), Vector3(0, 1.7, -7)]:
		for label: Label3D in signs:
			for part: float in [-0.9, 0.0, 0.9]:
				var to := label.position + label.basis.x * part
				if (from - to).normalized().dot(label.basis.z) < 0.25:
					continue
				for lamp in house.view.lanterns:
					var near := Geometry3D.get_closest_point_to_segment(lamp.position, from, to)
					var gap := near - lamp.position
					check(Vector2(gap.x, gap.z).length() > 0.4 or absf(gap.y) > 1.2, "a lamp at %s hides %s from %s" % [lamp.position, label.text, from])
	_end(house)
