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
var puppet_of: Player
var look: Node3D
var stride := 0.0
## Metres moved each second, smoothed.
var moved := 0.0
var last_place := Vector3.ZERO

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
	position = Vector3(place.x, maxf(place.y, run.water - 1.1), place.z)
	rotation.y = lerp_angle(rotation.y, heading, minf(1, 12 * delta))
	if look:
		Looks.animate(look, stride, stun > 0 or down)

func turn_to(point: Vector3) -> void:
	heading = atan2(position.x - point.x, position.z - point.z)

## Walks one step towards a place, around the city.
func go_to(goal: Vector3, delta: float, near := 1.0) -> bool:
	var gap := Vector2(goal.x - place.x, goal.z - place.z)
	if gap.length() < near and absf(goal.y - place.y) < 2.5:
		return true
	var target := goal
	var here := run.city.node_at(place)
	var end := run.city.node_at(goal)
	if here != end:
		var steps := run.steps_to(end, self)
		if steps.is_empty() or steps[here] < 0:
			return false
		target = run.city.node_position(run.city.next_step(steps, here))
	var way := target - place
	way.y = 0
	if way.length() > 0.05:
		step_along(way.normalized(), delta)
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
		Looks.flash(look)
	run.on_hurt(self, from, amount, head)
	if health <= 0 and alive:
		fall(from)

func soften(amount: float, _from: Body, _head: bool) -> float:
	return amount

func fall(from: Body) -> void:
	alive = false
	run.on_fall(self, from)

func heal(amount: float) -> void:
	if alive:
		health = minf(max_health, health + amount)
