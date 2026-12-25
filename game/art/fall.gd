class_name Fall
## How someone dies: what the body does from the last hit until it lies still.

const LIE := 7.0
const GRAVITY := 17.0
## Seconds on their feet or knees before the body goes over.
const TIP := {thrown = 0.0, spin = 0.12, stagger = 0.55, knees = 0.95, shock = 0.8, boss = 2.7, crash = 0.0, burst = 0.0}

var rig: Rig
var how := ""
## The way of the last hit, flat, and how fast the body moves.
var way := Vector3.BACK
var fly := Vector3.ZERO
var since := 0.0
var tilt := 0.0
var tilt_speed := 0.0
## 1 is on the back, -1 is on the face.
var over := 1.0
var spin := 0.0
var landed := false
## Seconds since it came down. After a while nothing on the body moves any more.
var lying := 0.0
const SETTLED := 2.5
## Whether its lights were on when they were last set: 1, 0, or -1 when nobody knows.
var lit := -1
var flat := PI / 2
## Pieces and weapons that came off: {node, way, spin, still}
var loose: Array[Dictionary] = []
var off := {}
## What happened since the last look: pop, land, slam, knees, spark, end.
var news: Array[String] = []
var next_pop := 0.35
var yaw := 0.0

## Every way that this kind can go.
static func ways_for(kind: String) -> Array:
	if kind.begins_with("boss_"):
		return ["boss"]
	return {skimmer = ["crash"], drone = ["crash"], turret = ["burst"], mine_crab = ["burst"], eel = ["crash"]}.get(kind, ["thrown", "spin", "stagger", "knees", "shock"])

## What fits the last hit: heavy, blast, head, shock, or nothing special.
static func pick(kind: String, blow: String) -> String:
	var ways := ways_for(kind)
	if ways.size() == 1:
		return ways[0]
	return {heavy = "thrown", blast = "thrown", head = "spin", shock = "shock"}.get(blow, ["knees", "stagger"][randi() % 2])

func _init(which: Rig, how_: String, push: Vector3, hard := false) -> void:
	rig = which
	how = how_
	rig.raising = false
	yaw = rig.rotation.y
	push.y = 0
	way = push.normalized() if push.length() > 0.1 else rig.basis.z.normalized()
	over = 1.0 if way.dot(rig.basis.z) >= 0 else -1.0
	flat = PI / 2 if rig.joints.has("legR") else 0.5
	var size := rig.scale.x
	match how:
		"thrown":
			fly = way * randf_range(7.0, 9.5) + Vector3.UP * randf_range(3.6, 5.0)
			tilt_speed = 3.2
			spin = randf_range(-2.5, 2.5)
			# Turned so that the body lies along the way it flies.
			yaw = atan2(way.x * over, way.z * over)
		"spin":
			fly = way * 2.2
			spin = (1.0 if randf() < 0.5 else -1.0) * randf_range(9, 13)
		"stagger":
			fly = way * 3.0
			yaw = atan2(way.x * over, way.z * over)
		"knees":
			over = -1.0
		"boss":
			over = -1.0
		"crash":
			fly = way * 4.0 - rig.basis.z.normalized() * 3.0 + Vector3.UP * 2.5
			spin = (1.0 if randf() < 0.5 else -1.0) * 9.0
		"burst":
			news.append("pop")
	for name in ["shield", "trident"]:
		if rig.joints.has(name) and how != "boss":
			_loosen(rig.joints[name], way * 2 + Vector3(randf_range(-2, 2), randf_range(2.5, 4.5), randf_range(-2, 2)))
	if rig.held and how != "knees":
		_loosen(rig.held, way * 1.5 + Vector3(randf_range(-2, 2), randf_range(2.5, 4.5), randf_range(-2, 2)))
		rig.held = null
	if how == "burst":
		_loosen(rig.joints.hips, Vector3(randf_range(-1.5, 1.5), 7, randf_range(-1.5, 1.5)))
	elif hard and rig.joints.has("legR") and how != "boss":
		for joint in (["armR", "head"] if randf() < 0.5 else ["armL", "legR"]):
			_loosen(rig.joints[joint], way * randf_range(3, 7) + Vector3(randf_range(-2, 2), randf_range(3, 6.5) * sqrt(size), randf_range(-2, 2)))

func _loosen(piece: Node3D, toss: Vector3) -> void:
	if not rig.is_inside_tree() or rig.get_parent() == null:
		return
	piece.owner = null
	piece.reparent(rig.get_parent(), true)
	loose.append({node = piece, way = toss, spin = Vector3(randf_range(-9, 9), randf_range(-5, 5), randf_range(-9, 9)), still = false})
	off[piece] = true

func _has(joint: String) -> bool:
	return rig.joints.has(joint) and not off.has(rig.joints[joint])

func _turn(joint: String, to: Vector3, quick: float) -> void:
	if _has(joint):
		rig._turn(joint, to, quick)

## Takes away what came off, together with the body.
func clear() -> void:
	for each in loose:
		if is_instance_valid(each.node):
			each.node.queue_free()
	loose = []

## One moment. Returns false when it is time to take the body away.
func step(delta: float, city: City, water: float) -> bool:
	since += delta
	_light(delta)
	_move(delta, city, water)
	var quick := minf(1, 9 * delta)
	if since < TIP[how]:
		_before(delta, quick)
	elif lying < SETTLED:
		_go_over(delta, quick)
	if landed:
		lying += delta
	yaw += spin * delta
	spin *= maxf(0, 1 - (1.5 if not landed or how == "spin" else 6.0) * delta)
	rig.rotation = Vector3(tilt * over, yaw, rig.rotation.z)
	_move_loose(delta, city)
	if since > LIE:
		rig.position.y -= (since - LIE) * delta * 0.8
	return since < LIE + 1.6

## The lights on the body flicker, and go out.
func _light(delta: float) -> void:
	if rig.flash > 0:
		rig.flash -= delta
		lit = -1
		return
	var dark := 3.2 if how == "boss" else 1.3
	var on := since < dark * 0.4 or (since < dark and sin(since * 47) + sin(since * 31) > 0)
	if lit == int(on):
		return
	lit = int(on)
	for each in rig.meshes:
		if is_instance_valid(each):
			each.material_overlay = rig.edge if on else null

func _move(delta: float, city: City, water: float) -> void:
	var ground := city.top_under(rig.position + Vector3.UP * 0.4)
	var floor := maxf(ground, water - 0.35)
	if since > LIE:
		return
	var by := Vector3(fly.x, 0, fly.z) * delta
	var tall := 0.5 if tilt > 1 else 0.9
	if by.length() > 0.0001:
		if city.inside(rig.position + by + by.normalized() * 0.3 + Vector3.UP * tall) or city.top_under(rig.position + by + Vector3.UP * 0.4) > rig.position.y + 0.5:
			if Vector2(fly.x, fly.z).length() > 3:
				news.append("slam")
			fly = Vector3(-fly.x * 0.15, fly.y, -fly.z * 0.15)
		else:
			rig.position += by
			ground = city.top_under(rig.position + Vector3.UP * 0.4)
			floor = maxf(ground, water - 0.35)
	fly.y -= GRAVITY * delta
	rig.position.y += fly.y * delta
	var grip := 0.4
	if rig.position.y <= floor:
		if fly.y < -2.2:
			news.append("land")
			if how == "crash" and not landed:
				news.append("pop")
			fly.y = -fly.y * 0.28
		else:
			fly.y = 0
		landed = landed or tilt > 0.5 or how == "crash"
		rig.position.y = floor
		grip = 1.0 if how == "stagger" and since < TIP[how] else 5.0
	fly.x *= maxf(0, 1 - grip * delta)
	fly.z *= maxf(0, 1 - grip * delta)

## Still up: what the last moments look like.
func _before(delta: float, quick: float) -> void:
	var hips: Node3D = rig.joints.hips
	match how:
		"knees":
			_kneel(quick)
			if since - delta < 0.22 and since >= 0.22:
				news.append("knees")
			var sway := sin(since * 7) * 0.12
			_turn("torso", Vector3(0.12 - 0.5 * since, 0, sway), quick)
			_turn("head", Vector3(0.3 - 0.9 * since, 0.2, -sway), quick)
			_turn("armR", Vector3(0.15, 0, 0.2), quick)
			# One hand goes to where it hurts.
			_turn("armL", Vector3(0.6, -0.5, -0.1), quick)
			_turn("foreL", Vector3(1.7, 0, 0), quick)
			_turn("foreR", Vector3(0.3, 0, 0), quick)
		"spin":
			_turn("head", Vector3(0.9 * over, 0.7 * signf(spin), 0.3), minf(1, quick * 3))
			_turn("armR", Vector3(0.6, 0, 1.6), quick)
			_turn("armL", Vector3(0.6, 0, -1.6), quick)
		"stagger":
			# Two steps to stay up, with both arms in the air.
			var step := sin(since * 15)
			_turn("legR", Vector3(0.7 * step, 0, 0), quick * 2)
			_turn("legL", Vector3(-0.7 * step, 0, 0), quick * 2)
			_turn("shinR", Vector3(-0.5 - 0.4 * step, 0, 0), quick * 2)
			_turn("shinL", Vector3(-0.5 + 0.4 * step, 0, 0), quick * 2)
			_turn("torso", Vector3(0.45 * over, 0.3 * step, 0), quick)
			_turn("head", Vector3(-0.3 * over, 0, 0.3), quick)
			_turn("armR", Vector3(2.0 + step, 0, 0.7), quick * 1.5)
			_turn("armL", Vector3(2.0 - step, 0, -0.7), quick * 1.5)
			tilt = move_toward(tilt, 0.22, delta * 0.5)
		"shock":
			news.append("spark")
			hips.position = rig.rest.hips + Vector3(randf_range(-0.04, 0.04), randf_range(-0.02, 0.05), randf_range(-0.04, 0.04))
			for joint in ["armR", "armL", "legR", "legL", "torso", "head", "foreR", "foreL"]:
				var wide := 0.9 if joint.begins_with("arm") or joint.begins_with("fore") else 0.3
				_turn(joint, Vector3(randf_range(-0.4, 1.0), randf_range(-0.5, 0.5), randf_range(-1, 1)) * wide, 0.5)
		"boss":
			_boss_before(quick)

func _kneel(quick: float) -> void:
	var hips: Node3D = rig.joints.hips
	hips.position = hips.position.lerp(rig.rest.hips + Vector3(0, -0.40, 0), quick)
	for side in ["R", "L"]:
		_turn("leg" + side, Vector3(0.12, 0, 0.08 if side == "R" else -0.08), quick)
		_turn("shin" + side, Vector3(-1.62, 0, 0), quick)
		_turn("foot" + side, Vector3(-0.9, 0, 0), quick)

## It shakes, light bursts out of it, and it goes down on its knees before the end.
func _boss_before(quick: float) -> void:
	if since > next_pop:
		news.append("pop")
		next_pop = since + maxf(0.12, 0.5 - since * 0.15)
	var shake := 0.02 + 0.02 * since
	if since < 1.1:
		var hips: Node3D = rig.joints.hips
		hips.position = hips.position.lerp(rig.rest.hips, quick)
		_turn("legR", Vector3(0.25, 0, 0.15), quick)
		_turn("legL", Vector3(-0.25, 0, -0.15), quick)
	else:
		_kneel(quick * 0.6)
	var jerk := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * shake
	# First the chest is torn open towards the sky, then the head sinks.
	var up := 1.0 if since < 1.5 else 0.0
	_turn("torso", Vector3(0.45 * up - 0.45 * (1 - up), 0, 0) + jerk * 4, quick)
	_turn("head", Vector3(0.7 * up - 0.7 * (1 - up), 0, 0) + jerk * 4, quick)
	_turn("armR", Vector3(0.4 + 0.3 * up, 0, 0.4 + 1.1 * up) + jerk * 5, quick)
	_turn("armL", Vector3(0.4 + 0.3 * up, 0, -0.4 - 1.1 * up) + jerk * 5, quick)
	_turn("foreR", Vector3(0.5, 0, 0), quick)
	_turn("foreL", Vector3(0.5, 0, 0), quick)

func _go_over(delta: float, quick: float) -> void:
	if tilt < flat and (how != "crash" or landed):
		tilt_speed += delta * (4.5 if how == "boss" else 11.0)
		tilt = minf(flat, tilt + tilt_speed * delta)
		if tilt == flat:
			news.append("end" if how == "boss" else "land")
			if tilt_speed > 1:
				tilt_speed = -tilt_speed * 0.13
				tilt += tilt_speed * delta
			landed = true
	if how == "crash":
		# Tumbling through the air, with the wings folding up.
		rig.rotation.z = lerp_angle(rig.rotation.z, 0.0 if landed else sin(since * 9) * 1.1, quick)
		if not landed:
			tilt = 0.35 * sin(since * 7)
			news.append("spark")
		elif tilt < 0:
			tilt = 0.0
	var air := how == "thrown" and not landed
	var limp := {armR = Vector3(1.2, 0, 0.9), armL = Vector3(0.4, 0, -1.2), foreR = Vector3(0.7, 0, 0), foreL = Vector3(0.5, 0, 0), handR = Vector3(-0.4, 0, 0),
		legR = Vector3(0.35, 0, 0.2), legL = Vector3(-0.1, 0, -0.25), shinR = Vector3(-0.9, 0, 0), shinL = Vector3(-0.2, 0, 0), footR = Vector3.ZERO, footL = Vector3.ZERO,
		torso = Vector3(0.15 * over, 0.2, 0), head = Vector3(0.35 * over, 0.5, 0.2), wingR = Vector3(0, 0, -0.5), wingL = Vector3(0, 0, 0.6)}
	if air:
		# The middle goes first, and the arms and legs trail behind.
		limp.merge({armR = Vector3(1.7, 0, 0.5), armL = Vector3(1.5, 0, -0.6), legR = Vector3(0.9, 0, 0.2), legL = Vector3(0.6, 0, -0.25), torso = Vector3(-0.5, 0.2, 0), head = Vector3(-0.6, 0, 0)}, true)
	for joint in limp:
		_turn(joint, limp[joint], quick * (1.0 if how != "boss" else 0.5))
	if rig.joints.has("legR"):
		# The hips are thick, so the body rests on the ground instead of in it.
		var hips: Node3D = rig.joints.hips
		hips.position = hips.position.lerp(rig.rest.hips + Vector3(0, 0, 0.14 * -over), quick * 0.6)

func _move_loose(delta: float, city: City) -> void:
	for each in loose:
		if each.still and since <= LIE:
			continue
		var one: Node3D = each.node
		each.way.y -= GRAVITY * delta
		var next: Vector3 = one.position + each.way * delta
		if city.inside(Vector3(next.x, maxf(next.y, one.position.y), next.z)) and not city.inside(one.position):
			each.way = Vector3(-each.way.x * 0.3, each.way.y, -each.way.z * 0.3)
			next = one.position + Vector3(0, each.way.y * delta, 0)
		one.position = next
		var ground := city.top_under(one.position + Vector3.UP * 0.3) + 0.09
		if one.position.y < ground:
			one.position.y = ground
			each.way = Vector3(each.way.x * 0.5, -each.way.y * 0.35 if each.way.y < -1.5 else 0.0, each.way.z * 0.5)
			each.spin *= 0.5
			each.still = each.way.length() < 0.001 and each.spin.length() < 0.001
		if since > LIE:
			one.position.y -= (since - LIE) * delta * 0.8 + 0.09
		one.rotation += each.spin * delta
