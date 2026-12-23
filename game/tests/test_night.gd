extends "res://tests/suite.gd"
## It is always night. Neon gives the light, and whoever wants to kill you stands out of the dark.

func _run(number := 7) -> Run:
	var save := Save.new("user://test_night.json")
	save.data = Save.DEFAULTS.duplicate(true)
	var run := Run.new()
	run.manual = true
	run.setup(save, {number = number, objective = "data", boss = "warden", event = "calm", rivals = [], halls = ["BAZAAR"]})
	tree.root.add_child(run)
	return run

func _all(from: Node, found := []) -> Array:
	found.append(from)
	for each in from.get_children():
		_all(each, found)
	return found

func test_the_market_is_dark_and_lit_by_its_signs() -> void:
	var run := _run()
	var view := CityView.new()
	view.build(run)
	run.add_child(view)
	for each in _all(view):
		if each is DirectionalLight3D and each.light_cull_mask != Night.PEOPLE:
			check(each.light_energy <= 0.2, "no sun at night: %.2f" % each.light_energy)
	check(view.environment.ambient_light_energy <= 0.4, "the street is dark: %.2f" % view.environment.ambient_light_energy)
	check(view.environment.glow_enabled, "neon glows")
	check(view.signs.size() >= run.city.rooms.size(), "a sign for every shop")
	for sign in view.signs:
		check(view.lamps.any(func(l): return l.position.distance_to(sign.at) < 2.0 and l.light_color.is_equal_approx(sign.colour)), "the sign at %s lights the street" % sign.at)
	run.free()

func test_enemies_have_a_light_of_their_own() -> void:
	var run := _run()
	var view := CityView.new()
	view.build(run)
	run.add_child(view)
	var own := _all(run).filter(func(n): return n is DirectionalLight3D and n.light_cull_mask == Night.PEOPLE)
	same(own.size(), 1, "one light only for people")
	var enemy := run.spawn("scrapper", run.city.spot_in("BAZAAR", Vector3(24.5, 0, 12.5)))
	for part in enemy.look.meshes:
		check(part.layers & Night.PEOPLE, "an enemy is lit by it")
	for each in _all(view):
		if each is MeshInstance3D and each.layers & Night.PEOPLE:
			check(false, "scenery must stay dark: %s" % each)
			break
	run.free()

func test_the_sea_never_sees_the_sun() -> void:
	var kept := Sea.time
	var sea := Sea.new()
	tree.root.add_child(sea)
	sea.start({})
	for part in [0.0, 0.25, 0.5, 0.75]:
		Sea.time = Sea.DAY * part
		sea.light()
		check(sea.sun.light_energy < 0.6, "night at %.2f: %.2f" % [part, sea.sun.light_energy])
		check(sea.environment.background_color.get_luminance() < 0.05, "black water")
	Sea.time = kept
	sea.free()

func test_pictures_are_small_with_few_colours() -> void:
	for file in DirAccess.get_files_at("res://art/textures"):
		if not file.ends_with(".png") or file.begins_with("ui_"):
			continue
		var image := Paint.picture(file.get_basename()).get_image()
		check(image.get_width() <= 32 and image.get_height() <= 32, "%s is %d wide" % [file, image.get_width()])
		var seen := {}
		for y in image.get_height():
			for x in image.get_width():
				seen[image.get_pixel(x, y).to_html()] = true
		check(seen.size() <= 8, "%s has %d colours" % [file, seen.size()])

func test_the_fish_of_the_sea_stay_out_of_the_halls_and_tunnels() -> void:
	for number in [7, 41, 52]:
		var run := _run(number)
		var view := CityView.new()
		view.build(run)
		run.add_child(view)
		var sea := view.sea
		check(sea.schools.size() > 8, "there are fish to look at")
		var inside := 0
		for school in sea.schools:
			for i in school.offsets.size():
				for step in 48:
					var at := sea.fish_at(school, i, step * TAU / 48).origin
					if run.city.shells.any(func(shell): return City.within(shell, at) > -0.3):
						inside += 1
		same(inside, 0, "fish inside in market %d" % number)
		run.free()
