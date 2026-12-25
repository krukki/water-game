extends "res://tests/suite.gd"
## Nothing hits you that you could not have seen or avoided.
const DT := 1.0 / 30.0

func _run() -> Run:
	var save := Save.new("user://test_fair.json")
	save.data = Save.DEFAULTS.duplicate(true)
	var run := Run.new()
	run.manual = true
	run.setup(save, {number = 7, objective = "reactor", boss = "warden", event = "calm", rivals = [], halls = ["BAZAAR", "THE SINK"]})
	tree.root.add_child(run)
	run.quiet = true
	for body in run.bodies.duplicate():
		if body is Enemy:
			run.remove(body)
	run.player.place = run.city.spot_in("BAZAAR", Vector3(24.5, 0, 12.5))
	run.player.position = run.player.place
	return run

func _step(run: Run, seconds: float) -> void:
	for i in int(seconds / DT):
		run.step(DT)

func test_who_reaches_you_swings_first() -> void:
	var run := _run()
	var enemy := run.spawn("scrapper", run.player.place + Vector3(6, 0, 0))
	enemy.awake = true
	enemy.hunting = true
	enemy.wait = -5
	var near := -1.0
	var raised := false
	var time := 0.0
	while run.player.health == run.player.max_health and time < 8:
		run.step(DT)
		time += DT
		if near < 0 and enemy.position.distance_to(run.player.position) < enemy.reach:
			near = time
		raised = raised or enemy.look.raising
	check(near > 0 and time < 8, "it comes and hits")
	check(time - near >= 0.25, "after %.2f s" % (time - near))
	check(raised, "you see the arm go up")
	run.free()

func test_who_sees_you_takes_aim_first() -> void:
	var run := _run()
	var enemy := run.spawn("gunner", run.player.place + Vector3(9, 0, 0))
	enemy.awake = true
	enemy.wait = -5
	var time := 0.0
	while run.bolts.is_empty() and time < 5:
		run.step(DT)
		time += DT
	check(time >= 0.3 and time < 3, "shoots after %.2f s" % time)
	run.free()

func test_a_shot_that_misses_does_not_hurt() -> void:
	var run := _run()
	var me := run.player
	var enemy := run.spawn("gunner", me.place + Vector3(12, 0, 0))
	enemy.stun = 99
	# It flies past your shoulder, most of a metre away.
	var from := me.chest() + Vector3(8, 0, 0.85)
	run.bolt(enemy, from, from + Vector3.LEFT, 10, 24)
	_step(run, 0.8)
	same(me.health, me.max_health, "past the shoulder")
	from = me.chest() + Vector3(8, 0, 0.2)
	run.bolt(enemy, from, from + Vector3.LEFT, 10, 24)
	_step(run, 0.8)
	check(me.health < me.max_health, "into the arm")
	run.free()

## Even when the game is slow, nothing flies through anyone.
func test_a_fast_shot_does_not_skip_you() -> void:
	var run := _run()
	var me := run.player
	var enemy := run.spawn("gunner", me.place + Vector3(12, 0, 0))
	enemy.stun = 99
	for i in 12:
		me.health = me.max_health
		run.bolt(enemy, me.chest() + Vector3(5 + 0.13 * i, 0, 0), me.chest(), 10, 44)
		for k in 8:
			run.step(0.05)
		check(me.health < me.max_health, "from %.2f m" % (5 + 0.13 * i))
	run.free()

## A wall between you and a blast holds it back.
func test_walls_hold_back_a_blast() -> void:
	var run := _run()
	var me := run.player
	var open := me.place + Vector3(3, 0, 0)
	run.blast(open, 6, 20, null)
	check(me.health < me.max_health, "in the open")
	var behind := Vector3.INF
	for node in run.city.count():
		var at := run.city.node_position(node)
		for way: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
			var other := at + way * 3
			var there := run.city.node_position(run.city.node_at(other))
			if run.city.home[node] >= 0 and there.distance_to(other) < 0.8 and not run.city.sees(at + Vector3.UP, there + Vector3.UP * 1.62) and not run.city.sees(at + Vector3.UP * 0.6, there + Vector3.UP) and not run.city.sees(at + Vector3.UP * 1.7, there + Vector3.UP * 1.62):
				me.place = there
				behind = at
				break
		if behind != Vector3.INF:
			break
	check(behind != Vector3.INF, "there is a wall somewhere")
	me.position = me.place
	me.health = me.max_health
	run.blast(behind, 6, 20, null)
	same(me.health, me.max_health, "behind the wall")
	run.free()

## A group comes from out of sight, and never from right next to you, also when the alarm rang there.
func test_nobody_appears_next_to_you() -> void:
	var run := _run()
	var me := run.player
	var many := 0
	for i in 40:
		me.place = run.city.node_position(run.city.node_at(run.city.spots.chest[i % run.city.spots.chest.size()]))
		me.position = me.place
		var before := run.bodies.duplicate()
		run.call_group_in(4, true, me.place + run.scatter(18) * Vector3(1, 0, 1))
		for body in run.bodies.duplicate():
			if body in before:
				continue
			many += 1
			var gap: float = body.place.distance_to(me.place)
			check(gap > 9, "%.1f m away" % gap)
			check(gap > 25 or not run.city.sees(me.eyes(), body.place + Vector3.UP * 1.3), "in plain sight, %.1f m away" % gap)
			run.remove(body)
	check(many > 60, "%d came" % many)
	run.free()

## A boss that falls while its anchors are still in the air.
func test_anchors_outlive_their_boss() -> void:
	var run := _run()
	run.wake_boss()
	run.boss.second = true
	run.arena.drop_anchors(run.boss, 3)
	run.player.max_health = 9999
	run.player.health = 9999
	run.remove(run.boss)
	await tree.process_frame
	await tree.process_frame
	_step(run, 2.5)
	same(run.arena.fires.size(), 3, "every anchor lands, and burns")
	_step(run, 12)
	same(run.arena.anchors.size(), 0, "and goes again")
	run.free()

## Many Welders at once used to heal a boss faster than a gun could hurt it.
func test_several_welders_heal_a_boss_no_faster_than_one() -> void:
	var healed := []
	for many: int in [1, 4]:
		var run := _run()
		run.wake_boss()
		run.boss.place = run.player.place + Vector3(6, 0, 0)
		run.boss.position = run.boss.place
		run.boss.health = run.boss.max_health * 0.6
		var before: float = run.boss.health
		var welders := []
		for i in many:
			var welder: Welder = run.spawn("welder", run.boss.place + Vector3(3, 0, i - 2))
			welder.awake = true
			welder.friend = run.boss
			welder.target = run.player
			welders.append(welder)
		for i in 60:
			for welder: Welder in welders:
				welder._fight(DT)
		healed.append(run.boss.health - before)
		run.free()
	check(healed[0] > 1, "one does heal it")
	near(healed[1], healed[0], "four are no worse", healed[0] * 0.05)
