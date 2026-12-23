class_name Rig
extends Node3D
## A figure made of hinged pieces, and every way it moves. Whoever owns it sets what
## it is doing, then calls pose() once a moment.

## How each kind carries itself.
const WAYS := {scrapper = "blade", gunner = "gun", enforcer = "gun", diver = "gun", skimmer = "ray", turret = "turret", drone = "drone",
	boss_warden = "staff", boss_anchor = "staff", boss_owner = "staff", boss_kingfisher = "gun", boss_static = "float"}
const LIE := 7.0

var kind := ""
var way := ""
var joints := {}
var rest := {}
var meshes: Array[MeshInstance3D] = []
var stride := 0.0
var speed := 0.0
## Up is positive.
var pitch := 0.0
var armed := false
var limp := false
var down := false
var sitting := false
## How far back the seat is tipped.
var recline := 0.0
## Hands in the lap, for seats without arm rests at the right height.
var lap := false
## An attack is about to come.
var raising := false
var tilt := 0.0
var held: Node3D

var phase := 0.0
var last_stride := 0.0
var clock := randf() * 10
var raised := 0.0
var swing := 0.0
var kick := 0.0
var jolt := 0.0
var flash := 0
var edge: Material
var since := 0.0
var fall_way := 1.0
var fall_speed := 0.0
var drop := 0.0
var loose: Array[Dictionary] = []

func setup(which: String, model: Node3D) -> void:
	kind = which
	way = WAYS.get(which, "gun")
	add_child(model)
	for each in model.find_children("*", "Node3D", true, false):
		joints[str(each.name)] = each
		rest[str(each.name)] = each.position
	for each in model.find_children("*", "MeshInstance3D", true, false):
		meshes.append(each)

## A thin bright edge, so that someone stands out from the street behind them.
func mark(colour: Color) -> void:
	edge = Paint.edge(colour)
	for each in meshes:
		each.material_overlay = edge

func _turn(joint: String, to: Vector3, quick: float) -> void:
	var one: Node3D = joints.get(joint)
	if one:
		one.rotation = one.rotation.lerp(to, quick)

## Puts a gun in the right hand.
func hold(gun: Node3D) -> void:
	if held:
		held.queue_free()
	held = gun
	if gun:
		joints.handR.add_child(gun)
		Night.stand_out(gun)
		gun.position = Vector3(0, -0.055, -0.02)
		for part in ["handR", "handL"]:
			var hand := gun.find_child(part, true, false)
			if hand:
				hand.visible = false

## Where shots come out, in the world.
func muzzle() -> Vector3:
	if not is_inside_tree():
		return Vector3.ZERO
	var point: Node3D = held.find_child("muzzle", true, false) if held else joints.get("handR", joints.hips)
	return point.global_position if held else point.global_transform * Vector3(0, -0.05, -0.65)

func strike() -> void:
	swing = 1

func recoil() -> void:
	kick = 1

func hurt(from_way := 0.0) -> void:
	jolt = 1
	flash = 4
	fall_way = -1.0 if from_way < 0 else 1.0
	for each in meshes:
		each.material_overlay = Paint.flash()

func pose(delta: float) -> void:
	clock += delta
	if flash > 0:
		flash -= 1
		if flash == 0:
			for each in meshes:
				each.material_overlay = edge
	raised = move_toward(raised, 1.0 if raising else 0.0, delta * 5)
	swing = maxf(0, swing - delta * 4)
	kick = maxf(0, kick - delta * 7)
	jolt = maxf(0, jolt - delta * 5)
	phase += (stride - last_stride) * TAU / (1.9 * scale.x) * (1.0 if speed < 3 else 0.75)
	last_stride = stride
	match way:
		"ray": _pose_ray()
		"drone": _pose_drone(delta)
		"turret": _pose_turret()
		_: _pose_person(minf(1, 14 * delta))

func _pose_person(quick: float) -> void:
	var go := clampf(speed / 1.4, 0, 1)
	var run := clampf((speed - 2.2) / 3.5, 0, 1)
	var swung := sin(phase)
	var lifted := cos(phase)
	var breath := sin(clock * 1.9)
	var hips: Node3D = joints.hips
	var low := 0.0
	var lean := -0.06 - 0.30 * run * go
	var stoop := 0.0
	if sitting:
		# Hips on the seat: the thighs lie level at 60 cm, and the feet stand 24 cm up.
		low = 0.185
		lean = 0.04 + recline
		for side in ["R", "L"]:
			_turn("leg" + side, Vector3(1.5, 0.08 if side == "L" else -0.08, 0), quick)
			_turn("shin" + side, Vector3(-1.45 if lap else -1.0, 0, 0), quick)
			_turn("foot" + side, Vector3(-0.05 if lap else -0.35, 0, 0), quick)
	elif down:
		low = 0.76
		lean = -0.35 + 0.05 * breath
		stoop = -0.5
		_turn("legR", Vector3(1.45, -0.25, 0), quick)
		_turn("legL", Vector3(1.55, 0.3, 0), quick)
		_turn("shinR", Vector3(-0.35, 0, 0), quick)
		_turn("shinL", Vector3(-0.9, 0, 0), quick)
	elif way == "float":
		low = -0.28 - 0.08 * sin(clock * 1.6)
		for side in ["R", "L"]:
			var s := 1.0 if side == "R" else -1.0
			_turn("leg" + side, Vector3(-0.25 - 0.4 * run + 0.10 * sin(clock * 2.1 + s), 0, 0.05 * s), quick)
			_turn("shin" + side, Vector3(-0.5 - 0.12 * sin(clock * 2.4 + s), 0, 0), quick)
			_turn("foot" + side, Vector3(-0.7, 0, 0), quick)
	else:
		var wide := 0.55 + 0.35 * run
		for side in ["R", "L"]:
			var s := 1.0 if side == "R" else -1.0
			_turn("leg" + side, Vector3((swung * s * wide + 0.12 * run) * go + (0.10 * s * (1 - go) if armed else 0.0), 0, 0.05 * s * (1 - go)), quick)
			_turn("shin" + side, Vector3(-0.08 - maxf(0, lifted * s) * (0.75 + 0.75 * run) * go - (0.12 if armed else 0.0), 0, 0), quick)
			_turn("foot" + side, Vector3((0.25 * maxf(0, lifted * s) - 0.12 * swung * s) * go, 0, 0), quick)
		low = 0.02 + (0.03 + 0.05 * run) * absf(swung) * go + (0.03 if armed else 0.0)
		if limp:
			low = 0.10
			lean = -0.5 + 0.10 * sin(clock * 31)
			stoop = -0.4
	hips.position = hips.position.lerp(rest.hips + Vector3(0, -low, 0), quick)
	_turn("hips", Vector3(0, 0.10 * swung * go, 0.04 * swung * go), quick)
	var bend := lean + (0.35 * pitch if armed else 0.0) + 0.02 * breath + jolt * 0.35 * fall_way + raised * 0.22 - swing * 0.45
	_turn("torso", Vector3(bend, -0.16 * swung * go * (0.3 if armed else 1.0) - swing * 0.5 + raised * 0.45, 0), minf(1, quick * 1.6))
	_turn("head", Vector3(clampf((pitch if armed else 0.0) - bend * 0.8, -0.8, 0.8) + stoop, swing * 0.4 - raised * 0.35, 0.05 * breath), quick)
	_pose_arms(go, run, swung, breath, bend, minf(1, quick * 1.8))
	if joints.has("saw"):
		joints.saw.rotation.x = clock * (6 + 26 * maxf(raised, swing))
	if joints.has("crown"):
		joints.crown.rotation.y = clock * 1.3
	if joints.has("wingR"):
		var open := 0.5 + 0.35 * go + 0.5 * raised
		_turn("wingR", Vector3(0, -open - 0.12 * sin(clock * 5), 0.25 * go), quick)
		_turn("wingL", Vector3(0, open + 0.12 * sin(clock * 5), -0.25 * go), quick)

func _pose_arms(go: float, run: float, swung: float, breath: float, bend: float, quick: float) -> void:
	var right := Vector3(-swung * (0.45 + 0.35 * run) * go, 0, 0.12 + 0.02 * breath)
	var left := Vector3(swung * (0.45 + 0.35 * run) * go, 0, -0.12 - 0.02 * breath)
	var elbow_r := 0.25 + 0.95 * run * go
	var elbow_l := elbow_r
	var wrist := 0.0
	if sitting:
		if lap:
			right = Vector3(0.35, 0, 0.10)
			elbow_r = 0.85
		else:
			# Along the arm rests, however far the seat leans back.
			right = Vector3(-0.10 - recline, 0, 0.42)
			elbow_r = 1.55 - bend - right.x
		left = Vector3(right.x, 0, -right.z)
		elbow_l = elbow_r
	elif down or limp:
		right = Vector3(0.3, 0, 0.2)
		left = Vector3(0.5, -0.5, -0.1)
		elbow_l = 1.4
	elif way == "gun" and (armed or held or kind != "diver"):
		# Both hands on the gun, pointing where they look, or held low while running.
		var ready := 1.0 if armed else 0.35
		right = Vector3(lerpf(0.05, 0.42, ready) - kick * 0.22, 0.12, 0.10)
		elbow_r = lerpf(0.95, 1.22, ready) + kick * 0.12
		wrist = (pitch if armed else -0.35) - bend - right.x - elbow_r + kick * 0.25
		if joints.has("shield"):
			left = Vector3(0.55 + 0.05 * breath, -0.35, -0.2)
			elbow_l = 0.95
			_turn("handL", Vector3(-0.6, 0, 0), quick)
			_turn("shield", Vector3(-left.x - elbow_l - bend + 0.05, 0.2, 0), quick)
		elif held and not armed and speed < 0.1:
			# Standing around: the gun hangs in one hand, and the other hand has nothing to hold.
			right = Vector3(0.12, 0, 0.12)
			elbow_r = 0.45
			wrist = -0.35 - bend
		else:
			left = Vector3(lerpf(0.45, 0.98, ready), -0.62, -0.05)
			elbow_l = lerpf(1.0, 0.62, ready)
	elif way == "blade":
		right = Vector3(0.35 + 2.1 * raised - 0.5 * swing + 0.25 * swung * go, 0.1 + 0.5 * swing, 0.25 * (1 - swing))
		elbow_r = 1.0 - 0.45 * raised - 0.7 * swing
		left = Vector3(0.75 + 0.35 * raised + 0.2 * breath * 0.3, 0.25, -0.35)
		elbow_l = 1.1
		wrist = 0.25
	elif way == "staff":
		right = Vector3(0.45 + 1.7 * raised - 0.25 * swing, 0.1, 0.22)
		elbow_r = 0.95 - 0.35 * raised - 0.5 * swing
		wrist = -bend - right.x - elbow_r - 1.1 * swing + 0.5 * raised
		left = Vector3(left.x + 1.4 * raised, 0, -0.2 - 0.3 * raised)
	elif way == "float":
		right = Vector3(0.35 + 1.0 * raised, 0, 0.75 + 0.15 * sin(clock * 1.7) + 0.6 * raised)
		left = Vector3(0.35 + 1.0 * raised, 0, -0.75 - 0.15 * sin(clock * 1.7 + 0.6) - 0.6 * raised)
		elbow_r = 0.6
		elbow_l = 0.6
	_turn("armR", right, quick)
	_turn("armL", left, quick)
	_turn("foreR", Vector3(elbow_r, 0, 0), quick)
	_turn("foreL", Vector3(elbow_l, 0, 0), quick)
	_turn("handR", Vector3(wrist, 0, 0), quick)

func _pose_ray() -> void:
	var beat := sin(clock * (6 + speed))
	joints.hips.rotation = Vector3(-0.10 - 0.05 * speed + pitch * 0.6 + jolt * 0.5, 0, 0.12 * sin(clock * 1.7))
	joints.hips.position = rest.hips + Vector3(0, -beat * 0.05, kick * 0.12)
	for side in [["R", 1.0], ["L", -1.0]]:
		joints["wing" + side[0]].rotation.z = side[1] * (0.10 + 0.38 * beat)
		joints["tip" + side[0]].rotation.z = side[1] * 0.45 * sin(clock * (6 + speed) - 0.9)
	joints.tail.rotation = Vector3(0.12 + 0.9 * raised, 0.35 * sin(clock * 3.1), 0)

func _pose_drone(delta: float) -> void:
	for fan in ["fan45", "fan135", "fan225", "fan315"]:
		joints[fan].rotation.y += delta * 40
	joints.hips.rotation = Vector3(pitch * 0.6 - 0.1, 0, 0.12 * sin(clock * 2.3))
	joints.hips.position = rest.hips + Vector3(0, 0, kick * 0.06)

func _pose_turret() -> void:
	joints.hips.rotation.x = pitch
	joints.hips.position = rest.hips + Vector3(0, 0, kick * 0.09)

## Falls over where it stands. Hit hard enough, it falls apart as well.
func die(push: Vector3, hard: bool) -> void:
	since = 0
	raising = false
	fall_way = 1.0 if push.dot(basis.z) >= 0 else -1.0
	drop = 0.0
	if hard and is_inside_tree():
		var pieces := ["head", "armR", "armL"] if randf() < 0.5 else ["head", "armL", "legR"]
		for joint in pieces:
			if joints.has(joint):
				var one: Node3D = joints[joint]
				one.owner = null
				one.reparent(self, true)
				loose.append({node = one, way = basis.inverse() * (push * randf_range(0.3, 0.9)) / scale.x + Vector3(randf_range(-2, 2), randf_range(3, 6.5), randf_range(-2, 2)), spin = Vector3(randf_range(-9, 9), randf_range(-5, 5), randf_range(-9, 9))})

## Returns false when it is time to take the body away.
func lie(delta: float, ground: float) -> bool:
	since += delta
	if flash > 0:
		flash -= 1
		if flash == 0:
			for each in meshes:
				each.material_overlay = null
	var flat := PI / 2 if joints.has("legR") else 0.5
	if tilt < flat:
		fall_speed += delta * 9
		tilt = minf(flat, tilt + fall_speed * delta)
		if tilt == flat and fall_speed > 1:
			fall_speed = -fall_speed * 0.12
			tilt += fall_speed * delta
	rotation.x = tilt * fall_way
	if position.y > ground:
		drop += delta * 14
		position.y = maxf(ground, position.y - drop * delta)
	var quick := minf(1, 5 * delta)
	var limpness := {armR = Vector3(1.2, 0, 0.9), armL = Vector3(0.4, 0, -1.2), foreR = Vector3(0.7, 0, 0), foreL = Vector3(0.5, 0, 0), handR = Vector3(-0.4, 0, 0),
		legR = Vector3(0.35, 0, 0.2), legL = Vector3(-0.1, 0, -0.25), shinR = Vector3(-0.9, 0, 0), shinL = Vector3(-0.2, 0, 0), torso = Vector3(0.15 * fall_way, 0.2, 0), head = Vector3(0.35 * fall_way, 0.5, 0.2),
		wingR = Vector3(0, 0, -0.5), wingL = Vector3(0, 0, 0.6)}
	for joint in limpness:
		if joints.has(joint) and not loose.any(func(l): return l.node == joints[joint]):
			_turn(joint, limpness[joint], quick)
	if joints.has("legR"):
		# The hips are thick, so the body rests on the ground instead of in it.
		joints.hips.position = joints.hips.position.lerp(rest.hips + Vector3(0, 0, 0.14 * -fall_way), quick)
	for each in loose:
		var one: Node3D = each.node
		var up := (global_basis.inverse() * Vector3.UP).normalized()
		each.way -= up * 16 * delta
		one.position += each.way * delta
		var height: float = (to_global(one.position).y - ground)
		if height < 0.12:
			one.position += up * (0.12 - height) / scale.x
			each.way = each.way.slide(up) * 0.5
			each.spin *= 0.6
		one.rotation += each.spin * delta
	if since > LIE:
		position.y -= delta * 0.45
	return since < LIE + 1.6
