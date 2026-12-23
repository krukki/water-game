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

func test_the_helmet_fills_with_water_as_you_are_hurt() -> void:
	var root := _screen()
	var visor := Visor.new()
	root.add_child(visor)
	var high := []
	for part in [1.0, 0.6, 0.15]:
		for i in 120:
			visor.live(1 / 30.0, part, 9.0)
		high.append(visor.level)
	near(high[0], 0.0, "dry at full health", 0.01)
	check(high[2] > high[1] + 0.05 and high[1] > 0.05, "the water rises: %s" % str(high))
	check(high[2] < 0.4, "but you can still see: %.2f" % high[2])
	for i in 120:
		visor.live(1 / 30.0, 1.0, 9.0)
	near(visor.level, 0.0, "healing pumps it out", 0.01)
	root.free()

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
