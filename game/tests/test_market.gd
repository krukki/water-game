extends "res://tests/suite.gd"
## The black market, and the map.
const DT := 1.0 / 30.0

func _run(number := 7, more := {}) -> Run:
	var save := Save.new("user://test_market.json")
	save.data = Save.DEFAULTS.duplicate(true)
	var run := Run.new()
	run.manual = true
	run.quiet = true
	var what := {number = number, objective = "data", boss = "warden", event = "calm", rivals = []}
	what.merge(more, true)
	run.setup(save, what)
	tree.root.add_child(run)
	for body in run.bodies.duplicate():
		if body is Enemy:
			run.remove(body)
	return run

func _opened(run: Run) -> Market:
	run.clock.left = Clock.LENGTH - run.market.opens - 0.01
	run.market.tick(DT)
	return run.market

func test_every_market_has_one_seller_in_a_good_place() -> void:
	for number in range(1, 25):
		var run := _run(number)
		var market := run.market
		check(market.item != null, "map %d has a booth" % number)
		if market.item:
			var at := market.item.position
			check(market.hall() != run.city.hall_at(run.city.dock), "map %d: not where you begin" % number)
			check(run.city.home[run.city.node_at(at + market.item.basis.z * 1.5)] >= 0, "map %d: you can walk to it" % number)
			check(run.city._free_for("market", at, roundi(market.item.rotation.y / (PI / 2)), true), "map %d: it stands free" % number)
			for other in run.items:
				check(other == market.item or other.position.distance_to(at) > 2, "map %d: %s is in the way" % [number, other.kind])
			check(market.shuts <= Clock.LENGTH - 20, "map %d: gone before the sea comes" % number)
		run.free()

func test_it_is_only_open_for_a_while() -> void:
	var run := _run()
	var said := []
	run.said.connect(func(text, _colour): said.append(text))
	check(not run.usable(run.market.item), "closed at first")
	check(not run.market.buy("heal"), "and sells nothing")
	_opened(run)
	check(run.usable(run.market.item), "then open")
	check(said.any(func(text): return run.city.halls[run.market.hall()].name in text), "and you hear where")
	for i in 60:
		run.market.tick(DT)
	same(run.market.up, 1.0, "the shutter is up")
	check(run.market.item.look.get_node("seller").visible, "someone is there")
	run.clock.left = Clock.LENGTH - run.market.shuts - 1
	run.market.tick(DT)
	check(not run.usable(run.market.item), "and closed again")
	run.free()

func test_buying_takes_your_salvage() -> void:
	var run := _run()
	var market := _opened(run)
	same(market.offers.filter(func(o): return o.kind == "chip").size(), 3, "three chips")
	run.pot = 0
	for offer in market.offers:
		check(not market.buy(offer.key), "nothing is free: %s" % offer.key)
	run.pot = 1000
	var first := market.find("chip 0")
	check(market.buy("chip 0"), "a chip")
	same(run.pot, 1000 - first.price, "paid")
	check(first.id in run.chips, "and it is yours")
	check(not market.buy("chip 0"), "only once")
	check(not market.buy("heal"), "you are not hurt")
	run.player.health = 10
	var before: int = market.find("heal").price
	check(market.buy("heal"), "healing")
	same(run.player.health, run.player.max_health, "all of it")
	check(market.find("heal").price > before, "costs more the next time")
	var gun := market.find("gun")
	check(market.buy("gun"), "a gun")
	check(run.player.guns.any(func(g): return g.data.name == Data.GUNS[gun.id].name), "in your hands")
	run.free()

func test_the_first_chip_completes_a_pair() -> void:
	var run := _run()
	run.take_chip("live_wire")
	var market := _opened(run)
	same(market.offers[0].id, "leaky_pipes", "the other half is for sale")
	check(market.offers[0].price > market.offers[1].price, "and costs more")
	run.pot = 100
	market.buy("chip 0")
	same(run.blacks, ["power_line"], "and wakes the black one")
	run.free()

func test_the_secret_shows_the_boss_and_makes_you_hit_harder() -> void:
	var run := _run()
	var market := _opened(run)
	run.pot = 100
	check(market.buy("secret"), "bought")
	var chart := Chart.new()
	chart.run = run
	check(chart.signs().any(func(each): return each[0] == "boss"), "the map shows where it waits")
	chart.free()
	run.wake_boss()
	near(run._edge(run.boss), 1 + Market.SECRET, "harder")
	for id in Data.BOSSES:
		check(Data.BOSSES[id].get("weak", "") != "", "%s has a secret" % id)
	run.free()

func test_pressing_the_key_at_the_booth_opens_the_menu() -> void:
	var run := _run()
	var bot := Bot.new(run)
	bot.idle = true
	run.player.bot = bot
	_opened(run)
	var asked := [0]
	run.trade.connect(func(): asked[0] += 1)
	run.player.place = run.market.item.position + run.market.item.basis.z * 1.3
	run.player.position = run.player.place
	run.player.controls.use = true
	for i in 5:
		run.step(DT)
	same(asked[0], 1, "once for one press")
	check(run.market.item in run.items, "the booth stays")
	run.free()

func test_the_map_remembers_where_you_have_been() -> void:
	var run := _run()
	var bot := Bot.new(run)
	bot.idle = true
	run.player.bot = bot
	var home := run.city.hall_at(run.city.dock)
	run.step(DT)
	same(run.seen_halls.keys(), [home], "only where you began")
	var chart := Chart.new()
	chart.run = run
	same(chart.knows(home), 2, "a hall you know")
	var tunnel: Dictionary = run.city.tunnels.filter(func(t): return home in [t.a, t.b])[0]
	var other: int = tunnel.b if tunnel.a == home else tunnel.a
	same(chart.knows(other), 1, "and one next to it")
	run.player.place = run.city.halls[other].plot.at(Vector3(14, 0, 14))
	run.look_wait = 0
	run._look_around(DT)
	same(chart.knows(other), 2, "after a visit you know that one too")
	for each in chart.signs():
		check(Chart.SIGNS.has(each[0]), "%s has a sign" % each[0])
	chart.free()
	run.free()

func test_the_map_never_hides_the_name_of_a_hall() -> void:
	var worst := 0.0
	var many := 0
	for number in [7, 31, 58]:
		var run := _run(number)
		for i in run.city.halls.size():
			run.seen_halls[i] = true
		run.secret = true
		var root := Control.new()
		root.size = Vector2(1280, 720)
		tree.root.add_child(root)
		var hud := Hud.new()
		root.add_child(hud)
		hud.watch(run)
		run.show_map = true
		hud.chart.open = 1.0
		for hall in run.city.halls.size():
			# You may stand in any of them, and your own arrow is large.
			run.player.place = run.city.node_position(run.city.node_at(Vector3(run.city.halls[hall].cells.get_center().x + 0.5, 0, run.city.halls[hall].cells.get_center().y + 0.5) * Layout.CELL))
			hud.chart.queue_redraw()
			await tree.process_frame
			await tree.process_frame
			for each in hud.chart.names.values():
				many += 1
				worst = maxf(worst, each[1] / each[0].get_area())
		root.free()
		run.free()
	check(many > 50, "%d names were looked at" % many)
	check(worst < 0.12, "at most a corner is covered: %.2f" % worst)
	print("   names on the map: %d, the worst one is covered by %d%%" % [many, worst * 100])
