class_name Body
extends Node3D
## Anyone or anything in a Breach that can be hit.
## Teams: "diver" is the player's side, "city" and "gang" are enemies,
## "rival" is a diver who has not decided, "hunter" is one who has.

var run: Run
var team := "city"
var title := ""
var health := 100.0
var max_health := 100.0
var radius := 0.45
var tall := 1.8
var speed := 4.0
var alive := true
var down := false
var glow := Color.WHITE
## Where they stand. The drawn position floats above this in deep water.
var place := Vector3.ZERO
var push := Vector3.ZERO
var heading := 0.0
var stun := 0.0
var blind := 0.0
var turned := 0.0
var marked := 0.0
var slowed := 0.0
var hacked := 0.0
## Seconds left on fire, and until it hurts again.
var burning := 0.0
var burn_wait := 0.0
## What kind of hit this is: heavy, blast, head, shock, or nothing special. It decides how they fall.
var blow := ""
var puppet_of: Player
var look: Rig
var stride := 0.0
## Metres moved each second, smoothed.
var moved := 0.0
var last_place := Vector3.ZERO
var waypoint := Vector3.ZERO
var look_wait := 0.0
var last_steps := PackedInt32Array()
## Seconds since the limbs last moved.
var owed := 0.0

## How strongly enemies are drawn to them.
func pull() -> float:
	return 1.0

func side() -> String:
	return "diver" if turned > 0 or puppet_of else team

func chest() -> Vector3:
	return position + Vector3.UP * tall * 0.6

func facing() -> Vector3:
	return Vector3(-sin(heading), 0, -cos(heading))

func wet() -> bool:
	return place.y < run.water - 0.1 or run.in_puddle(place)

func tick(delta: float) -> void:
	moved = lerpf(moved, place.distance_to(last_place) / maxf(delta, 0.001), minf(1, 6 * delta))
	last_place = place
	stun = maxf(0, stun - delta)
	blind = maxf(0, blind - delta)
	turned = maxf(0, turned - delta)
	marked = maxf(0, marked - delta)
	slowed = maxf(0, slowed - delta)
	hacked = maxf(0, hacked - delta)
	if push.length_squared() > 0.01 and self is not Player:
		place = run.city.walk(place, push * delta)
		push *= maxf(0, 1 - 6 * delta)

func pace() -> float:
	var now := speed * (0.5 if slowed > 0 else 1.0)
	return now * (0.55 if run.water - place.y > 0.6 else 1.0)

func settle(delta: float) -> void:
	position = place
	rotation.y = lerp_angle(rotation.y, heading, minf(1, 12 * delta))
	# Limbs that nobody can see may rest for a while, and then catch up.
	owed += delta
	if look and owed > run.rest_of(self):
		show_pose(owed)
		owed = 0

func aiming_at() -> Body:
	return null

func show_pose(delta: float) -> void:
	if look == null:
		return
	var other := aiming_at()
	look.stride = stride
	look.speed = moved
	look.limp = stun > 0
	look.down = down
	look.armed = other != null
	if other:
		var gap := other.chest() - chest()
		look.pitch = lerpf(look.pitch, clampf(atan2(gap.y, Vector2(gap.x, gap.z).length()), -0.9, 0.9), minf(1, 8 * delta))
	look.pose(delta)

func turn_to(point: Vector3) -> void:
	heading = atan2(position.x - point.x, position.z - point.z)

## Where the way leads, how few steps were left at best, for how long it was no fewer, and how long to go one place at a time.
var bound_for := -1
var closest := 0
var no_gain := 0.0
var tight := 0.0

## Walks one step towards a place, around the city.
func go_to(goal: Vector3, delta: float, near := 1.0) -> bool:
	var gap := Vector2(goal.x - place.x, goal.z - place.z)
	if gap.length() < near and absf(goal.y - place.y) < 2.5:
		# Whoever comes back here later starts to count again.
		bound_for = -1
		return true
	look_wait -= delta
	no_gain += delta
	tight -= delta
	if look_wait <= 0 or Vector2(waypoint.x - place.x, waypoint.z - place.z).length() < 0.2:
		var here := run.city.node_at(place)
		var end := run.goal_node(goal)
		waypoint = goal
		look_wait = 0.12
		if here != end:
			var steps := run.steps_to(end, self)
			if steps.is_empty():
				# Someone else is using this moment to think. Keep walking.
				steps = last_steps
			if steps.is_empty() or steps[here] < 0:
				look_wait = 0
				return false
			last_steps = steps
			if end != bound_for or steps[here] < closest:
				bound_for = end
				closest = steps[here]
				no_gain = 0
			elif no_gain > 1:
				# To and fro between two ways that are equally long. From here on, one place at a time.
				tight = 1.5
			waypoint = run.city.nodes[run.city.next_step(steps, here)] if tight > 0 else run.city.ahead(steps, here, place)
	var way := waypoint - place
	way.y = 0
	if way.length() > 0.05:
		var from := place
		step_along(way.normalized() * minf(1, way.length() / maxf(pace() * delta, 0.001)), delta)
		if place.distance_to(from) < pace() * delta * 0.2:
			# Caught on a corner beside a narrow way: back to the middle of the path first.
			var middle: Vector3 = run.city.nodes[run.city.node_at(place)]
			if Vector2(middle.x - place.x, middle.z - place.z).length() > 0.1:
				waypoint = middle
				look_wait = 0.4
	return false

func step_along(way: Vector3, delta: float) -> void:
	var moved := run.city.walk(place, way * pace() * delta)
	stride += moved.distance_to(place)
	place = moved
	heading = atan2(-way.x, -way.z)

func hurt(amount: float, from: Body, head := false) -> void:
	if not alive or down or amount <= 0:
		return
	amount = soften(amount, from, head)
	health -= amount
	if look:
		look.hurt(-1.0 if from and facing().dot(from.position - position) < 0 else 1.0)
	run.on_hurt(self, from, amount, head)
	if health <= 0 and alive:
		fall(from)
	blow = ""

func soften(amount: float, _from: Body, _head: bool) -> float:
	return amount

func fall(from: Body) -> void:
	alive = false
	run.on_fall(self, from)

func heal(amount: float) -> void:
	if alive:
		health = minf(max_health, health + amount)
