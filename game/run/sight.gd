class_name Sight
## Who and what is drawn at all. Every figure is dozens of pieces, and most of them are behind some wall.
## Whatever is in your hall, in the tunnels that lead out of it, or in the halls behind those always is.
## Whatever is further away has to be seen from your eyes first.

## How many steps from hall to tunnel, or from tunnel to hall, always count as near.
const NEAR := 2
## How often the rest is looked for, how long it stays afterwards, and how far ahead of you.
const EVERY := 0.3
const STAYS := 0.9
const AHEAD := 0.35

var run: Run
## The hall or the tunnel that each shell belongs to. Tunnels are counted on after the halls.
var zones := PackedInt32Array()
## For each of them, all that are near.
var near: Array[Dictionary] = []
var clock := 0.0
var turn := 0
var last_eye := Vector3.ZERO
var going := Vector3.ZERO
## By the number of what is looked for: when to look again, until when it counts as seen, and where it is.
var again := {}
var seen := {}
var homes := {}

func _init(from: Run) -> void:
	run = from
	var city := run.city
	zones.resize(city.shells.size())
	for i in zones.size():
		zones[i] = city.shells[i].get("hall", -1)
	var ways := {}
	for t in city.tunnels.size():
		var tunnel: Dictionary = city.tunnels[t]
		var me := city.halls.size() + t
		var i: int = tunnel.shell
		while i < zones.size() and city.shells[i].kind == "tunnel" and (t + 1 >= city.tunnels.size() or i < city.tunnels[t + 1].shell):
			zones[i] = me
			i += 1
		for hall: int in [tunnel.a, tunnel.b]:
			ways[hall] = ways.get(hall, []) + [me]
			ways[me] = ways.get(me, []) + [hall]
	for start in city.halls.size() + city.tunnels.size():
		var found := {start: 0}
		var open := [start]
		while open:
			var one: int = open.pop_front()
			if found[one] < NEAR:
				for next: int in ways.get(one, []):
					if not found.has(next):
						found[next] = found[one] + 1
						open.append(next)
		near.append(found)

## The hall or the tunnel around a place, or -1 out in the sea.
func zone(place: Vector3) -> int:
	if place.x < 0 or place.z < 0 or place.x >= City.WIDE or place.z >= City.DEEP:
		return -1
	var best := -0.6
	var found := -1
	for i in run.city.near[int(place.z) * City.WIDE + int(place.x)]:
		var by := City.within(run.city.shells[i], place)
		if by > best:
			best = by
			found = zones[i]
	return found

func tick(delta: float) -> void:
	clock += delta
	var eye := run.eye.position
	if delta > 0:
		going = going.lerp((eye - last_eye) / delta, minf(1, 8 * delta)).limit_length(14)
	last_eye = eye
	var here := zone(eye)
	for body in run.bodies:
		if body != run.player:
			body.visible = _shown(body, body.position + Vector3.UP, body.tall, body.radius, here)
	# Things do not move, so a part of them each time will do.
	turn = (turn + 1) % 4
	for i in range(turn, run.items.size(), 4):
		var item := run.items[i]
		item.visible = _shown(item, item.position + Vector3.UP, 1.8, 0.6, here)

func _shown(what: Node3D, middle: Vector3, tall: float, wide: float, here: int) -> bool:
	if here < 0 or middle.distance_squared_to(last_eye) < 400:
		return true
	var id := what.get_instance_id()
	var now: bool = clock >= again.get(id, 0.0)
	if now:
		# Not all of them in the same moment.
		again[id] = clock + EVERY * randf_range(0.8, 1.2)
		homes[id] = zone(middle)
	var there: int = homes[id]
	if there < 0 or near[here].has(there):
		return true
	if now and _in_view(middle, tall, wide):
		seen[id] = clock + STAYS
	return seen.get(id, 0.0) > clock

## From your eyes, and from where they will be in a moment.
func _in_view(middle: Vector3, tall: float, wide: float) -> bool:
	var side := (middle - last_eye).cross(Vector3.UP).normalized() * wide
	var soon := last_eye + going * AHEAD
	return run.city.sees(last_eye, middle + Vector3.UP * (tall - 1.2)) or run.city.sees(soon, middle + side) or run.city.sees(soon, middle - side)
