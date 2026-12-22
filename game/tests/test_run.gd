extends "res://tests/suite.gd"
const DT := 1.0 / 30.0

func _run(options := {}) -> Run:
	var save := Save.new("user://test_run.json")
	save.data = Save.DEFAULTS.duplicate(true)
	save.data.merge(options.get("save", {}), true)
	var run := Run.new()
	run.manual = true
	run.setup(save, {number = 7, objective = "reactor", boss = "warden", event = "calm", rivals = []}.merged(options.get("breach", {}), true))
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

## Moves the player to a street with open space ahead.
func _open(run: Run) -> void:
	for tile in range(City.WIDE * 8, City.WIDE * City.WIDE):
		var spot := run.city.node_position(tile)
		if spot.y == 0 and run.city.sees(spot + Vector3.UP * 0.5, spot + Vector3(14, 0.5, 0)) and run.city.sees(spot + Vector3.UP * 0.5, spot + Vector3(0, 0.5, 5)):
			run.player.place = spot
			run.player.position = spot
			return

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
		check(walker.place.y > -0.1 and walker.place.y < 40, "height %s" % walker.place)
		check(walker.place.x > 0 and walker.place.z > 0 and walker.place.x < City.SPAN and walker.place.z < City.SPAN, "inside the city")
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
	var hit := city.ray(Vector3(20, 60, 20), Vector3.DOWN, 100)
	check(hit.distance < 61, "the ground stops a ray")
	for i in 300:
		var from := city.node_position(city.rng.randi() % (City.WIDE * City.WIDE)) + Vector3.UP * 1.5
		var way := Vector3(city.rng.randf_range(-1, 1), 0, city.rng.randf_range(-1, 1)).normalized()
		var end: Vector3 = from + way * (city.ray(from, way, 60).distance - 0.05)
		check(city.top_under(end) <= end.y + 0.1, "ray ended inside a wall at %s" % end)
	run.free()

func test_enemies_reach_and_hurt_the_player() -> void:
	var run := _run()
	var enemy := run.spawn("scrapper", run.city.spots.main[0])
	enemy.hunting = true
	_step(run, 45)
	check(run.player.health < run.player.max_health, "player was hit; enemy is %.1f m away" % enemy.place.distance_to(run.player.place))
	run.free()

func test_shock_spreads_in_water() -> void:
	var run := _run()
	run.water = 1.5
	var street: Vector3 = run.city.spots.rival[0]
	var one := run.spawn("scrapper", street)
	var two := run.spawn("scrapper", run.city.walk(street, Vector3(0.5, 0, 0)))
	run.shock(one, 10, run.player, 0)
	check(two.health < two.max_health, "wet neighbour is shocked")
	run.water = -1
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
	var rival := run.add_rival("moss", 0)
	run.talk(rival, 0.0)
	same(rival.team, "diver", "accepted")
	run.pot = 100
	run.clock.tick(300)
	run.complete()
	run.escape()
	same(run.result.salvage, (100 + Run.BOUNTY) / 2, "even split")
	run.free()
	run = _run()
	rival = run.add_rival("moss", 0)
	rival.hurt(5, run.player)
	same(rival.team, "hunter", "shooting makes an enemy")
	run.talk(rival, 0.0)
	same(rival.team, "hunter", "no deal after that")
	run.free()

func test_late_join_is_fair() -> void:
	var run := _run({breach = {elapsed = 480.0, rivals = ["juno"]}})
	near(run.clock.left, 240, "clock already ran")
	same(run.level, 0, "no free levels")
	check(run.items.filter(func(i): return i.kind == "chest").size() <= 4, "most chests are gone")
	var rival: Diver = run.bodies.filter(func(b): return b is Diver and b.person == "juno")[0]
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
