extends "res://tests/suite.gd"
## The way to a Breach, the plate with your numbers, and the first lesson.

const PATH := "user://test_ride.json"

## The real thing, with a save of its own.
func _main(changes := {}) -> Node:
	Game.save = Save.new(PATH)
	Game.save.data = Save.DEFAULTS.duplicate(true)
	Game.save.data.merge(changes, true)
	var main: Node = load("res://main.gd").new()
	main.set_process(false)
	tree.root.add_child(main)
	return main

func _end(main: Node) -> void:
	tree.paused = false
	main.free()
	await tree.process_frame

const OFFER := {number = 7, objective = "data", boss = "warden", event = "calm", rivals = [], elapsed = 0.0, also = [], district = "market"}

func test_the_camera_stays_close_to_the_submarine() -> void:
	for i in 65:
		var now := Ride.shot(Ride.LONG * i / 64.0)
		var at: Vector3 = now[0]
		# The hull is an egg of 1.4 by 1.33 by 3.5 metres, and the fins reach out to 2.4.
		var out := Vector3(at.x / 1.4, at.y / 1.33, at.z / 3.5).length()
		check(out > 1.5, "not in the hull at %s" % at)
		check(at.x > 2.35 or absf(at.z - 2.2) > 1.5, "nor in a fin")
		var near := at.distance_to(Vector3(0, 0, clampf(at.z, -3.5, 3.5)))
		check(near < 6.2, "never far away: %.1f m at %s" % [near, at])

func test_the_ride_has_the_water_of_the_windows() -> void:
	var home := Ride.water("", 0)
	same(home.colour, HomeView.WATER, "what you leave")
	near(home.reach, Sea.THIN, "as thick as there")
	for depth in [1, 2, 3]:
		for district in ["market", "blackwater"]:
			var ride := Ride.new()
			tree.root.add_child(ride)
			ride.start({depth = depth, district = district}, Data.SKINS.rust)
			check(ride.veil() > 0.9, "out of the water")
			for i in int(Ride.LONG * 20):
				ride.tick(0.05)
			var there: Color = CityView.colours(district, depth).water * 1.15
			check(ride.pane.get_shader_parameter("murk_high").is_equal_approx(there), "the water of the market")
			near(ride.pane.get_shader_parameter("reach"), Sea.THICK, "as thick as there", 0.01)
			check(ride.veil() > 0.99, "and into it")
			check(ride.sea.floor_at < ride.sub.position.y - 1.4, "above the ground")
			check("murk_to" in Ride.WATER, "measured in the same way")
			ride.free()

func test_a_ride_ends_in_a_breach_and_the_first_one_teaches() -> void:
	var main := _main()
	main.ride(OFFER)
	same(main.stage, "ride", "on the way")
	var seconds := 0.0
	while main.stage == "ride" and seconds < 20:
		main._process(0.1)
		seconds += 0.1
	same(main.stage, "breach", "there")
	near(seconds, Ride.LONG, "after so long", 0.3)
	var hud: Hud = main.hud
	check(hud.lesson != null and tree.paused, "the world waits")
	var life: float = main.run.player.health
	var lowest := 1.0
	var largest := 0.0
	var taught := 0.0
	while hud.lesson and taught < 60:
		main._process(0.1)
		hud._process(0.1)
		if hud.lesson:
			lowest = minf(lowest, hud.bowl.shown)
			largest = maxf(largest, hud.bowl.size.x)
			taught += 0.1
			check(hud.bowl.get_index() > hud.lesson.get_index() and hud.lesson.get_index() > hud.still.get_index(), "the bowl is in front, the rest is behind")
	check(taught > 15 and taught < 32, "%.0f seconds long" % taught)
	check(lowest < 0.25, "it runs out: %.2f" % lowest)
	for i in 30:
		hud._process(0.1)
	near(hud.bowl.size.x, hud.big(Hud.BOWL_SIZE) * 2 * Bowl.ROOM, "as small as always", 0.1)
	check(largest > hud.bowl.size.x * 2, "it was large before")
	near(hud.bowl.shown, main.run.player.health / main.run.player.max_health, "and shows your real health", 0.02)
	same(main.run.player.health, life, "nobody was hurt")
	check(not tree.paused, "the world goes on")
	same(Save.new(PATH).data.taught, 1, "once is enough")
	main.breach(OFFER)
	check(main.hud.lesson == null and not tree.paused, "not again")
	await _end(main)

func test_the_lesson_can_be_clicked_away_and_paused() -> void:
	var main := _main()
	main.breach(OFFER)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	main._unhandled_input(click)
	same(main.hud.lesson.step, 0, "not by accident")
	main._process(0.5)
	main._unhandled_input(click)
	same(main.hud.lesson.step, 1, "one step")
	main.pause()
	main._process(9.0)
	main._unhandled_input(click)
	same(main.hud.lesson.step, 1, "it waits behind the menu")
	main.menu.close()
	check(tree.paused and main.hud.lesson != null, "and the world waits for it afterwards")
	for i in 4:
		main._process(0.5)
		main._unhandled_input(click)
	main._process(0.1)
	check(main.hud.lesson == null and not tree.paused, "clicked through")
	await _end(main)

func test_giving_up_ends_the_lesson() -> void:
	var main := _main()
	main.breach(OFFER)
	main.run.die()
	main._process(0.1)
	check(main.hud.lesson == null, "gone")
	await _end(main)

func test_the_plate_shows_your_numbers() -> void:
	var purse := Purse.new()
	purse.tell({salvage = 100, escapes = 2, deaths = 3, reputation = -4})
	near(purse.counted, 100, "there at once")
	near(purse.needle, -4, "the needle too")
	purse.tell({salvage = 40, escapes = 2, deaths = 3, reputation = 6})
	same(purse.change, -60, "what you paid")
	purse.tell({salvage = 30, escapes = 2, deaths = 3, reputation = 6})
	same(purse.change, -70, "both payments together")
	purse.live(0.1)
	check(purse.counted < 100 and purse.counted > 40, "it counts")
	for i in 60:
		purse.live(0.1)
	near(purse.counted, 30, "down to what is left")
	near(purse.needle, 6, "the needle went over", 0.1)
	purse.free()
	var before := ""
	for value in range(-10, 11):
		var name := Purse.fame(value)
		check(Portuguese.WORDS.has(name), "in Portuguese too")
		if value in [-6, -5, -1, 2, 6]:
			check(value == -6 or name != before, "another word at %d" % value)
		before = name

func test_deeper_is_harder_than_you_grow() -> void:
	# What someone deals after a whole market, against what the same enemy takes in the next one.
	var grown := 1 + Build.DAMAGE_PER_LEVEL * 11
	var above := Enemy.toughness(1.0)
	var below := Enemy.toughness(1.0 + Dive.danger(2))
	check(below / above > 1.6, "they take %.2f times as much, and you deal %.2f times as much" % [below / above, grown])
	check(Enemy.strength(1.0 + Dive.danger(2)) / Enemy.strength(1.0) > 2, "and hit twice as hard")
	for depth in range(2, 6):
		check(Dive.danger(depth) > Dive.danger(depth - 1), "each one worse")
		check(Dive.mends(depth) < Dive.mends(depth - 1), "and healing is worth less")

func test_shooters_aim_where_you_run() -> void:
	var save := Save.new(PATH)
	save.data = Save.DEFAULTS.duplicate(true)
	var run := Run.new()
	run.manual = true
	run.quiet = true
	run.setup(save, OFFER)
	tree.root.add_child(run)
	for body in run.bodies.duplicate():
		if body is Enemy:
			run.remove(body)
	var gunner := run.spawn("gunner", run.player.place + Vector3(8, 0, 0))
	gunner.target = run.player
	var aims := []
	for lead in [0.0, 0.8]:
		gunner.lead = lead
		run.player.drift = Vector3(0, 0, 8)
		var sum := 0.0
		for i in 40:
			run.bolts.clear()
			gunner._strike()
			sum += run.bolts[0].way.z / 40
		aims.append(sum)
	check(aims[1] > aims[0] + 3, "ahead of you: %s" % [aims])
	run.free()

func test_no_crab_kills_whoever_is_whole() -> void:
	var run := Run.new()
	for danger in [1.0, 5.0, 12.0]:
		var crab := MineCrab.new()
		crab.run = run
		crab.become("mine_crab", danger)
		check(crab.damage < Build.BASE.max_health * 0.75, "%.0f at %.0f" % [crab.damage, danger])
		crab.free()
	run.free()
