class_name Enemy
extends Body
## The city's people and machines.

var kind := ""
var damage := 8.0
## How far ahead of you it aims while you run, from 0 to 1. The more dangerous the city, the better they are at it.
var lead := 0.0
var reach := 2.0
var every := 1.0
var wait := 0.5
var awake := false
var hunting := false
var flies := false
var shield := false
var target: Body
var think := 0.0
var sees_target := false
var strafe := 1.0
var worth := 5.0
var salvage := 1.0
## Counts up to the next time that it makes room for the others.
var spread := 0
## Seconds that have gone by while it slept out of sight.
var slept := 0.0
## What a Welder has put on it. It takes the hits first.
var plate := 0.0

## A Mine Crab never does more than this, so that one alone cannot kill whoever is whole.
const WORST_BLAST := 72.0
const PLATED := Color(0.75, 0.95, 1)
## Seconds between the moment that someone could hit you, and the first time that they do.
const READY := 0.38

static func make(what: String) -> Enemy:
	match what:
		"welder": return Welder.new()
		"mine_crab": return MineCrab.new()
		"eel": return Eel.new()
	return Enemy.new()

## How much more it takes, and how much harder it hits, as the danger grows.
static func toughness(danger: float) -> float:
	return 0.7 + 0.35 * danger

static func strength(danger: float) -> float:
	return 0.28 + 0.44 * danger

func become(what: String, danger: float) -> void:
	var from: Dictionary = Data.ENEMIES[what]
	kind = what
	title = from.name
	max_health = from.health * toughness(danger) / Data.CROWD
	health = max_health
	damage = from.damage * strength(danger) / Data.CROWD
	if kind == "mine_crab":
		damage = minf(damage, WORST_BLAST)
	lead = clampf((danger - 1.2) * 0.2, 0, 0.8)
	speed = from.speed * run.rng.randf_range(0.92, 1.08)
	reach = from.reach
	every = from.every
	flies = from.get("flies", false)
	shield = from.get("shield", false)
	radius = 0.45 * from.size
	tall = from.get("tall", 1.8 * from.size if not flies else 0.9)
	glow = from.glow
	worth = from.surge / Data.CROWD
	salvage = from.salvage / Data.CROWD
	think = run.rng.randf() * 0.4
	strafe = -1.0 if run.rng.randf() < 0.5 else 1.0

func tick(delta: float) -> void:
	super(delta)
	wait -= delta
	think -= delta
	if think <= 0:
		think = 0.35
		_notice()
	if stun <= 0 and awake:
		if puppet_of:
			pass
		elif target and target.alive and not target.down:
			_fight(delta)
		elif hunting:
			go_to(run.player.place, delta, 2)
	settle(delta)

## Whoever sleeps far from everyone needs no thinking in every single frame. Gives the time it has to make up for, or 0.
func sleep_on(delta: float) -> float:
	slept += delta
	if not awake and slept < 0.1 and push.length_squared() < 0.01 and run.rest_of(self) > 0.2:
		return 0.0
	var all := slept
	slept = 0
	return all

func aiming_at() -> Body:
	return target if awake and target and is_instance_valid(target) and target.alive else null

func _notice() -> void:
	var best := INF
	var saw := sees_target
	target = null
	for other in run.bodies:
		if not other.alive or other.down or not run.hostile(self, other):
			continue
		var gap := other.position.distance_to(position) / other.pull()
		if gap < best:
			best = gap
			target = other
	# The core shines through the whole hall.
	if run.carrying and target == run.player and not hunting and position.distance_to(target.position) < Run.SHINES:
		hunting = true
	sees_target = target != null and best < 70 and run.city.sees(chest(), target.chest())
	if sees_target and not saw:
		wait = maxf(wait, READY)
	if sees_target and target == run.player and best < 24:
		run.meet(kind)
	if not awake and (hunting or (best < 23 and sees_target) or best < 5):
		wake()

func wake() -> void:
	if awake:
		return
	awake = true
	if not flies:
		Sfx.play("shout", position)
	for other in run.bodies:
		if other is Enemy and not other.awake and other.team == team and other.place.distance_to(place) < 12:
			other.awake = true

func _fight(delta: float) -> void:
	var gap := target.position.distance_to(position)
	look.raising = gap < reach + 1 and wait < READY
	if not hunting and gap > 60:
		return
	if gap < reach and (sees_target or reach < 3):
		turn_to(target.position)
		if wait <= 0:
			wait = every * run.rng.randf_range(0.85, 1.25)
			_strike()
		elif reach > 3:
			var way := (target.place - place).cross(Vector3.UP).normalized() * strafe
			var before := place
			step_along(way * 0.45, delta)
			turn_to(target.position)
			if before.distance_to(place) < 0.001:
				strafe = -strafe
	else:
		# Nobody hits in the same moment in which they reach you or see you.
		wait = maxf(wait, READY)
		# Near enough to shoot is not near enough when something is in between.
		go_to(target.place, delta, reach * 0.8 if sees_target else 1.5)
	spread += 1
	if spread % 3 == 0:
		_spread_out(delta * 3)

func _spread_out(delta: float) -> void:
	for other in run.bodies:
		if other != self and other is Enemy and absf(other.place.x - place.x) < 0.9 and absf(other.place.z - place.z) < 0.9:
			var away := place - other.place
			away.y = 0
			if away.length_squared() < 0.0001:
				away = Vector3(strafe, 0, 0.3)
			place = run.city.walk(place, away.normalized() * delta * 1.6)
			return

func _strike() -> void:
	look.raising = false
	if reach < 3:
		look.strike()
		if blind <= 0 or run.rng.randf() < 0.3:
			target.hurt(damage, self)
			Sfx.play("slash", position, 0.6)
		return
	look.recoil()
	run.fx.burst(look.muzzle(), glow, 2)
	var shots := 3 if kind == "enforcer" else 1
	var fast := 24.0 if kind != "skimmer" else 19.0
	# To where you will be, not to where you are. Whoever changes direction still gets away.
	var ahead := run.player.drift * chest().distance_to(target.chest()) / fast * lead if target == run.player else Vector3.ZERO
	for i in shots:
		run.bolt(self, chest(), target.chest() + ahead + run.scatter(0.35 + (3.0 if blind > 0 else 0.0) + i * 0.5), damage / shots, fast)
	Sfx.play("bolt", position, 0.5)

func settle(delta: float) -> void:
	super(delta)
	if flies:
		position.y = maxf(place.y, run.water) + 2.4 + sin(stride + place.x) * 0.25
		if run.city.covered(place):
			position.y = minf(position.y, place.y + 2.8)

func wet() -> bool:
	return not flies and super()

func weld(more: float, most: float) -> void:
	if plate <= 0 and look:
		look.mark(PLATED)
	plate = minf(plate + more, most)

## What is left of a hit after the plate.
func _on_plate(amount: float) -> float:
	if plate <= 0:
		return amount
	var held := minf(plate, amount)
	plate -= held
	run.fx.burst(chest(), PLATED, 3)
	if plate <= 0:
		look.mark(glow)
		run.fx.ring(chest(), 1.2, PLATED, 0.25)
		run.fx.fountain(chest(), PLATED, 9)
		Sfx.play("plate", position)
	return amount - held

func soften(amount: float, from: Body, _head: bool) -> float:
	wake()
	return _on_plate(_behind_shield(amount, from))

func _behind_shield(amount: float, from: Body) -> float:
	if shield and from and stun <= 0 and facing().dot((from.position - position).normalized()) > 0.45:
		run.fx.burst(chest() + facing(), glow, 3)
		return amount * 0.3
	return amount
