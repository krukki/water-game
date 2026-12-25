class_name Eel
extends Enemy
## It lives in the canals, and swims through the halls once the sea is in. It never leaves the water.

## How deep the water must be for it.
const NEEDS := 0.55
const HERE := 26.0

var home := Vector3.ZERO
var round_wait := 0.0
var going := Vector3.ZERO
var dry := 0.0
var growl := 0.0

## Seconds that it keeps to the bottom, after a hit from someone it cannot reach.
var hiding := 0.0

func wake() -> void:
	awake = true

func soften(amount: float, from: Body, head: bool) -> float:
	if target == null:
		hiding = 3
	return super(amount, from, head)

func swims_at(there: Vector3) -> bool:
	return run.water - there.y > NEEDS

func wet() -> bool:
	return true

## Someone is prey only while they stand in the water, or right at the edge of it.
func _notice() -> void:
	var best := INF
	target = null
	for other in run.bodies:
		if not other.alive or other.down or not run.hostile(self, other) or other is Eel:
			continue
		var gap := other.position.distance_to(position)
		if gap > HERE or gap > best or run.water - other.place.y < 0.25 and gap > 2.6:
			continue
		if not run.city.sees(chest(), other.chest()):
			continue
		best = gap
		target = other
	sees_target = target != null
	if target:
		if not awake and growl <= 0:
			growl = 6
			Sfx.play("eel", position)
		awake = true
		if target == run.player:
			run.meet("eel")

func tick(delta: float) -> void:
	growl -= delta
	if home == Vector3.ZERO:
		home = place
	if swims_at(place):
		dry = 0
	else:
		# The water left it behind. It does not last long.
		dry += delta
		stun = maxf(stun, 0.2)
		if dry > 1:
			health -= max_health * 0.25 * delta
			if health <= 0 and alive:
				fall(null)
				return
	super(delta)
	hiding -= delta
	if stun <= 0 and alive and target == null and not puppet_of:
		if hunting and swims_at(run.player.place):
			go_to(run.player.place, delta, 2)
			return
		awake = false
		_roam(delta)

func _roam(delta: float) -> void:
	round_wait -= delta
	if round_wait <= 0:
		round_wait = run.rng.randf_range(2, 5)
		going = place + Vector3(run.rng.randf_range(-7, 7), 0, run.rng.randf_range(-7, 7))
	var way := (going - place) * Vector3(1, 0, 1)
	if way.length() > 0.5:
		var before := place
		step_along(way.normalized() * 0.4, delta)
		if before.distance_to(place) < 0.0005:
			round_wait = 0

func _fight(delta: float) -> void:
	var way := (target.place - place) * Vector3(1, 0, 1)
	look.raising = way.length() < reach + 2.5 and wait < 0.4
	if way.length() < reach and absf(target.place.y - position.y) < 2.4:
		turn_to(target.position)
		if wait <= 0:
			wait = every * run.rng.randf_range(0.9, 1.2)
			look.strike()
			# The bite may end it all, and then there is no target any more.
			var prey := target
			prey.hurt(damage, self)
			if prey.alive and prey.wet() and run.rng.randf() < 0.35:
				prey.stun = maxf(prey.stun, 0.35)
				run.fx.burst(prey.chest(), glow, 8)
				Sfx.play("zap", position, 0.6)
			Sfx.play("eel_bite", position)
		return
	wait = maxf(wait, READY)
	step_along(way.normalized(), delta)

func pace() -> float:
	return speed * (0.5 if slowed > 0 else 1.0)

func step_along(way: Vector3, delta: float) -> void:
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2]:
		var next := run.city.walk(place, way.rotated(Vector3.UP, turn) * pace() * delta)
		if next.distance_to(place) > 0.0005 and swims_at(next):
			stride += next.distance_to(place)
			heading = atan2(place.x - next.x, place.z - next.z)
			place = next
			return

## Just under the surface, or lower when who it hunts is lower.
func settle(delta: float) -> void:
	super(delta)
	var top := run.water - 0.42
	var goal := top + 0.10 * sin(stride * 0.7 + place.x)
	if target and is_instance_valid(target) and target.position.y < top - 0.8:
		goal = target.position.y + 0.6
	elif hiding > 0:
		goal = place.y + 0.4
	deep = lerpf(deep, goal - 0.30, minf(1, 5 * delta)) if deep > -90 else goal - 0.30
	position.y = maxf(place.y, deep)

var deep := -99.0
