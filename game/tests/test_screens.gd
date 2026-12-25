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
		visor.live(1 / 30.0, 0.0)
	near(visor.shut, 0.0, "being hurt does not close it", 0.01)
	for i in 30:
		visor.live(1 / 30.0, 9.0, true)
	near(visor.shut, 1.0, "closed within a second", 0.01)
	for i in 30:
		visor.live(1 / 30.0, 9.0, false)
	near(visor.shut, 0.0, "open within a second", 0.01)
	check(visor.drops > 0, "the last drops run off")
	root.free()

func test_the_run_knows_when_your_head_is_under() -> void:
	var run := Run.new()
	run.manual = true
	var save := Save.new("user://test_screens.json")
	save.data = Save.DEFAULTS.duplicate(true)
	run.setup(save, {number = 3, objective = "data", boss = "warden", event = "calm", rivals = [], halls = ["THE SINK"]})
	check(not run.under_water(), "the dock is dry")
	run.player.place = run.city.spot_in("THE SINK", Vector3(9.5, City.CANAL, 14.5))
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

func test_the_bowl_cracks_leaks_and_mends() -> void:
	var root := _screen()
	var bowl := Bowl.new()
	bowl.size = Vector2(200, 200)
	root.add_child(bowl)
	var live := func(part: float, steps: int):
		for i in steps:
			bowl.live(1 / 30.0, part)
	live.call(1.0, 30)
	same(bowl.open, 0, "whole glass")
	same(bowl.leaks().size(), 0, "nothing runs out")
	near(Bowl.level(bowl.shown), Bowl.level(1), "full")
	live.call(0.55, 4)
	var some := bowl.open
	check(some > 0, "cracked")
	check(bowl.leaks().size() > 0 and bowl.drops.size() > 0, "water runs out")
	check(bowl.shown > 0.56, "it needs a moment to run out")
	live.call(0.55, 150)
	near(bowl.shown, 0.55, "then it stands where your health is", 0.01)
	check(bowl.leaks().size() > 0, "and the newest crack still drips")
	live.call(0.1, 150)
	check(bowl.open > some, "worse when nearly dead")
	check(bowl.danger() > 0.4, "and the water is red")
	live.call(1.0, 300)
	same(bowl.open, 0, "mended")
	near(bowl.shown, 1.0, "and full again", 0.01)
	same(bowl.danger(), 0.0, "and blue again")
	root.free()

func test_every_amount_of_health_looks_different() -> void:
	var before := 9.0
	for i in range(0, 21):
		check(Bowl.level(i / 20.0) < before - 0.04, "more health, more water")
		before = Bowl.level(i / 20.0)
	for i in Bowl.CRACKS - 1:
		check(Bowl.breaks_at(i) > Bowl.breaks_at(i + 1), "one crack after the other")
	same(Bowl.cracks_at(1), 0, "none")
	same(Bowl.cracks_at(0), Bowl.CRACKS, "all of them")
	var bowl := Bowl.new()
	for crack in bowl.cracks:
		check(crack.at.length() <= 1 and crack.lines.size() >= 2, "on the glass")
		for line in crack.lines:
			for point in line:
				check(point.length() < 1, "the lines too")
	bowl.free()

func test_no_number_tells_your_health() -> void:
	var words := FileAccess.get_file_as_string("res://ui/hud.gd")
	check(not "player.max_health)]" in words and not "HEALTH" in words, "only the bowl does")

func _breach(options := {}) -> Run:
	var run := Run.new()
	run.manual = true
	var save := Save.new("user://test_screens.json")
	save.data = Save.DEFAULTS.duplicate(true)
	save.data.merge(options.get("save", {}), true)
	run.setup(save, {number = 7, objective = options.get("objective", "reactor"), boss = "warden", event = "calm", rivals = []})
	run.quiet = true
	Engine.get_main_loop().root.add_child(run)
	return run

func test_the_display_shows_every_gun_slot() -> void:
	var run := _breach()
	same(Hud.slots(run).map(func(s): return s.state), ["held", "empty", "locked"], "at the start")
	run._take_gun("shotgun")
	same(Hud.slots(run).map(func(s): return s.state), ["full", "held", "locked"], "two guns")
	same(Hud.slots(run)[1].name, Data.GUNS.shotgun.name, "with its name")
	run.save.data.augmentations = ["third_gun"]
	run.refresh_build()
	same(Hud.slots(run).map(func(s): return s.state), ["full", "held", "empty"], "with the Third Arm")
	run.free()

func test_the_run_lists_what_to_do_and_where() -> void:
	var run := _breach()
	var list := run.goals()
	same(list.size(), 3, "two valves and the charge")
	same(list.map(func(g): return g.ready), [true, true, false], "the charge comes after the valves")
	for goal in list:
		check(goal.words != "" and goal.short != "" and goal.room != "", "says what and where: %s" % goal)
	for item in run.items.duplicate():
		if item.kind == "valve":
			run._finish_item(item, run.player)
	same(run.goals().map(func(g): return g.ready), [true], "now the charge")
	run._finish_item(run.items.filter(func(i): return i.kind == "reactor")[0], run.player)
	same(run.goals()[0].short, "HOLD", "hold the place")
	run.guard_left = 0
	run.wake_boss()
	same(run.goals()[0].short, run.boss.title.to_upper(), "beat the boss")
	run.complete()
	run.remove(run.boss)
	same(run.goals()[0].short, "SUBMARINE", "and leave")
	run.free()

func test_goals_start_as_a_list_and_fly_to_their_places() -> void:
	var run := _breach()
	var goals := Goals.new()
	goals.step(0.01, run.goals())
	same(goals.entries.size(), 3, "all in the list")
	check(goals.listing(), "the list shows")
	for each in goals.entries:
		same(goals.flown(each), 0.0, "no sign on the map yet")
	var before := 0.0
	var flew := false
	for i in 80:
		goals.step(0.1, run.goals())
		var part: float = goals.flown(goals.entries[0])
		check(part >= before, "never flies back")
		flew = flew or (part > 0 and part < 1)
		before = part
	check(flew, "seen on the way")
	for each in goals.entries:
		same(goals.flown(each), 1.0, "every sign is in its place")
	check(not goals.listing(), "the list is gone")
	# One done: it gets a tick. Then something new: only that is announced.
	run._finish_item(run.items.filter(func(i): return i.kind == "valve")[0], run.player)
	goals.step(0.1, run.goals())
	same(goals.entries.filter(func(e): return e.done).size(), 1, "ticked off")
	for i in 60:
		goals.step(0.1, run.goals())
	same(goals.entries.size(), 2, "and then it goes away")
	check(not goals.listing(), "nothing new to show")
	run.done = true
	goals.step(0.1, run.goals())
	check(goals.listing(), "the way back is announced")
	run.free()

func test_everything_you_can_pick_up_has_its_own_picture() -> void:
	var seen := {}
	for pair in [["chip", Data.CHIPS], ["black", Data.BLACK], ["deal", Data.DEALS], ["power", Data.POWERS], ["gun", Data.GUNS]]:
		for id in pair[1]:
			var facts := Card.facts(pair[0], id)
			check(facts.name != "" and facts.about != "", "%s says what it does" % id)
			var picture: Array = facts.picture
			check(picture.size() >= 7 and picture.all(func(row): return row.length() == picture[0].length()), "%s has a straight picture" % id)
			check("\n".join(picture).count("#") > 14, "%s has a picture with something on it" % id)
			check(not seen.has("\n".join(picture)), "%s looks like %s" % [id, seen.get("\n".join(picture), "")])
			seen["\n".join(picture)] = id

func test_a_box_over_a_thing_says_what_it_does() -> void:
	var root := _screen()
	var run := _breach()
	var hud := Hud.new()
	root.add_child(hud)
	hud.watch(run)
	hud.card.step(0.1)
	check(hud.card.boxes.is_empty(), "nothing at first")
	var ahead := Vector3.ZERO
	for i in 16:
		run.player.yaw = i * TAU / 16
		ahead = run.city.walk(run.player.place, run.player.facing() * 2)
		if ahead.distance_to(run.player.place) > 1.8:
			break
	var chip := run.drop("chip", "ricochet", ahead)
	for i in 20:
		run.step(0.03)
		hud.card.step(0.03)
	same(hud.card.boxes.size(), 1, "one box")
	if hud.card.boxes:
		var there: Dictionary = hud.card.boxes[0]
		same(there.item, chip, "over the chip")
		check(there.part > 0.9, "open, because you can take it")
		check(there.box.size.x < root.size.x * 0.3, "not a big card any more: %s" % there.box.size)
		check(Rect2(Vector2.ZERO, root.size).encloses(there.box), "on the screen: %s" % there.box)
	run._finish_item(chip, run.player)
	hud.card.step(0.1)
	check(hud.card.boxes.is_empty(), "gone with the chip")
	same(hud.card.entry.get("id"), "ricochet", "it is shown at the side")
	run.take_chip("contagion")
	for i in 18:
		hud.card.step(0.1)
	same(hud.card.entry.get("id"), "contagion", "the next one waits its turn, but not for long")
	for i in 60:
		hud.card.step(0.1)
	check(hud.card.entry.is_empty(), "and it goes away by itself")
	run.take_chip("contagion")
	same(hud.owned(), [["chip", "ricochet", 1], ["chip", "contagion", 2]], "the list of what you own")
	root.free()
	run.free()

func test_what_you_took_turns_like_a_coin_and_stays_out_of_the_way() -> void:
	var root := _screen()
	var run := _breach()
	var hud := Hud.new()
	root.add_child(hud)
	hud.watch(run)
	run.take_chip("ricochet")
	var faces := []
	for i in 40:
		hud.card.step(0.05)
		faces.append(hud.card.face())
	check(faces.max() > 0.95 and faces.min() < -0.5, "it shows both sides: %.2f to %.2f" % [faces.min(), faces.max()])
	var box := hud.card.box()
	check(box.position.x > root.size.x * 0.6, "at the side: %s" % box)
	for kind in [["chip", Data.CHIPS], ["black", Data.BLACK], ["deal", Data.DEALS], ["power", Data.POWERS], ["gun", Data.GUNS]]:
		for id in kind[1]:
			var lines := hud.card.lines(Card.facts(kind[0], id).about)
			check(lines.size() <= 4, "%s fits: %s" % [id, lines])
	root.free()
	run.free()


func test_hits_show_where_they_came_from() -> void:
	var run := _breach()
	var from := run.player.position + Vector3(4, 0, 0)
	run.fx.wound(from, 0.1)
	run.fx.wound(from + Vector3(0.5, 0, 0), 0.1)
	run.fx.wound(from + Vector3(0, 0, 9), 0.1)
	same(run.fx.wounds.size(), 2, "two hits from one side are one bow")
	check(run.fx.wounds[0].much > 0.15, "and it grows")
	for i in 70:
		run.fx.step(1 / 60.0, [] as Array[Dictionary])
	check(run.fx.wounds.is_empty(), "they fade")
	run.queue_free()

func test_equal_goals_share_a_line() -> void:
	var run := _breach({objective = "data"})
	var hud := Hud.new()
	run.add_child(hud)
	hud.watch(run)
	for i in 600:
		hud.goals.step(1 / 60.0, run.goals())
	var lines := hud._tasks()
	var words := {}
	for each in lines:
		check(each.words not in words, "each line only once: " + str(each.words))
		words[each.words] = true
	check(lines.any(func(one): return one.all.size() == 3), "all three pieces of data on one line")
	run.queue_free()

func test_the_crosshair_knows_whom_you_aim_at() -> void:
	var run := _breach()
	var hud := Hud.new()
	run.add_child(hud)
	hud.watch(run)
	for body in run.bodies.duplicate():
		if body != run.player:
			run.remove(body)
	same(hud._under_aim(), null, "nobody")
	for node in run.city.count():
		var at := run.city.node_position(node)
		if at.distance_to(run.player.place) < 9 and at.distance_to(run.player.place) > 3 and absf(at.y - run.player.place.y) < 0.2 and run.city.sees(run.player.eyes(), at + Vector3.UP * 1.1):
			var foe := run.spawn("scrapper", run.city.nodes[node])
			run.player.look_at_point(foe.chest())
			same(hud._under_aim(), foe, "that one")
			break
	run.queue_free()

## The sign of a boss would hide the head that you aim at.
func test_a_boss_in_front_of_you_has_no_sign() -> void:
	var run := _breach()
	var hud := Hud.new()
	run.add_child(hud)
	hud.watch(run)
	run.wake_boss()
	run.boss.awake = true
	var goal := {key = "boss " + run.boss.id}
	for node in run.city.count():
		var at := run.city.node_position(node)
		if at.distance_to(run.player.place) < 12 and at.distance_to(run.player.place) > 5 and absf(at.y - run.player.place.y) < 0.2:
			run.boss.place = at
			run.boss.position = at
			if run.city.sees(run.player.eyes(), run.boss.chest()):
				break
	run.player.look_at_point(run.boss.chest())
	run.eye.global_transform = Transform3D(Basis(), run.player.eyes()).looking_at(run.boss.chest())
	check(hud._fought(goal), "none while you see the boss")
	check(not hud._fought({key = "boss nobody"}), "others keep theirs")
	run.eye.rotate_y(PI)
	check(not hud._fought(goal), "it is back when you turn away")
	run.queue_free()

## A menu at the side stays inside its half, with some air around it, in both languages.
func test_menus_at_the_side_stay_in_their_half() -> void:
	var before := Lang.now
	for lang in ["en", "pt"]:
		Lang.now = lang
		var on := Control.new()
		tree.root.add_child(on)
		on.size = Vector2(1280, 720)
		var menu := Menu.open(on, "Breach board", "", [{text = "Dive deeper on another day", note = "The submarine waits at the dock. You can close the game.", do = func(): pass}])
		menu.to_the_left()
		await tree.process_frame
		await tree.process_frame
		var panel: Control = menu.get_child(1).get_child(0)
		var box := panel.get_global_rect()
		check(box.position.x >= 15 and box.end.x <= on.size.x / 2 - 10, "%s: the panel is at %s" % [lang, box])
		on.queue_free()
	Lang.now = before

func test_a_slider_says_its_number() -> void:
	var root := Control.new()
	tree.root.add_child(root)
	var got := [0.0]
	var menu := Menu.open(root, "Title", "", [{text = "Volume", slider = [0.0, 1.0, 0.8], do = func(v): got[0] = v}, {text = "Field of view", slider = [60.0, 110.0, 85.0, 1.0], do = func(v): got[0] = v}])
	var sliders := menu.find_children("*", "HSlider", true, false)
	var says := func(slider: Node) -> String: return (slider.get_parent().get_child(-1) as Label).text
	same(says.call(sliders[0]), "80%", "a part of a hundred")
	same(says.call(sliders[1]), "85", "or the number itself")
	(sliders[1] as HSlider).value = 91
	same(says.call(sliders[1]), "91", "it follows")
	same(got[0], 91.0, "and the setting too")
	(sliders[0] as HSlider).value = 1.0
	same(got[0], 1.0, "a hundred can be reached again")
	root.free()
