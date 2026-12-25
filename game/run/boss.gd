class_name Boss
extends Enemy
## The district's boss. It works through a list of attacks, each with a warning first.

var id := ""
var attacks: Array
var step := 0
var windup := 0.0
var doing := ""
var aim := Vector3.ZERO
## From half its health on it has a second form: one more attack, and a changed arena.
var second := false
const TURNING := 1.7
var turning := 0.0
## Where it woke up.
var home := Vector3.ZERO
## When it woke up.
var woken := 0.0
var charge_left := 0.0
## How long it waits in its arena before it comes for you.
var patience := 45.0

func rise(which: String, danger: float, part := 1.0) -> void:
	var from: Dictionary = Data.BOSSES[which]
	id = which
	kind = "boss"
	title = from.name
	max_health = from.health * (1.0 + 0.5 * danger) * part
	health = max_health
	damage = 15.0 * (0.75 + 0.36 * danger)
	speed = from.speed
	radius = 0.45 * from.size
	tall = 1.8 * from.size
	glow = from.glow
	attacks = from.attacks
	reach = 24
	worth = 150
	wait = 2.5

func _fight(delta: float) -> void:
	if not second and health < max_health * 0.5:
		_change()
	if turning > 0:
		turning -= delta
		look.raising = true
		turn_to(target.position)
		if turning <= 0:
			look.strike()
			run.blast(place, 6, damage * 0.8, self)
			wait = 0.6
		return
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
		windup = 0.9 if not second else 0.7
		aim = target.place
		if doing == "slam":
			run.fx.ring(run.arena.dry(place), 7, glow, windup)
		elif doing == "snipe":
			run.fx.beam(chest(), target.chest(), glow, windup)
		elif doing == "tide":
			run.fx.ring(run.arena.dry(place), 3, glow, windup)
			run.fx.ring(run.arena.dry(place) + Vector3.UP * 0.5, 2.5, glow, windup)
		elif doing == "surge_water":
			run.fx.ring(run.arena.dry(place), 16, glow, windup)
		Sfx.play("charge", position)
		return
	if target.position.distance_to(position) > 8 or not sees_target:
		# With a wall in between, near is not near enough.
		go_to(target.place, delta, 6.0 if sees_target else 1.5)
	else:
		turn_to(target.position)

## Half of it is gone, and the rest is worse.
func _change() -> void:
	var from: Dictionary = Data.BOSSES[id].second
	second = true
	turning = TURNING
	windup = 0
	charge_left = 0
	step = 0
	title = from.name
	# After every two old attacks comes a new one.
	var mixed := []
	var more := 0
	for i in maxi(attacks.size(), from.attacks.size() * 2):
		if i % 2 == 0:
			mixed.append(from.attacks[more % from.attacks.size()])
			more += 1
		mixed.append(attacks[i % attacks.size()])
	attacks = mixed
	look.mark(glow.lightened(0.35))
	run.fx.ring(run.arena.dry(place), 9, glow, 0.8)
	run.fx.burst(chest(), glow, 50)
	run.fx.rays(chest(), glow, 16, 7)
	run.shake = maxf(run.shake, 0.9)
	run.say("%s: \"%s\"" % [Lang.t(title), Lang.t(from.line)], glow)
	run.say(from.tip, Color(1, 1, 1))
	Sfx.play("change", position)

func _let_go() -> void:
	look.strike()
	look.recoil()
	wait = (2.0 if not second else 1.2) * run.rng.randf_range(0.8, 1.2)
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
			for i in mini(7 if second else 5, Run.MOST_BODIES - run.bodies.size()):
				var friend := run.spawn("skimmer", place)
				friend.team = team
				friend.hunting = true
		"blind":
			run.blind_divers(place, 26, 2.6)
		"charge":
			charge_left = 1.3
		"tide":
			run.arena.tide(self)
			run.arena.tide(self, 0.95)
			Sfx.play("tide", position)
			wait += 1.2
		"sweep":
			run.arena.sweep(self)
			wait = 4.4
		"anchors":
			run.arena.drop_anchors(self, 6)
			wait += 0.8
		"feathers":
			run.arena.feathers(self, 11)
			Sfx.play("feather", position)
			wait += 1.2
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
	return _on_plate(amount * (0.6 if stun > 0 else 1.0) * (0.25 if turning > 0 else 1.0))

## Its own flood does not hold it back.
func pace() -> float:
	return speed * (0.5 if slowed > 0 else 1.0)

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
