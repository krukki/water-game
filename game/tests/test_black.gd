extends "res://tests/suite.gd"
## Black chips, the newer chips, and that a second one of any chip does something.
const DT := 1.0 / 30.0

func _run(chips := []) -> Run:
	var save := Save.new("user://test_black.json")
	save.data = Save.DEFAULTS.duplicate(true)
	var run := Run.new()
	run.manual = true
	run.quiet = true
	run.setup(save, {number = 7, objective = "reactor", boss = "warden", event = "calm", rivals = [], halls = ["BAZAAR", "THE SINK"]})
	tree.root.add_child(run)
	for body in run.bodies.duplicate():
		if body is Enemy:
			run.remove(body)
	run.player.place = run.city.spot_in("BAZAAR", Vector3(24.5, 0, 12.5))
	run.player.position = run.player.place
	# Your own hack works by itself, and would hurt them too.
	run.hack_wait = 9999
	for id in chips:
		run.take_chip(id)
	return run

func _enemy(run: Run, by: Vector3, kind := "gunner") -> Enemy:
	var enemy := run.spawn(kind, run.city.node_position(run.city.node_at(run.player.place + by)))
	enemy.stun = 99
	return enemy

func _step(run: Run, seconds: float) -> void:
	for i in int(seconds / DT):
		run.step(DT)

func test_every_pair_wakes_one_black_chip() -> void:
	var halves := {}
	for id in Data.BLACK:
		for chip in Data.BLACK[id].pair:
			check(Data.CHIPS.has(chip), "%s needs a chip that exists: %s" % [id, chip])
			check(not halves.has(chip), "%s belongs to one pair only" % chip)
			halves[chip] = id
		var run := _run()
		var heard := []
		run.got.connect(func(kind, what): heard.append([kind, what]))
		run.take_chip(Data.BLACK[id].pair[0])
		same(run.blacks, [], "one half of %s is not enough" % id)
		run.take_chip(Data.BLACK[id].pair[0])
		same(run.blacks, [], "nor the same half twice")
		run.take_chip(Data.BLACK[id].pair[1])
		same(run.blacks, [id], "both halves wake %s" % id)
		same(run.chips.size(), 3, "you keep both")
		check(["black", id] in heard, "%s is shown" % id)
		check(run.slow > 0, "time slows down for a moment")
		run.take_chip(Data.BLACK[id].pair[1])
		same(run.blacks, [id], "but only once")
		check(run.build.of(Data.BLACK[id].mods.keys()[0]) > 0, "%s counts" % id)
		run.free()

func test_lightning_runs_between_puddles() -> void:
	var run := _run(["leaky_pipes", "live_wire"])
	var enemy := _enemy(run, Vector3(6, 0, 0))
	var far := _enemy(run, Vector3(6, 0, 0))
	far.place = run.city.walk(enemy.place, Vector3(0, 0, 0))
	run.remove(far)
	run.add_puddle(enemy.place + Vector3(-3.5, 0, 0))
	_step(run, 1)
	near(enemy.health, enemy.max_health, "one puddle alone does nothing to those outside it")
	run.add_puddle(enemy.place + Vector3(3.5, 0, 0))
	same(run.black.lines().size(), 1, "two puddles make one line")
	_step(run, 0.6)
	check(enemy.health < enemy.max_health, "whoever stands between them is hit")
	check(is_instance_valid(run.puddles[0].look), "a puddle can be seen")
	var before := run.player.health
	run.player.place = enemy.place
	run.player.position = enemy.place
	_step(run, 1)
	near(run.player.health, before, "but it never hits you")
	run.player.place = run.city.dock
	_step(run, 15)
	same(run.puddles.size(), 0, "and they dry up")
	run.free()

func test_a_smart_round_finds_a_head() -> void:
	for chips in [["ricochet"], ["ricochet", "hollow_point"]]:
		var run := _run(chips)
		var enemy := _enemy(run, Vector3(7, 0, 0))
		var gun := Gun.new(Data.GUNS.deagle)
		# Straight down in front of your feet, so only a turned bullet can reach anyone.
		run.bullet(run.player, run.player.eyes(), Vector3(0.05, -1, 0.02).normalized(), gun, run.build)
		if chips.size() == 1:
			near(enemy.health, enemy.max_health, "a plain bounce goes anywhere")
		else:
			check(enemy.health < enemy.max_health - Data.GUNS.deagle.damage * 2.5 or not enemy.alive, "a smart one goes to the head: %s of %s" % [enemy.health, enemy.max_health])
		run.free()

func test_the_hive_shoots_what_you_shoot() -> void:
	var run := _run(["swarm_link", "overwatch"])
	check(run.drones.size() > 0, "there is a drone")
	var close := _enemy(run, Vector3(4, 0, 0))
	var far := _enemy(run, Vector3(11, 0, 0))
	run.player.last_hit = far
	_step(run, 1)
	check(run.drones.all(func(d): return d.target == far or not far.alive), "all of them take the one you hit, not the nearest")
	check(far.health < far.max_health, "and hit it")
	near(close.health, close.max_health, "and nobody else")
	run.free()

func test_the_plague_jumps_over() -> void:
	var run := _run(["contagion", "backdoor"])
	var first := _enemy(run, Vector3(6, 0, 0))
	var others := [_enemy(run, Vector3(7.5, 0, 0)), _enemy(run, Vector3(6, 0, 1.6)), _enemy(run, Vector3(4.5, 0, 0))]
	first.hacked = 3
	first.hurt(9999, run.player)
	for other in others:
		check(not is_instance_valid(other) or not other.alive or (other.hacked > 0 and other.health < other.max_health), "everyone close by is hurt and hacked")
	run.free()
	run = _run(["contagion", "backdoor"])
	first = _enemy(run, Vector3(6, 0, 0))
	var other := _enemy(run, Vector3(7.5, 0, 0))
	first.hurt(9999, run.player)
	near(other.health, other.max_health, "nothing jumps from someone who was not hacked")
	run.free()

func test_three_quick_kills_slow_everyone_down() -> void:
	var run := _run(["adrenal_pump", "hair_trigger"])
	for i in 2:
		_enemy(run, Vector3(6, 0, 0)).hurt(9999, run.player)
	near(run.black.overclock, 0, "two are not enough")
	_enemy(run, Vector3(6, 0, 0)).hurt(9999, run.player)
	check(run.black.overclock > 3, "three are")
	var walker := _enemy(run, Vector3(9, 0, 0))
	near(run.black.pace(walker), 0.3, "they are slow")
	near(run.black.pace(run.player), 1, "you are not")
	walker.stun = 10
	_step(run, 1)
	check(walker.stun > 9.5, "time goes slowly for them: %.2f" % walker.stun)
	_step(run, 5)
	near(run.black.pace(walker), 1, "and then it is over")
	for i in 3:
		_enemy(run, Vector3(6, 0, 0)).hurt(9999, run.player)
		_step(run, 3)
	check(run.black.overclock <= 0, "three slow kills do nothing")
	run.free()

func test_a_tesla_turret_shocks_who_comes_near() -> void:
	for chips in [["chain_shock"], ["chain_shock", "scrap_feed"]]:
		var run := _run(chips)
		run.place_turret(run.player.place + Vector3(3, 0, 0))
		var enemy := _enemy(run, Vector3(5, 0, 0))
		for turret in run.turrets:
			turret.decoy = false
			turret.wait = 99
		_step(run, 1.2)
		check((enemy.health < enemy.max_health or not enemy.alive) == (chips.size() == 2), "only with both chips: %s" % [chips])
		run.free()

func test_a_second_copy_always_does_something() -> void:
	for id in Data.CHIPS:
		var one := Build.new([], [id], [], [], 0)
		var two := Build.new([], [id, id], [], [], 0)
		check(Data.CHIPS[id].mods.keys().all(func(key): return absf(two.of(key) - one.of(key)) > 0.001), "%s adds up" % id)
	# Those that did nothing before.
	var run := _run(["leaky_pipes", "leaky_pipes"])
	_enemy(run, Vector3(6, 0, 0)).hurt(9999, run.player)
	same(run.puddles.size(), 2, "two Leaky Pipes leave two puddles")
	run.free()
	var lost := []
	for many in [1, 2]:
		run = _run(range(many).map(func(_i): return "live_wire"))
		var enemy := _enemy(run, Vector3(6, 0, 0))
		run.add_puddle(enemy.place)
		run._bullet_hit(run.player, enemy, enemy.chest(), 1, false, Gun.new(Data.GUNS.glock), run.build)
		lost.append(enemy.max_health - enemy.health)
		run.free()
	near(lost[1] - lost[0], 4, "two Live Wires shock harder")
	for many in [1, 2]:
		run = _run(range(many).map(func(_i): return "contagion"))
		var first := _enemy(run, Vector3(6, 0, 0))
		var others := [_enemy(run, Vector3(7.5, 0, 0)), _enemy(run, Vector3(6, 0, 2)), _enemy(run, Vector3(4.5, 0, 0))]
		first.hacked = 3
		first.hurt(9999, run.player)
		same(others.filter(func(b): return not is_instance_valid(b) or b.hacked > 0).size(), many, "%d Contagion spreads to %d" % [many, many])
		run.free()

func test_the_newer_chips_work() -> void:
	var run := _run(["burst_tank"])
	var other := _enemy(run, Vector3(7.5, 0, 0))
	_enemy(run, Vector3(6, 0, 0)).hurt(9999, run.player)
	check(other.health < other.max_health, "Burst Tank: the dead explode")
	run.free()
	run = _run(["cold_rounds"])
	other = _enemy(run, Vector3(6, 0, 0))
	run._bullet_hit(run.player, other, other.chest(), 1, false, Gun.new(Data.GUNS.glock), run.build)
	check(other.slowed > 1, "Cold Rounds slow")
	run.free()
	var gained := []
	for chips in [[], ["blood_tap"]]:
		run = _run(chips)
		run.player.health = 50
		_enemy(run, Vector3(6, 0, 0)).hurt(9999, run.player)
		gained.append(run.player.health)
		run.free()
	check(gained[1] > gained[0] + 1, "Blood Tap heals more")
	run = _run(["last_breath"])
	other = _enemy(run, Vector3(6, 0, 0))
	other.awake = true
	near(run._edge(other), 1, "Last Breath sleeps while you are well")
	run.player.health = 20
	near(run._edge(other), 1.6, "and wakes when you are not")
	run.free()
	run = _run(["deep_pockets"])
	_step(run, 0.1)
	same(run.player.gun().most, 26, "Deep Pockets: 17 rounds become 26")
	same(run.player.gun().ammo, 26, "with the new ones in it")
	run.player.gun().ammo = 1
	run.player.gun().reload()
	_step(run, 1)
	same(run.player.gun().ammo, 26, "and after a reload too")
	run.free()
	run = _run(["thorn_coat"])
	other = _enemy(run, Vector3(6, 0, 0))
	run.player.hurt(5, other)
	_step(run, 0.5)
	check(other.health < other.max_health, "Thorn Coat stings back")
	run.free()
	for chips in [[], ["needle_tip"]]:
		run = _run(chips)
		var line := [_enemy(run, Vector3(5, 0, 0)), _enemy(run, Vector3(8, 0, 0))]
		line[1].place = line[0].place + (line[0].place - run.player.place).normalized() * 2
		line[1].position = line[1].place
		run.bullet(run.player, run.player.eyes(), (line[0].chest() - run.player.eyes()).normalized() * Vector3(1, 0.4, 1), Gun.new(Data.GUNS.glock), run.build)
		same(line.filter(func(b): return b.health < b.max_health).size(), 1 + chips.size(), "Needle Tip goes through one more")
		run.free()
	run = _run(["echo"])
	var gun := run.player.gun()
	var hits := 0
	other = _enemy(run, Vector3(5, 0, 0), "enforcer")
	other.max_health = 99999
	other.health = 99999
	var losses := []
	for i in 10:
		gun.wait = 0
		gun.let_go = true
		gun.calm = 1
		var before := other.health
		var drawn := run.fx.sparks.size()
		gun.pull(run, run.player, run.player.eyes(), Vector3.UP, run.build, 0, 1)
		losses.append(gun.since_echo == 0)
		hits += int(drawn + before > 0)
	same(losses.count(true), 2, "Echo: two of ten shots are double")
	run.free()
	run = _run(["cold_open"])
	other = _enemy(run, Vector3(6, 0, 0))
	other.awake = false
	near(run._edge(other), 2, "Cold Open doubles the first hit")
	other.awake = true
	near(run._edge(other), 1, "but only that")
	run.free()
	run = _run(["fat_wallet"])
	near(run._edge(run.player), 1, "Fat Wallet: nothing with nothing")
	run.pot = 200
	near(run._edge(run.player), 1.16, "more with a full one")
	run.free()

func test_the_other_half_shows_what_it_does() -> void:
	var run := _run(["ricochet"])
	var hud := Hud.new()
	tree.root.add_child(hud)
	hud.watch(run)
	same(hud.waits_for("chip", "ricochet"), "Waits for Hollow Point", "Tab says which one is missing")
	same(hud.waits_for("chip", "holster"), "", "and nothing for a chip without a partner")
	same(hud.card.wakes("hollow_point"), "smart_round", "the box over the other half says it too")
	run.take_chip("hollow_point")
	same(hud.waits_for("chip", "ricochet"), "Woke Smart Round", "and what came of it")
	same(hud.owned()[0], ["black", "smart_round", 1], "black chips come first in the list")
	same(hud.card.waking, "smart_round", "the coins crash")
	for i in 80:
		hud.card.step(0.05)
	same(hud.card.waking, "", "and then you see the game again")
	hud.free()
	run.free()
