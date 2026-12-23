class_name Boss
extends Enemy
## The district's boss. It works through a list of attacks, each with a warning first.

var id := ""
var attacks: Array
var step := 0
var windup := 0.0
var doing := ""
var aim := Vector3.ZERO
var rage := false
var charge_left := 0.0
## How long it waits in its arena before it comes for you.
var patience := 45.0

func rise(which: String, danger: float) -> void:
	var from: Dictionary = Data.BOSSES[which]
	id = which
	kind = "boss"
	title = from.name
	max_health = from.health * (1.0 + 0.5 * danger)
	health = max_health
	damage = 15.0 * (0.7 + 0.3 * danger)
	speed = from.speed
	radius = 0.45 * from.size
	tall = 1.8 * from.size
	glow = from.glow
	attacks = from.attacks
	reach = 24
	worth = 150
	wait = 2.5

func _fight(delta: float) -> void:
	if not rage and health < max_health * 0.4:
		rage = true
		run.say("%s is furious" % title, glow)
	if charge_left > 0:
		charge_left -= delta
		var before := place
		for i in 3:
			step_along((aim - place).normalized() * Vector3(1, 0, 1), delta)
		for other in run.bodies:
			if run.hostile(self, other) and other.alive and other.position.distance_to(position) < radius + 1.4:
				other.hurt(damage * 1.6, self)
				other.push = (other.place - place).normalized() * 14
				charge_left = 0
		if before.distance_to(place) < 0.01 or place.distance_to(aim) < 1:
			charge_left = 0
		return
	look.raising = windup > 0
	if windup > 0:
		windup -= delta
		turn_to(aim if doing == "charge" else target.position)
		if windup <= 0:
			_let_go()
		return
	if wait <= 0:
		doing = attacks[step % attacks.size()]
		step += 1
		if doing == "slam" and target.position.distance_to(position) > 9:
			doing = "charge" if "charge" in attacks else "bolts"
		windup = 0.9 if not rage else 0.65
		aim = target.place
		if doing == "slam":
			run.fx.ring(place, 7, glow, windup)
		elif doing == "snipe":
			run.fx.beam(chest(), target.chest(), glow, windup)
		elif doing == "surge_water":
			run.fx.ring(place, 16, glow, windup)
		Sfx.play("charge", position)
		return
	if target.position.distance_to(position) > 8 or not sees_target:
		go_to(target.place, delta, 6)
	else:
		turn_to(target.position)

func _let_go() -> void:
	look.strike()
	look.recoil()
	wait = (2.0 if not rage else 1.1) * run.rng.randf_range(0.8, 1.2)
	match doing:
		"bolts":
			for i in range(-3, 4):
				var way := (target.chest() - chest()).rotated(Vector3.UP, i * 0.13)
				run.bolt(self, chest(), chest() + way, damage * 0.7, 21)
		"slam":
			run.blast(place, 7, damage * 1.8, self)
		"surge_water":
			run.fx.burst(position, glow, 30)
			for other in run.bodies.duplicate():
				if run.hostile(self, other) and other.position.distance_to(position) < 16 and (other.wet() or other.position.distance_to(position) < 6):
					run.shock(other, damage * 1.3, self, 0)
		"summon":
			for i in 7 if rage else 5:
				var friend := run.spawn("skimmer", place)
				friend.team = team
				friend.hunting = true
		"blind":
			run.blind_divers(place, 26, 2.6)
		"charge":
			charge_left = 1.3
		"snipe":
			var way := (target.chest() - chest()).normalized()
			run.fx.tracer(chest(), target.chest(), glow)
			if sees_target and run.city.sees(chest(), target.chest()) and way.dot(facing()) > 0.5 and target.moved < 7.5:
				target.hurt(damage * 2.4, self)
		"blink":
			run.fx.burst(position, glow, 20)
			for i in 12:
				var spot := target.place + run.scatter(11)
				var node := run.city.node_at(Vector3(spot.x, target.place.y, spot.z))
				if run.city.node_position(node).distance_to(target.place) > 4:
					place = run.city.node_position(node)
					break
			run.fx.burst(place + Vector3.UP, glow, 20)

func soften(amount: float, _from: Body, _head: bool) -> float:
	return amount * (0.6 if stun > 0 else 1.0)

func tick(delta: float) -> void:
	stun = minf(stun, 0.5)
	turned = 0
	if not awake:
		patience -= delta
		var arena := run.city.hall_at(place)
		if patience <= 0 or health < max_health or (absf(run.player.place.x - place.x) < 30 and run.city.hall_at(run.player.place) == arena):
			wake()
			hunting = true
	super(delta)
