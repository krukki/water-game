extends "res://tests/suite.gd"
## The whole way that a person takes: title, home, a market, death, home again, a market, out alive, deeper, another day.
## Everything is pressed as a person presses it, by the words on the buttons.

const FILE := "user://test_flow.json"
var main: Node

func _start(fresh := true) -> void:
	if fresh:
		for end in ["", ".bak", ".tmp", ".broken"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE + end))
	Game.save = Save.new(FILE)
	Game.offers = []
	Lang.use("en")
	Game.save.data.settings.language = "en"
	Game.save.data.taught = 1
	main = load("res://main.tscn").instantiate()
	tree.root.add_child(main)
	tree.auto_accept_quit = true
	await _frames(3)

func _end() -> void:
	tree.paused = false
	main.stage = ""
	main.queue_free()
	await _frames(2)

func _frames(many: int) -> void:
	for i in many:
		await tree.process_frame

func _until(what: Callable, seconds := 12.0) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000
	while Time.get_ticks_msec() < end:
		if what.call():
			return true
		await tree.process_frame
	return false

func _menu() -> Menu:
	var menu: Menu = main.world.menu if main.world is House and main.world.menu else main.menu
	return menu if menu and is_instance_valid(menu) and not menu.is_queued_for_deletion() else null

## Every button that can be pressed now.
func _buttons() -> Array:
	return _menu().find_children("*", "Button", true, false).filter(func(one): return not one.disabled) if _menu() else []

func _press(words: String) -> void:
	for button: Button in _buttons():
		if button.text.begins_with(words):
			button.pressed.emit()
			await _frames(3)
			return
	check(false, "no button '%s' in stage %s, only %s" % [words, main.stage, _buttons().map(func(one): return one.text.get_slice("\n", 0))])

func _escape() -> void:
	for down in [true, false]:
		var event := InputEventAction.new()
		event.action = "ui_cancel"
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(2)

func _open_menus() -> int:
	return main.root.get_children().filter(func(one): return one is Menu and not one.is_queued_for_deletion()).size()

func _go_out() -> void:
	main.world.leave.emit(Game.offers[0])
	await _frames(3)
	same(main.stage, "ride", "on the way")
	same(main.curtain.modulate.a, 0.0, "you see the ride")
	main.ride_left = 0.0
	# Building the market takes a moment, and nobody should look at a picture that stands still.
	var dark := [0.0]
	check(await _until(func():
		if main.stage == "ride":
			dark[0] = main.curtain.modulate.a
		return main.stage == "breach"), "in the market")
	same(dark[0], 1.0, "it is dark while the market is built")
	check(await _until(func(): return main.curtain.modulate.a == 0), "and then it is light again")

func test_from_the_title_to_death_and_home_again() -> void:
	await _start()
	same(main.stage, "title", "it starts with the title")
	for each in ["How to play", "Settings"]:
		await _press(each)
		same(_open_menus(), 1, "one menu at a time: " + each)
		await _escape()
		check(_menu() != null and _menu().heading.text == "WATER GAME", "back at the title from " + each)
	await _press("Settings")
	await _press("Video")
	await _press("Done")
	check(_menu() != null and _menu().heading.text == "Settings", "from video back to the settings")
	await _press("Done")
	await _press("Go home")
	same(main.stage, "house", "home")
	check(main.world.menu != null, "the first time you choose who you are")
	await _escape()
	check(main.world.menu == null, "and then you can walk")
	await _escape()
	check(tree.paused, "Esc stops the time at home")
	await _press("Back")
	check(not tree.paused, "and it goes on")
	await _go_out()
	await _escape()
	check(tree.paused and _menu() != null, "Esc stops the time in a market")
	await _press("Settings")
	await _escape()
	check(tree.paused and _menu() != null and _menu().heading.text == "Paused", "from the settings back to the pause")
	await _escape()
	check(not tree.paused and _open_menus() == 0, "and on it goes")
	var run: Run = main.run
	run.pot = 101
	run.take_chip(Data.CHIPS.keys()[0])
	await _escape()
	await _press("Give up")
	check(await _until(func(): return _menu() != null and main.stage == "result"), "the result shows")
	same(_menu().heading.text, "YOU DIED", "what it says")
	same(Game.save.data.salvage, 50, "half of it is kept")
	same(Game.save.data.deaths, 1, "deaths")
	same(Save.new(FILE).data.salvage, 50, "and it is in the file")
	await _press("Go home")
	same(main.stage, "house", "home again")
	await _go_out()
	check(main.run != run and main.run.pot == 0 and main.run.chips.is_empty() and not main.run.over, "the next market starts fresh")
	same(main.run.bodies.filter(func(b): return b == main.run.player).size(), 1, "and you are in it")
	await _end()

func test_out_alive_deeper_and_another_day() -> void:
	await _start()
	Game.save.data.looked = 1
	await _press("Go home")
	await _go_out()
	var run: Run = main.run
	run.pot = 200
	run.take_chip(Data.CHIPS.keys()[0])
	run.done = true
	run.docked.emit()
	await _frames(3)
	check(tree.paused, "time stands still while you choose")
	await _escape()
	check(not tree.paused and not run.over, "you may stay")
	run.docked.emit()
	await _frames(3)
	await _press("Dive deeper on another day")
	same(main.stage, "title", "back at the title")
	check(not tree.paused, "nothing is stopped")
	check(not Game.save.data.dive.is_empty(), "the dive waits")
	await _end()
	# Another day: the file is read again.
	await _start(false)
	same(int(Game.save.data.dive.pot), 200, "the salvage waits as well")
	await _press("Dive deeper")
	same(main.stage, "ride", "down again")
	main.ride_left = 0.0
	check(await _until(func(): return main.stage == "breach"), "in the market below")
	await _frames(5)
	same(main.run.depth, 2, "depth")
	same(main.run.pot, 200, "with all of it")
	same(main.run.chips.size(), 1, "and the chip")
	main.run.done = true
	main.run.docked.emit()
	await _frames(3)
	await _press("Go home with 200")
	check(await _until(func(): return _menu() != null and main.stage == "result"), "the result shows")
	check(_menu().heading.text != "YOU DIED", "alive: " + _menu().heading.text)
	same(Game.save.data.salvage, 200, "all of it is yours")
	check(Save.new(FILE).data.dive.is_empty() and Save.new(FILE).data.breach.is_empty(), "nothing waits any more")
	await _press("Go home")
	same(main.stage, "house", "home")
	await _end()

func test_closing_the_game_in_a_market_counts_as_dying() -> void:
	await _start()
	Game.save.data.looked = 1
	await _press("Go home")
	await _go_out()
	await _frames(5)
	check(not Save.new(FILE).data.breach.is_empty(), "the file knows that you are inside")
	await _end()
	await _start(false)
	same(Game.save.data.deaths, 1, "that was a death")
	check(_menu().find_children("*", "Label", true, false).any(func(one): return "left a Breach" in one.text), "and the title says so")
	await _end()

func test_the_first_lesson_runs_by_itself_and_the_game_goes_on() -> void:
	await _start()
	Game.save.data.looked = 1
	Game.save.data.taught = 0
	main.breach({number = 7, objective = "data", boss = "warden", event = "calm", rivals = [], elapsed = 0.0, district = "market"})
	await _frames(3)
	check(main.hud.lesson != null and tree.paused, "the world waits while you learn")
	await _escape()
	check(_menu() != null and _menu().heading.text == "Paused", "Esc works in the lesson too")
	await _press("Back")
	check(tree.paused and main.hud.lesson != null, "and then the lesson goes on")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	check(await _until(func():
		Input.parse_input_event(click.duplicate())
		return main.hud.lesson == null, 20.0), "real clicks take you through it")
	check(not tree.paused and _open_menus() == 0, "and the game goes on")
	await _end()
