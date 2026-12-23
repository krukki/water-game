extends "res://tests/suite.gd"
## The harpoon, the grenade launcher, and what they become with other guns.
const DT := 1.0 / 60.0

func _run(gun: String) -> Run:
	var save := Save.new("user://test_guns.json")
	save.data = Save.DEFAULTS.duplicate(true)
	var run := Run.new()
	run.manual = true
	run.quiet = true
	run.setup(save, {number = 7, objective = "data", boss = "warden", event = "calm", rivals = [], halls = ["BAZAAR"]})
	tree.root.add_child(run)
	for body in run.bodies.duplicate():
		if body is Enemy:
			run.remove(body)
	run.hack_wait = 9999
	run.player.guns = [Gun.new(Data.gun(gun))] as Array[Gun]
	run.player.place = run.city.spot_in("BAZAAR", Vector3(16.5, 0, 12.5))
	run.player.position = run.player.place
	return run

func _enemy(run: Run, x: float, z := 12.5, kind := "gunner") -> Enemy:
	var one := run.spawn(kind, run.city.spot_in("BAZAAR", Vector3(x, 0, z)))
	one.stun = 99
	return one

func _shoot(run: Run, at: Vector3) -> void:
	run.player.look_at_point(at)
	run.bullet(run.player, run.player.eyes(), run.player.aim_way(), run.player.gun(), run.build)

func _step(run: Run, seconds: float) -> void:
	for i in roundi(seconds / DT):
		run.step(DT)

func test_a_harpoon_carries_someone_to_the_wall() -> void:
	var run := _run("harpoon")
	var one := _enemy(run, 21.5, 12.5, "enforcer")
	one.max_health = 999
	one.health = 999
	one.stun = 0
	var way := (one.place - run.player.place).normalized()
	var wall: float = run.city.ray(one.chest(), way, Shells.CARRY).distance
	var before := one.place
	_shoot(run, one.chest())
	check(one.stun > 0.7, "it cannot move")
	same(one.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.mesh is BoxMesh and m.mesh.size.z == 1.0).size(), 1, "a harpoon sticks in it")
	_step(run, 0.8)
	check(one.place.distance_to(before) > minf(wall, 3) * 0.6, "carried %.1f of %.1f" % [one.place.distance_to(before), wall])
	run.free()

func test_a_harpoon_in_a_wall_pulls_you_while_you_aim() -> void:
	for aims in [false, true]:
		var run := _run("harpoon")
		var from := run.player.place
		# Somewhere up on a wall.
		var goal := Vector3.INF
		for i in 32:
			var way := Vector3(1, 0.35, 0).rotated(Vector3.UP, i * TAU / 32).normalized()
			var ray := run.city.ray(run.player.eyes(), way, 30)
			if ray.normal != Vector3.ZERO and ray.distance > 8 and ray.distance < 20:
				goal = run.player.eyes() + way * ray.distance
				break
		check(goal != Vector3.INF, "a wall")
		run.player.controls.aim = aims
		_shoot(run, goal)
		same(run.player.hook != Vector3.INF, aims, "a line: %s" % aims)
		_step(run, 0.3)
		if aims:
			check(run.player.place.y > from.y + 1 and run.player.place.distance_to(from) > 4, "up and away: %s" % (run.player.place - from))
			_step(run, 2.5)
			check(run.player.hook == Vector3.INF, "it ends")
			_step(run, 2)
			check(run.player.on_floor, "and you land")
			check(run.player._clear(run.player.place.x, run.player.place.z, run.player.place.y, run.player.tall), "not in a wall")
		else:
			check(run.player.place.distance_to(from) < 0.5, "you stay")
		run.free()

func test_letting_go_of_the_aim_lets_go_of_the_line() -> void:
	var run := _run("harpoon")
	run.player.hook = run.player.place + Vector3(12, 5, 0)
	run.player.hook_left = 2
	run.player.controls.aim = true
	_step(run, 0.1)
	check(run.player.hook != Vector3.INF, "pulled")
	run.player.controls.aim = false
	_step(run, 0.05)
	check(run.player.hook == Vector3.INF, "free")
	run.free()

func test_a_grenade_reaches_everyone_who_stands_together() -> void:
	var run := _run("launcher")
	var all := [_enemy(run, 23.5, 12.5, "enforcer"), _enemy(run, 24.8, 13.4, "enforcer"), _enemy(run, 24.6, 11.6, "enforcer")]
	for one in all:
		one.max_health = 999
		one.health = 999
	_shoot(run, all[0].chest())
	same(run.shells.grenades.size(), 1, "one grenade flies")
	same(all[0].health, 999.0, "and takes its time")
	_step(run, 1.7)
	for one in all:
		check(one.health < 970, "hurt: %.0f" % (999 - one.health))
	check(run.shells.grenades.is_empty(), "gone")
	same(run.player.health, run.player.max_health, "yours do not hurt you")
	run.free()

func test_a_grenade_bounces_and_goes_off() -> void:
	var run := _run("launcher")
	_shoot(run, run.player.eyes() + Vector3(4, -2, 0))
	var bounced := false
	for i in 120:
		run.step(DT)
		for each in run.shells.grenades:
			bounced = bounced or each.bounces > 0
	check(bounced, "off the floor")
	check(run.shells.grenades.is_empty(), "and it goes off by itself")
	run.free()

func test_every_fusion_does_what_it_says() -> void:
	for pair in Data.FUSIONS:
		if "harpoon" not in pair and "launcher" not in pair:
			continue
		var run := _run(pair)
		var one := _enemy(run, 21.5, 12.5, "enforcer")
		one.max_health = 9999
		one.health = 9999
		one.stun = 0
		var before := one.place
		var quirk: String = Data.FUSIONS[pair].quirk
		for i in 12:
			_shoot(run, one.chest())
			run.step(DT)
		match quirk:
			"stitch", "nails", "skewer":
				check(one.stun > 0, "%s holds them" % pair)
			"reel":
				_step(run, 0.8)
				check(one.place.distance_to(run.player.place) < before.distance_to(run.player.place) - 1, "%s pulls them in" % pair)
			"stickbomb":
				check(run.shells.bombs.size() > 0, "%s ticks" % pair)
				var health := one.health
				_step(run, 1)
				check(one.health < health - 50, "%s goes off" % pair)
			_:
				check(run.shells.grenades.size() > 0, "%s throws" % pair)
				var most := 0
				var fire := 0
				for i in 150:
					run.step(DT)
					most = maxi(most, run.shells.grenades.filter(func(g): return g.kind == "crumb").size())
					fire = maxi(fire, run.arena.fires.size())
				check(one.health < 9900, "%s hurts" % pair)
				if quirk == "cluster":
					check(most >= 5, "%s breaks into five" % pair)
				if quirk == "warm":
					check(fire > 0, "%s leaves fire" % pair)
		_step(run, 2)
		run.free()

func test_your_fire_does_not_burn_you() -> void:
	var run := _run("launcher+shotgun")
	run.arena.burn(run.player.place, null, 6.0, run.player)
	var one := _enemy(run, 17.5, 12.5, "enforcer")
	var health := one.health
	_step(run, 1)
	same(run.player.health, run.player.max_health, "not you")
	check(one.health < health, "but them")
	run.free()

func test_a_boss_is_not_carried_away() -> void:
	var run := _run("harpoon")
	run.wake_boss()
	var before := run.boss.place
	run.shells.pin(run.boss, Vector3.RIGHT)
	same(run.boss.push, Vector3.ZERO, "too heavy")
	same(run.boss.place, before, "it stands")
	run.free()
