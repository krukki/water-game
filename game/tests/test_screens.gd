extends "res://tests/suite.gd"

func _screen() -> Control:
	var root := Control.new()
	Engine.get_main_loop().root.add_child(root)
	root.size = Vector2(1280, 720)
	return root

func test_menus_fill_the_screen() -> void:
	var root := _screen()
	var menu := Menu.open(root, "Title", "About", [{text = "One", do = func(): pass}, {text = "Two", slider = [0.0, 1.0, 0.5], do = func(_v): pass}])
	same(menu.size, root.size, "menu size")
	for child in menu.get_children():
		same(child.size, root.size, "%s size" % child.get_class())
	root.free()

func test_a_menu_is_no_taller_than_its_words() -> void:
	var root := _screen()
	var menu := Menu.open(root, "Title", "About", [{text = "Salvage brought home: 136   (200 shared between 2 divers)"}, {text = "Surge 4     10 kills     10:26 inside     Score 795"}, {text = "Go home", do = func(): pass}], "")
	for i in 4:
		await Engine.get_main_loop().process_frame
	var scroll: ScrollContainer = menu.column.get_parent()
	check(scroll.size.y < 160, "three short rows take %d" % scroll.size.y)
	check(menu.column.size.y <= scroll.size.y + 1, "nothing is cut off")
	root.free()

func test_long_messages_break_between_words() -> void:
	for objective in Data.OBJECTIVES.values():
		var words := "%s. %s" % [objective.name, objective.about]
		var lines := Hud.break_lines(words)
		same(" ".join(lines), words, "nothing lost")
		for line in lines:
			check(Menu.the_font().get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x < 530, "runs into the clock: %s" % line)

func test_every_letter_has_a_shape() -> void:
	check(Menu.the_font() != ThemeDB.fallback_font, "uses the game's own font")
	for code in range(33, 127):
		check(Menu.the_font().has_char(code), "missing %s" % char(code))

func test_the_display_fills_the_screen() -> void:
	var root := _screen()
	var run := Run.new()
	run.manual = true
	var save := Save.new("user://test_screens.json")
	save.data = Save.DEFAULTS.duplicate(true)
	run.setup(save, {number = 3, objective = "data", boss = "warden", event = "calm", rivals = []})
	var hud := Hud.new()
	root.add_child(hud)
	hud.watch(run)
	same(hud.size, root.size, "display size")
	root.free()
	run.free()

func test_crew_do_not_stand_in_your_face() -> void:
	for number in range(1, 12):
		var run := Run.new()
		run.manual = true
		var save := Save.new("user://test_screens.json")
		save.data = Save.DEFAULTS.duplicate(true)
		save.data.merge({crew = ["breacher", "stitcher"], team = ["breacher", "stitcher"], augmentations = ["thermal", "steady", "seventh_chip"]}, true)
		run.setup(save, {number = number, objective = "data", boss = "warden", event = "calm", rivals = []})
		for friend in run.crew:
			var gap: Vector3 = friend.place - run.player.place
			check(gap.length() > 0.9, "map %d: %s is %.1f m away" % [number, friend.title, gap.length()])
			check(gap.normalized().dot(run.player.facing()) < 0.5, "map %d: %s blocks the view" % [number, friend.title])
		run.free()

func test_the_helmet_never_fills_with_water() -> void:
	var visor := Visor.new()
	check(not ("level" in visor), "there is no water inside the glass")
	check(not ("uniform float level" in Visor.GLASS), "and none is drawn")
	visor.free()

func test_the_helmet_closes_under_water_and_opens_again() -> void:
	var root := _screen()
	var visor := Visor.new()
	root.add_child(visor)
	for i in 60:
		visor.live(1 / 30.0, 0.1, 0.0)
	near(visor.shut, 0.0, "being hurt does not close it", 0.01)
	for i in 30:
		visor.live(1 / 30.0, 1.0, 9.0, 0.0, true)
	near(visor.shut, 1.0, "closed within a second", 0.01)
	for i in 30:
		visor.live(1 / 30.0, 1.0, 9.0, 0.0, false)
	near(visor.shut, 0.0, "open within a second", 0.01)
	check(visor.drops > 0, "the last drops run off")
	root.free()

func test_the_run_knows_when_your_head_is_under() -> void:
	var run := Run.new()
	run.manual = true
	var save := Save.new("user://test_screens.json")
	save.data = Save.DEFAULTS.duplicate(true)
	run.setup(save, {number = 3, objective = "data", boss = "warden", event = "calm", rivals = []})
	check(not run.under_water(), "the dock is dry")
	run.player.place = Vector3(33.5, City.CANAL, 66.5)
	run.player.position = run.player.place
	for i in 60:
		run.step(1 / 30.0)
	check(run.under_water(), "you walk on the bottom of the pool, with the water over your head")
	near(run.player.place.y, City.CANAL, "on the bottom", 0.05)
	var highest := -9.0
	for i in 90:
		run.player.controls.jump = i % 12 == 0
		run.step(1 / 30.0)
		highest = maxf(highest, run.player.eyes().y)
	check(highest > run.water + 0.2, "swimming up brings you to the air, at %.2f" % highest)
	run.free()

func test_the_glass_cracks_and_mends() -> void:
	var root := _screen()
	var visor := Visor.new()
	root.add_child(visor)
	visor.live(0.03, 1.0, 9.0)
	same(visor.cracks_shown(), 0, "whole glass")
	visor.live(0.03, 0.5, 0.0)
	var some := visor.cracks_shown()
	check(some > 0, "cracked")
	check(visor.flinch > 0.5, "it feels every hit")
	visor.live(0.03, 0.1, 0.0)
	check(visor.cracks_shown() > some, "worse when nearly dead")
	visor.live(0.03, 1.0, 9.0)
	same(visor.cracks_shown(), 0, "mended")
	root.free()

func test_the_middle_of_the_glass_stays_clear() -> void:
	var visor := Visor.new()
	visor.size = Vector2(1600, 900)
	for crack in visor.cracks:
		for point in crack:
			check(Vector2((point.x - 0.5) * 1.6, point.y - 0.5).length() > 0.3, "a crack where you aim: %s" % point)
	visor.free()
