extends "res://tests/suite.gd"
const DT := 1.0 / 30.0

func _run(options := {}) -> Run:
	var save := Save.new("user://test_run.json")
	save.data = Save.DEFAULTS.duplicate(true)
	save.data.merge(options.get("save", {}), true)
	var run := Run.new()
	run.manual = true
	run.setup(save, {number = 7, objective = "reactor", boss = "warden", event = "calm", rivals = [], halls = ["BAZAAR", "THE SINK"]}.merged(options.get("breach", {}), true))
	tree.root.add_child(run)
	if not options.get("crowd", false):
		run.quiet = true
		for body in run.bodies.duplicate():
			if body is Enemy:
				run.remove(body)
	return run

func _step(run: Run, seconds: float) -> void:
	for i in int(seconds / DT):
		run.step(DT)

## A free place on the street of the bazaar, with open space to the east.
func _street(run: Run) -> Vector3:
	return run.city.spot_in("BAZAAR", Vector3(24.5, 0, 12.5))

## Moves the player to the street, with open space ahead.
func _open(run: Run) -> void:
	run.player.place = _street(run)
	run.player.position = run.player.place

func _enemy(run: Run, kind: String, ahead: float) -> Enemy:
	if run.player.place.y > 4:
		_open(run)
	var place := run.player.place + Vector3(ahead, 0, 0)
	return run.spawn(kind, run.city.node_position(run.city.node_at(place)))

func _face(run: Run, body: Body, at := 0.5) -> void:
	run.player.look_at_point(body.position + Vector3.UP * body.tall * at)

func test_player_walks_climbs_and_never_falls_through() -> void:
	var run := _run()
	var walker := run.player
	check(run.city.dock.distance_to(walker.place) < 4, "starts at the dock")
	for i in 40:
		walker.yaw = i * 0.7
		walker.controls.move = Vector2(0, 1)
		walker.controls.jump = i % 3 == 0
		_step(run, 0.5)
		check(walker.place.y > City.CANAL - 0.1 and walker.place.y < City.ROOF, "height %s" % walker.place)
		check(walker.place.x > 0 and walker.place.z > 0 and walker.place.x < City.WIDE and walker.place.z < City.DEEP, "inside the city")
	run.free()

func test_knockback_never_traps_the_player() -> void:
	var run := _run()
	for i in 60:
		var spot: Vector3 = run.city.spots.rival[i % run.city.spots.rival.size()]
		run.player.place = spot
		run.player.push = Vector3.RIGHT.rotated(Vector3.UP, i) * 40
		_step(run, 0.8)
		check(run.player._fits(run.player.place.x, run.player.place.z), "inside a wall at %s" % run.player.place)
	run.free()

func test_bullets_hurt_and_heads_hurt_more() -> void:
	var run := _run()
	var target := _enemy(run, "scrapper", 6)
	target.stun = 99
	_face(run, target)
	run.player.controls.fire = true
	run.step(DT)
	var body_hit := target.max_health - target.health
	check(body_hit > 10, "body shot did %s" % body_hit)
	run.player.controls.fire = false
	_step(run, 1)
	target.health = target.max_health
	_face(run, target, 0.9)
	run.player.controls.fire = true
	run.step(DT)
	check(target.max_health - target.health > body_hit * 1.5 or not target.alive, "headshot")
	run.free()

func test_walls_stop_bullets() -> void:
	var run := _run()
	var city := run.city
	var hit := city.ray(_street(run) + Vector3(0, 11, 0), Vector3.DOWN, 100)
	near(hit.distance, 11, "the street stops a ray")
	var target := run.spawn("scrapper", city.spot_in("BAZAAR", Vector3(31.5, 0, 4.5)))
	run.player.place = city.spot_in("BAZAAR", Vector3(28.5, 0, 5.5))
	run.player.position = run.player.place
	var before := target.health
	run.bullet(run.player, run.player.place + Vector3.UP * 1.2, (target.place - run.player.place).normalized(), run.player.gun(), run.build)
	near(target.health, before, "a shop wall stops a bullet")
	run.free()

func test_the_player_can_ride_the_lift() -> void:
	var run := _run()
	var box := Rect2(run.city.lifts[0].box)
	run.player.place = Vector3(box.get_center().x, 0, box.get_center().y - 0.4)
	run.player.position = run.player.place
	_step(run, 0.1)
	for floor_at in [City.UP, 0.0, City.UP]:
		run.player.controls.use = true
		_step(run, 0.2)
		run.player.controls.use = false
		_step(run, 3)
		near(run.player.place.y, floor_at, "rode the lift", 0.05)
	run.city.send_lift(0, 0)
	_step(run, 6)
	near(run.player.place.y, 0, "rode down", 0.05)
	run.free()

func test_a_jump_clears_a_rail() -> void:
	var run := _run()
	run.player.place = run.city.spot_in("BAZAAR", Vector3(26.5, City.UP, 6.5))
	run.player.yaw = PI
	run.player.controls.move = Vector2(0, 1)
	_step(run, 1)
	near(run.player.place.y, City.UP, "walking does not take you over")
	run.player.controls.jump = true
	_step(run, 2)
	check(run.player.place.y < 1, "a jump lands in the hall, at %s" % run.player.place)
	run.free()

## Nearly twice as many as there were, and together as strong, and worth as much, as before.
func test_there_are_many_enemies_and_each_is_weak() -> void:
	var run := _run()
	check(Data.CROWD >= 1.6, "a crowd of %.1f" % Data.CROWD)
	for group in [3, 5, 8]:
		var total := 0
		for i in 20:
			var before := run.bodies.duplicate()
			run.call_group_in(group, true)
			var came: Array = run.bodies.filter(func(b): return b not in before)
			total += came.size()
			for enemy in came:
				run.remove(enemy)
		check(absf(total / 20.0 - group * Data.CROWD) < 0.6, "%.1f came where %d were called" % [total / 20.0, group])
	for kind: String in Data.ENEMIES:
		var enemy := run.spawn(kind, run.player.place)
		var danger := run.clock.danger()
		var from: Dictionary = Data.ENEMIES[kind]
		check(absf(enemy.max_health * Data.CROWD - from.health * (0.7 + 0.3 * danger)) < 0.1, "%s has %.1f health" % [kind, enemy.max_health])
		check(absf(enemy.damage * Data.CROWD - from.damage * (0.18 + 0.38 * danger)) < 0.1, "%s does %.1f damage" % [kind, enemy.damage])
		check(absf(enemy.worth * Data.CROWD - from.surge) < 0.1, "%s is worth %.1f" % [kind, enemy.worth])
	run.free()

## They used to stop on the stairs, near enough to shoot, but with the floor in between.
func test_a_gunner_comes_to_where_it_sees_you() -> void:
	var run := _run({breach = {halls = []}})
	var dock := run.player.place
	var gunner := run.spawn("gunner", run.city.spots.main[7 % run.city.spots.main.size()])
	gunner.hunting = true
	gunner.health = 99999
	var hidden := 0.0
	for i in 60 * 30:
		run.player.health = run.player.max_health
		run.player.place = dock
		var before := gunner.place
		run.step(DT)
		if gunner.stun <= 0 and not gunner.sees_target and gunner.place.distance_to(before) < 0.001:
			hidden += DT
	check(hidden < 5, "stood still for %.0f seconds without seeing anyone, at %s" % [hidden, gunner.place])
	run.free()

func test_small_pay_adds_up() -> void:
	var run := _run()
	run.pot = 0
	for i in 100:
		run.gain_salvage(0.55)
	var due: float = 55 * run.build.of("salvage")
	check(absf(run.pot - due) <= 1, "100 times 0.55 is %d, not %.1f" % [run.pot, due])
	run.free()

func test_enemies_reach_and_hurt_the_player() -> void:
	var run := _run()
	var enemy := run.spawn("scrapper", run.city.spots.main[0])
	enemy.hunting = true
	# It has to survive your hacks on its way.
	enemy.health = 9999
	_step(run, 45)
	check(run.player.health < run.player.max_health, "player was hit; enemy is %.1f m away" % enemy.place.distance_to(run.player.place))
	run.free()

func test_shock_spreads_in_water() -> void:
	var run := _run()
	run.water = 1.5
	var street := _street(run)
	var one := run.spawn("scrapper", street)
	var two := run.spawn("scrapper", run.city.walk(street, Vector3(0.5, 0, 0)))
	run.shock(one, 10, run.player, 0)
	check(two.health < two.max_health, "wet neighbour is shocked")
	run.water = -4
	var three := run.spawn("scrapper", run.city.walk(street, Vector3(0, 0, 0.5)))
	run.shock(one, 1, run.player, 0)
	near(three.health, three.max_health, "dry neighbour is safe")
	run.free()

func test_seventh_chip_replaces_one() -> void:
	var run := _run()
	for id in Data.CHIPS.keys().slice(0, 6):
		check(run.take_chip(id), "slot for %s" % id)
	var extra: String = Data.CHIPS.keys()[7]
	check(not run.take_chip(extra), "no seventh slot")
	run.swap_chip(0, extra)
	same(run.chips.size(), 6, "still six")
	check(extra in run.chips, "new chip is in")
	run.free()

func test_a_chip_by_the_dock_does_not_stop_you_leaving() -> void:
	var run := _run()
	for id in Data.CHIPS.keys().slice(0, 6):
		run.take_chip(id)
	run.drop("chip", "contagion", run.player.place)
	run.complete()
	run.player.controls.use = true
	_step(run, 3)
	check(run.over and run.won, "left with a chip underfoot")
	run.free()

func test_salvage_counts_once_when_dying() -> void:
	var run := _run()
	run.pot = 100
	run.take_chip("overwatch")
	run.player.hurt(9999, null)
	run.player.hurt(9999, null)
	check(run.over and not run.won, "lost")
	same(run.result.salvage, 50, "half is kept")
	same(run.save.data.ghost, ["overwatch"], "the ghost carries the chip")
	run.clock.left = 0.001
	_step(run, 1)
	same(run.save.data.deaths, 1, "dies once")
	run.free()

func test_deal_splits_and_betrayal_does_not() -> void:
	var run := _run()
	var rival := run.add_rival("honest", 0)
	run.talk(rival, 0.0)
	same(rival.team, "diver", "accepted")
	run.pot = 100
	run.clock.tick(300)
	run.complete()
	run.escape()
	same(run.result.salvage, (100 + Run.BOUNTY) / 2, "even split")
	run.free()
	run = _run()
	rival = run.add_rival("honest", 0)
	rival.hurt(5, run.player)
	same(rival.team, "hunter", "shooting makes an enemy")
	run.talk(rival, 0.0)
	same(rival.team, "hunter", "no deal after that")
	run.free()

func test_the_people_in_a_dive_are_nobody_you_know() -> void:
	var run := _run({breach = {elapsed = 480.0, rivals = ["honest", "hothead"]}})
	run._free_prisoner(run.city.walk(run.player.place, Vector3(2, 0, 0)))
	var heard := []
	run.said.connect(func(words, _colour): heard.append(words))
	run.rival_wait = 0
	run.quiet = false
	run._tick_spawns(0.01)
	var met := run.bodies.filter(func(b): return b is Diver)
	check(met.size() >= 4, "%d divers" % met.size())
	var names := Data.PEOPLE.values().map(func(p): return p.name)
	for one in met:
		check(one.title not in names, "you hired %s, so they are not here" % one.title)
		same(one.look.kind, "raider" if one.team == "rival" else "diver", "the model of %s" % one.title)
	same(met.filter(func(b): return b.team == "rival" and b.title != "INVADER").size(), 0, "with a name")
	check(heard.any(func(m): return "INVASION" in m), "it says so")
	for one in met.filter(func(b): return b.team == "rival"):
		one.refused = 0
		run.talk(one, 0.0)
		same(one.title, "ALLY", "once you have a deal")
	run.done = true
	run.escape()
	same(run.save.data.people, ["moss"], "nobody moves in because you met them")
	run.free()

func test_freeing_someone_pays() -> void:
	var run := _run()
	run._free_prisoner(run.city.walk(run.player.place, Vector3(2, 0, 0)))
	var before := run.pot
	var liked: int = run.save.data.reputation
	run.done = true
	run.escape()
	same(run.pot - before, Run.RESCUE, "paid for the rescue")
	same(run.save.data.reputation, liked + 1, "and people hear about it")
	run.free()

func test_late_join_is_fair() -> void:
	var run := _run({breach = {elapsed = 480.0, rivals = ["greedy"]}})
	near(run.clock.left, 240, "clock already ran")
	same(run.level, 0, "no free levels")
	check(run.items.filter(func(i): return i.kind == "chest").size() <= 4, "most chests are gone")
	var rival: Diver = run.bodies.filter(func(b): return b is Diver and b.team == "rival")[0]
	run.talk(rival, 0.0)
	run.pot = 0
	run.clock.tick(120)
	run.complete()
	run.escape()
	check(run.result.salvage < Run.BOUNTY * 0.25, "late share is %d of %d" % [run.result.salvage, Run.BOUNTY])
	run.free()

func test_crew_falls_and_gets_up() -> void:
	var run := _run({save = {crew = ["stitcher"], team = ["stitcher"]}})
	var friend: Diver = run.crew[0]
	friend.hurt(9999, null)
	check(friend.alive and friend.down, "down, not dead")
	run.revive(friend)
	check(not friend.down, "back up")
	friend.hurt(9999, null)
	run.complete()
	run.escape()
	same(run.save.data.hurt, ["stitcher"], "left behind misses the next one")
	run.free()

func test_every_crew_order_works() -> void:
	for id in Data.CREW:
		var run := _run({save = {crew = [id], team = [id]}})
		for i in 4:
			_enemy(run, "scrapper", 5 + i)
		run.player.health = 40
		run.order_crew()
		_step(run, 2)
		check(run.crew[0].order_wait > 0, "%s used the ability" % id)
		run.free()

func test_possession_moves_the_enemy_and_ends() -> void:
	var run := _run()
	var enemy := _enemy(run, "gunner", 8)
	run.possess(enemy)
	same(run.player.puppet, enemy, "in control")
	run.player.controls.move = Vector2(0, 1)
	_step(run, 1)
	check(run.player.puppet == enemy, "still in control")
	enemy.hurt(9999, null)
	_step(run, 0.2)
	same(run.player.puppet, null, "back in your own body")
	run.free()

func test_every_boss_can_be_fought() -> void:
	for id in Data.BOSSES:
		var run := _run({breach = {boss = id}})
		_open(run)
		run.wake_boss()
		var boss: Boss = run.boss
		check(boss != null and boss.alive, "%s wakes" % id)
		boss.place = run.player.place
		run.player.max_health = 100000
		run.player.health = 100000
		_step(run, 14)
		check(run.player.health < 100000, "%s hurts the player" % id)
		boss.hurt(999999, run.player)
		check(run.done, "%s falling finishes the objective" % id)
		check(Data.BOSSES[id].power in run.new_powers, "%s drops its power" % id)
		_step(run, 1)
		run.free()

func test_every_event_and_deal_runs() -> void:
	for event in Data.EVENTS:
		var run := _run({breach = {event = event}, crowd = true})
		for id in Data.DEALS:
			run.accept_deal(id)
		_step(run, 4)
		run.free()

func test_each_quirk_and_power() -> void:
	for pair in Data.FUSIONS:
		var run := _run()
		run.player.guns = [Gun.new(Data.fuse(pair.get_slice("+", 0), pair.get_slice("+", 1)))]
		run.player.held = 0
		for i in 3:
			_enemy(run, "scrapper", 5 + i).stun = 99
		run.player.controls.fire = true
		_step(run, 2)
		run.free()
	for id in Data.POWERS:
		var run := _run({save = {power = id, powers = [id]}})
		_enemy(run, "scrapper", 4)
		run.use_power()
		check(run.power_wait > 0, "%s was used" % id)
		_step(run, 2)
		run.free()

func test_everyone_can_slide() -> void:
	var run := _run()
	_open(run)
	run.player.yaw = -PI / 2
	_step(run, 0.2)
	var tall := run.player.eyes().y
	var from := run.player.place
	run.player.controls.dash = true
	run.step(DT)
	_step(run, 0.25)
	check(run.player.place.x - from.x > 2.5, "slid %.1f m" % (run.player.place.x - from.x))
	check(run.player.eyes().y < tall - 0.3, "low to the ground")
	run.player.controls.dash = true
	run.step(DT)
	check(run.player.dash_wait > 0, "not again at once")
	_step(run, 1.0)
	near(run.player.eyes().y, tall, "and back up", 0.03)
	run.free()

func test_running_is_fast() -> void:
	var run := _run()
	_open(run)
	run.player.yaw = -PI / 2
	run.player.controls.move = Vector2(0, 1)
	_step(run, 1.0)
	check(run.player.place.x - 24.5 > 8, "ran %.1f m in a second" % (run.player.place.x - 24.5))
	run.free()

func test_aiming_steadies_the_gun() -> void:
	var run := _run()
	_open(run)
	var gun := Gun.new(Data.GUNS.ak47)
	var free := gun.width(run.build, 1.0, 0.0)
	check(gun.width(run.build, 1.0, 1.0) < free * 0.5, "aiming halves the spread")
	check(gun.width(run.build, 0.0, 0.0) < free, "and so does standing still")
	run.free()

func test_a_kill_up_close_heals() -> void:
	var run := _run()
	_open(run)
	run.player.health = 40
	_enemy(run, "scrapper", 3).hurt(999, run.player)
	var close := run.player.health
	check(close > 44, "close kill healed to %s" % close)
	run.player.health = 40
	_enemy(run, "scrapper", 20).hurt(999, run.player)
	check(run.player.health > 40 and run.player.health < close, "a far kill heals less: %s" % run.player.health)
	run.free()

func test_a_hostile_rival_counts_as_a_fight() -> void:
	var run := _run()
	for body in run.bodies.duplicate():
		if body is Enemy:
			run.remove(body)
	check(not run.fighting(), "quiet")
	var rival := run.add_rival("hothead", 0.0)
	rival.position = run.player.place + Vector3(3, 0, 0)
	rival.place = rival.position
	rival.team = "hunter"
	check(run.fighting(), "a hostile diver close by")
	run.free()

func test_nobody_stands_in_your_eyes() -> void:
	var run := _run()
	var friend := run.add_rival("greedy", 0.0)
	friend.team = "diver"
	var enemy := run.spawn("scrapper", run.player.place)
	enemy.stun = 9
	friend.stun = 9
	friend.place = run.player.place + Vector3(0.2, 0, 0)
	friend.position = friend.place
	for i in 40:
		run.step(0.033)
	for body in [friend, enemy]:
		var gap := Vector2(body.position.x - run.player.position.x, body.position.z - run.player.position.z).length()
		check(gap > 1.0, "%s is %.2f away" % [body.title, gap])
	run.free()

func test_a_turret_stays_where_you_put_it() -> void:
	var run := _run()
	run.place_turret(run.player.place + Vector3(0.6, 0, 0))
	var turret: Helper = run.turrets[0]
	var before := turret.place
	for i in 20:
		run.step(0.033)
	check(turret.place.distance_to(before) < 0.05, "moved %.2f" % turret.place.distance_to(before))
	run.free()

func test_the_leak_only_drips_where_you_see_it() -> void:
	var run := _run()
	run.event = "acid_rain"
	run.event_clock = 40
	for each in [[_street(run), true, "in the open bazaar"], [run.city.dock, false, "in the docks"]]:
		check(run.city.leaks(each[0]) == each[1], "drops %s" % each[2])
		run.player.place = each[0]
		var before: float = run.player.health
		run._tick_event(0.5)
		check((run.player.health < before) == bool(each[1]), "damage %s" % each[2])
	var wet := 0
	for tile in run.city.nodes.size():
		var spot := run.city.node_position(tile)
		wet += int(run.city.leaks(spot))
		if run.city.leaks(spot) and (run.city.covered(spot) or not run.city.leak.has_point(Vector2(spot.x, spot.z))):
			check(false, "it leaks through a roof at %s" % spot)
			break
	check(wet > 90, "a part worth walking around: %d" % wet)
	run.free()

func test_crouching_is_very_fast() -> void:
	var run := _run()
	_open(run)
	run.player.yaw = -PI / 2
	_step(run, 0.2)
	var eyes := run.player.eyes().y
	var tall := run.player.tall
	run.player.controls.crouch = true
	for i in 4:
		run.step(DT)
	check(run.player.eyes().y < eyes - 0.55, "down in an eighth of a second: %.2f" % run.player.eyes().y)
	check(run.player.tall < 1.25, "a shot at the head goes over: %.2f" % run.player.tall)
	var from := run.player.place
	run.player.controls.move = Vector2(0, 1)
	_step(run, 1.0)
	check(run.player.place.x - from.x > 5, "still quick on the feet: %.1f m" % (run.player.place.x - from.x))
	run.player.controls.move = Vector2.ZERO
	run.player.controls.crouch = false
	for i in 4:
		run.step(DT)
	near(run.player.eyes().y, eyes, "back up just as fast", 0.05)
	near(run.player.tall, tall, "and as tall as before", 0.01)
	run.free()

func test_nobody_stands_up_into_a_ceiling() -> void:
	var run := _run()
	_open(run)
	run.player.yaw = -PI / 2
	_step(run, 0.2)
	# A low beam across the street, two and a half metres ahead.
	var edge := int(run.player.place.x) + 3
	run.city.raise(Rect2i(edge, int(run.player.place.z) - 3, 6, 7), 1.35, 2.2, "metal")
	run.player.controls.move = Vector2(0, 1)
	_step(run, 1.0)
	check(run.player.place.x < edge, "too low to walk under: %.1f" % run.player.place.x)
	run.player.controls.crouch = true
	_step(run, 0.7)
	check(run.player.place.x > edge + 0.5, "crouched there is room: %.1f" % run.player.place.x)
	run.player.controls.move = Vector2.ZERO
	run.player.controls.crouch = false
	_step(run, 0.5)
	check(run.player.eyes().y < 1.35, "stays down under it")
	run.player.controls.move = Vector2(0, -1)
	_step(run, 1.0)
	run.player.controls.move = Vector2.ZERO
	_step(run, 0.3)
	check(run.player.eyes().y > 1.55, "and gets up outside: %.2f" % run.player.eyes().y)
	run.free()

func test_two_gun_slots_and_upgrades_for_more() -> void:
	var run := _run()
	_open(run)
	same(run.gun_slots(), 2, "slots at the start")
	same(run.player.guns.size(), 1, "one gun, and one slot to fill")
	for id in ["shotgun", "ak47"]:
		run._take_gun(id)
	same(run.player.guns.size(), 2, "the third gun takes the place of the one you hold")
	same(run.player.gun().data.name, Data.GUNS.ak47.name, "held")
	same(run.items.filter(func(i): return i.kind == "gun" and i.id == "shotgun").size(), 1, "and the old one lies on the ground")
	run.take_chip("holster")
	same(run.gun_slots(), 3, "slots with the chip")
	run._take_gun("deagle")
	same(run.player.guns.size(), 3, "three guns")
	run.swap_chip(0, "ricochet")
	same(run.player.guns.size(), 2, "no slot, no third gun")
	check(run.player.held < 2, "still holding something")
	same(run.items.filter(func(i): return i.kind == "gun" and i.id == "deagle").size(), 1, "it fell to the ground")
	run.save.data.augmentations = ["quick_hands", "third_gun"]
	run.refresh_build()
	same(run.gun_slots(), 3, "slots with the Third Arm")
	run.take_chip("holster")
	same(run.gun_slots(), 4, "both together")
	run.free()

func test_holding_the_key_swaps_guns_only_once() -> void:
	var run := _run()
	_open(run)
	run._take_gun("shotgun")
	run.drop("gun", "ak47", run.player.place)
	run.player.controls.use = true
	var changes := 0
	for i in 45:
		var before := run.player.gun()
		run.step(DT)
		changes += int(before != run.player.gun())
	same(changes, 1, "changes in a second and a half")
	same(run.player.gun().data.name, Data.GUNS.ak47.name, "the new one")
	run.player.controls.use = false
	_step(run, 0.1)
	run.player.controls.use = true
	_step(run, 0.5)
	same(run.player.gun().data.name, Data.GUNS.shotgun.name, "pressing again swaps back")
	run.free()

func test_guns_come_out_of_their_own_chests() -> void:
	var run := _run()
	var crates := run.items.filter(func(i): return i.kind == "crate")
	check(crates.size() >= 1, "there are weapon chests")
	check(crates[0].look.find_child("lid", true, false) != null, "with a lid")
	var found := {}
	for i in 60:
		run.player.guns = [Gun.new(Data.GUNS.glock)] as Array[Gun]
		var crate := run.add_item("crate", "", "Open", run.player.place, 1.0)
		run._finish_item(crate, run.player)
		var guns := run.items.filter(func(one): return one.kind == "gun")
		same(guns.size(), 1, "one gun")
		found[guns[0].id] = true
		run.remove_item(guns[0])
		var chest := run.add_item("chest", "", "Open", run.player.place, 1.0)
		run._finish_item(chest, run.player)
		check(not run.items.any(func(one): return one.kind == "gun"), "never in a common chest")
	var ids := found.keys()
	ids.sort()
	same(ids, ["ak47", "deagle", "shotgun"], "these three")
	run.free()

func test_the_boss_waits_in_its_arena() -> void:
	var run := _run()
	run.wake_boss()
	var boss := run.boss
	var arena := run.city.hall_at(run.city.spots.boss[0])
	same(run.city.hall_at(boss.place), arena, "it stands in the arena")
	_step(run, 5)
	check(not boss.awake, "and stays there while you are far away")
	check(run.goals()[0].words.begins_with("Find"), "the list says that you have to find it")
	run.player.place = run.city.walk(boss.place, Vector3(6, 0, 0))
	run.player.position = run.player.place
	_step(run, 0.2)
	check(boss.awake and boss.hunting, "until you come in")
	run.free()
	var other := _run()
	other.wake_boss()
	other.player.health = 1e9
	_step(other, 48)
	check(other.boss.awake, "it does not wait for ever")
	other.free()
