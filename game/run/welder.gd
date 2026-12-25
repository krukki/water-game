class_name Welder
extends Enemy
## Stays behind the others, closes their wounds and welds plates on them. Shoot it first.

const ARM := 13.0
const HEALS := 0.16
## How much of someone's health a plate can take, and how much of it is welded on each second.
const PLATE := 0.6
const WELDS := 0.2

var friend: Enemy
var spark := 0.0

func _notice() -> void:
	super()
	friend = null
	var best := 0.0
	for other in run.bodies:
		if other is not Enemy or other == self or not other.alive or other is Welder or other is MineCrab or other.side() != side():
			continue
		var gap := other.position.distance_to(position)
		if gap > ARM + 9 or not run.city.sees(chest(), other.chest()):
			continue
		# Who fights and is worse off comes first.
		var need: float = 1 - other.health / other.max_health + 0.7 * (1 - other.plate / _most(other)) + (0.5 if other.awake else 0.0) + (0.6 if other is Boss else 0.0) - gap / 40
		if need > best and (other.health < other.max_health or other.plate < _most(other)):
			best = need
			friend = other

func _most(other: Enemy) -> float:
	return other.max_health * (PLATE if other is not Boss else 0.05)

## How many of them work on the same one. A boss heals no faster with five than with one, or no gun could ever beat it.
func _at_work() -> int:
	return maxi(1, run.bodies.filter(func(other): return other is Welder and other.alive and other.awake and other.friend == friend and other.position.distance_to(friend.position) <= ARM).size())

func aiming_at() -> Body:
	if friend and is_instance_valid(friend) and friend.alive and awake:
		return friend
	return super()

func _fight(delta: float) -> void:
	if friend == null or not is_instance_valid(friend) or not friend.alive:
		super(delta)
		return
	var gap := friend.position.distance_to(position)
	turn_to(friend.position)
	if gap > ARM:
		go_to(friend.place, delta, ARM * 0.6)
		return
	var to_target := target.position.distance_to(position)
	if to_target < 8:
		# Never in front.
		step_along(((place - target.place) * Vector3(1, 0, 1)).normalized(), delta)
		turn_to(friend.position)
	elif gap > 6:
		go_to(friend.place, delta, 5)
		turn_to(friend.position)
	var big := 0.03 / _at_work() if friend is Boss else 1.0
	run.meet("welder")
	friend.heal(friend.max_health * HEALS * delta * big)
	friend.weld(friend.max_health * WELDS * delta * big, _most(friend))
	spark -= delta
	if spark <= 0:
		spark = 0.13
		run.fx.lightning(look.muzzle(), friend.chest() + run.scatter(0.25), glow, 0.17, 0.055)
		run.fx.burst(friend.chest() + run.scatter(0.3), Color(1, 0.8, 0.4), 2)
		Sfx.play("weld", position)
