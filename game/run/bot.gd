class_name Bot
## Plays the player's part, for tests and pictures.

var run: Run
var doing := ""
## A tough bot cannot be killed. Used to check that every map can be finished.
var tough := false
## An idle bot leaves the controls to the test.
var idle := false
var stuck := 0.0
var last := Vector3.ZERO
var wander := 0.0
var pressed := false
var careful := 0.0
var errand: Item
var decided := 0.0

func _init(where: Run) -> void:
	run = where

func play(delta: float) -> void:
	if idle:
		return
	var me := run.player
	me.controls.move = Vector2.ZERO
	me.controls.fire = false
	me.controls.use = false
	me.controls.aim = false
	if me.puppet:
		me.controls.move = Vector2(0, 1)
		return
	var foe := _nearest_foe()
	if foe:
		var aim := foe.position + Vector3.UP * foe.tall * 0.65 + run.scatter(0.25)
		me.look_at_point(aim)
		me.controls.aim = foe.place.distance_to(me.place) > 14
		# Guns that are not automatic need the trigger let go between shots.
		pressed = not pressed
		me.controls.fire = pressed or me.gun().data.automatic
		if me.health < me.max_health * 0.6 or run.enemies_near(me.place, 15).size() > 3:
			run.order_crew()
			run.use_power()
	if run.turrets.is_empty() and foe and foe.place.distance_to(me.place) < 16:
		run.place_turret(run.in_front(me.place, me.facing(), 1))
	if not tough:
		# Give ground to whoever is close, and rest when hurt, like a careful person.
		if foe and foe.place.distance_to(me.place) < 9:
			doing = "backing off"
			me.controls.move = Vector2(1 if fmod(run.clock.elapsed(), 3) < 1.5 else -1, -1)
			me.controls.dash = foe.place.distance_to(me.place) < 4
			return
		if foe == null and me.health < me.max_health * 0.48 and not run.clock.broken():
			doing = "resting"
			return
	# Between two things that are equally near, it makes up its mind, and only thinks again after a while.
	var nearest := run.errand_for(me)
	decided += delta
	if errand == null or not is_instance_valid(errand) or errand.done or not run.usable(errand) or nearest == null or (nearest.kind != errand.kind and (decided > 20 or nearest.kind == "dock")):
		errand = nearest
		decided = 0
	var goal := errand
	if goal == null:
		doing = "waiting"
		if run.boss and run.boss.alive:
			doing = "fighting the boss"
			_go(run.boss.place, delta, 13.0 if run.city.sees(me.eyes(), run.boss.chest()) else 1.5)
		elif run.guard_spot != Vector3.ZERO:
			_go(run.guard_spot, delta, 4)
		return
	doing = goal.label
	if _go(goal.position, delta, 1.7):
		me.look_at_point(goal.position + Vector3.UP * 0.6)
		me.controls.use = goal.kind not in Item.QUICK or not run.used_last

func _nearest_foe() -> Body:
	var best: Body = null
	var near := 32.0
	for other in run.bodies:
		if other.alive and not other.down and run.hostile(run.player, other):
			var gap := other.position.distance_to(run.player.position)
			if gap < near and run.city.sees(run.player.eyes(), other.chest()):
				near = gap
				best = other
	return best

func _go(goal: Vector3, delta: float, near: float) -> bool:
	var me := run.player
	var flat := Vector2(goal.x - me.place.x, goal.z - me.place.z)
	if flat.length() < near and absf(goal.y - me.place.y) < 2.5:
		return true
	var here := run.city.node_at(me.place)
	var end := run.city.node_at(goal)
	var target := goal
	if here != end:
		var steps := run.steps_to(end, me)
		if steps.is_empty():
			return false
		# After getting stuck, go from tile to tile instead of cutting corners.
		target = run.city.ahead(steps, here, me.place) if careful <= 0 else run.city.node_position(run.city.next_step(steps, here))
	var way := target - me.place
	way.y = 0
	way = way.normalized()
	careful -= delta
	stuck += delta
	if me.place.distance_to(last) > 1.2:
		last = me.place
		stuck = 0
	if stuck > 1:
		stuck = 0
		if careful > 0:
			wander = 0.5
			me.controls.jump = true
		careful = 3
	if wander > 0:
		wander -= delta
		way = way.rotated(Vector3.UP, 1.3)
	var ahead := me.facing()
	me.controls.move = Vector2(way.dot(ahead.cross(Vector3.UP)), way.dot(ahead))
	return false
