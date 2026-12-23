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

func test_days_go_by() -> void:
	var house := _house()
	var kept := Sea.time
	var power := []
	for part in [0.25, 0.75]:
		Sea.time = Sea.DAY * part
		house.sea.light()
		house.step(0.05)
		power.append(house.sea.sun.light_energy)
		same(house.view.wall_clock.text, Sea.clock_text(), "the clock on the wall")
	check(power[0] > power[1] * 3, "noon %.1f is much brighter than midnight %.1f" % power)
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
