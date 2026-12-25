class_name Hands
extends Node3D
## The gun you see in your own hands, and everything the hands do with it.

## Where each gun is held, how far its slide travels, and which way the empty shells go.
const HOLDS := {
	"glock": {at = Vector3(0.155, -0.150, -0.40), turn = Vector3(0.01, 0.07, -0.05), slide = 0.034, punch = 0.8, sights = Vector3(0, -0.071, -0.34)},
	"deagle": {at = Vector3(0.150, -0.165, -0.42), turn = Vector3(0.02, 0.08, -0.07), slide = 0.042, punch = 1.9, sights = Vector3(0, -0.099, -0.36)},
	"shotgun": {at = Vector3(0.175, -0.200, -0.36), turn = Vector3(0.04, 0.10, -0.24), slide = 0.105, punch = 2.2, sights = Vector3(0, -0.104, -0.28)},
	"ak47": {at = Vector3(0.165, -0.185, -0.36), turn = Vector3(0.02, 0.07, -0.10), slide = 0.075, punch = 0.75, sights = Vector3(0, -0.116, -0.26)},
	"harpoon": {at = Vector3(0.165, -0.185, -0.34), turn = Vector3(0.03, 0.09, -0.12), slide = 0.10, punch = 1.7, sights = Vector3(0, -0.108, -0.26)},
	"launcher": {at = Vector3(0.180, -0.200, -0.34), turn = Vector3(0.05, 0.10, -0.20), slide = 0.085, punch = 1.9, sights = Vector3(0, -0.136, -0.28)},
}
## These are loaded one by one, and pumped.
const SHELLS := ["shotgun", "launcher"]
var run: Run
var gun: Gun
var kind := ""
var shown: Node3D
var parts := {}
var rest := {}
var light: OmniLight3D
var star: MeshInstance3D
var last_ammo := 0
var last_yaw := 0.0
var last_pitch := 0.0
var lag := Vector2.ZERO
## The gun hangs on springs: where they are, and how fast they move. Every shot, step and landing pushes them.
var push_at := Vector3.ZERO
var push_way := Vector3.ZERO
var bend_at := Vector3.ZERO
var bend_way := Vector3.ZERO
## How hot the barrel is. It smokes when you stop.
var heat := 0.0
## How far the gun hangs down while you run, from 0 to 1.
var hurry := 0.0
## How far the left hand reaches out to something, from 0 to 1.
var reach := 0.0
var busy := 0.0
var touched := 0
## Seconds since you did anything. After a while you look at your gun.
var bored := 0.0
var in_the_air := false
var last_fall := 0.0
var since_shot := 9.0
var drawn := 0.0
var aim := 0.0
var pumped := true
## How far the reload was, a moment ago.
var heard := 1.0
var before_pump := 9.0

func watch(which: Run) -> void:
	run = which
	light = OmniLight3D.new()
	light.position = Vector3(0.2, -0.05, -1)
	light.omni_range = 11
	light.light_color = Color(1, 0.75, 0.4)
	add_child(light)
	star = MeshInstance3D.new()
	star.mesh = _star()
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## A jagged flash with uneven spikes.
func _star() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for layer in 2:
		tool.set_color([Color(1, 0.45, 0.05), Color(1, 0.95, 0.55)][layer])
		for i in 9:
			var angle := TAU * i / 9
			var far := rng.randf_range(0.09, 0.17) * (1.0 - 0.45 * layer)
			var side := 0.028 - 0.01 * layer
			var out := Vector3(cos(angle), sin(angle), 0)
			var across := Vector3(-out.y, out.x, 0) * side
			for point in [-across, across, out * far - Vector3(0, 0, 0.05 + 0.1 * rng.randf()), across, -across, out * far * 0.7 + Vector3(0, 0, 0.02)]:
				tool.add_vertex(point - Vector3(0, 0, 0.012 * layer))
		for flip in 2:
			for point in [Vector3(-0.03, 0, 0), Vector3(0.03, 0, 0), Vector3(0, 0, -0.30 + 0.1 * layer)]:
				tool.add_vertex(Vector3(point.y, point.x, point.z) if flip else point)
	var mesh := tool.commit()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.vertex_color_use_as_albedo = true
	paint.albedo_color = Color(2.2, 2.2, 2.2)
	Paint.near(paint)
	mesh.surface_set_material(0, paint)
	return mesh

func _build() -> void:
	if shown:
		star.get_parent().remove_child(star)
		shown.queue_free()
	kind = run._gun_id(gun)
	var other := ""
	var glow := Color(0.2, 1, 0.9)
	if gun.data.has("about"):
		glow = Color(1, 0.3, 0.8)
		for pair in Data.FUSIONS:
			if Data.FUSIONS[pair].name == gun.data.name:
				other = pair.get_slice("+", 0)
				kind = pair.get_slice("+", 1)
				if kind == "glock":
					kind = other
					other = "glock"
	shown = Node3D.new()
	add_child(shown)
	var model := Models.make(kind, glow, glow)
	shown.add_child(model)
	for name in ["handR", "handL"]:
		Models.dress(model.find_child(name, true, false), Data.COLOURS[run.save.data.look.light], Data.COLOURS[run.save.data.look.colour])
	for part in ["body", "slide"]:
		_heat_up(model.find_child(part, true, false))
	var has := Bench.on(run.save.data, kind)
	raised = Bench.RAISE if has.sight else 0.0
	Bench.fit(model, has, -(HOLDS[kind].sights as Vector3).y)
	Night.stand_out(model)
	parts = {}
	rest = {}
	for name in ["body", "slide", "mag", "muzzle", "handR", "handL"]:
		parts[name] = model.find_child(name, true, false)
		rest[name] = parts[name].position
	if other:
		# The second gun is simply strapped to the first.
		var second := Models.make(other, glow, glow)
		Bench.fit(second, Bench.on(run.save.data, other), -(HOLDS[other].sights as Vector3).y)
		second.scale = Vector3.ONE * 0.8
		second.position = Vector3(-0.075, 0.05, -0.10)
		second.rotation.z = 0.5
		for name in ["handR", "handL"]:
			second.find_child(name, true, false).visible = false
		parts.body.add_child(second)
		for i in 3:
			var strap := MeshInstance3D.new()
			var ring := BoxMesh.new()
			ring.size = Vector3(0.15, 0.10, 0.018)
			strap.mesh = ring
			strap.position = Vector3(-0.035, 0.05, -0.08 - i * 0.07)
			strap.rotation.z = 0.5
			strap.material_override = Paint.glow(glow, 0.8)
			parts.body.add_child(strap)
	parts.muzzle.add_child(star)
	star.visible = false
	for each in shown.find_children("*", "MeshInstance3D", true, false):
		each.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in each.mesh.get_surface_count():
			var paint: Material = each.get_surface_override_material(i)
			if paint:
				each.set_surface_override_material(i, Paint.held(paint))
	Sfx.play("draw")
	last_ammo = gun.ammo
	since_shot = 9
	heard = 1
	push_at = Vector3.ZERO
	push_way = Vector3.ZERO
	bend_at = Vector3.ZERO
	bend_way = Vector3.ZERO
	bored = 0
	drawn = 0

## The value at one moment of a list of [moment, value], easing between them.
static func at(moment: float, keys: Array) -> Variant:
	var before: Array = keys[0]
	for key in keys:
		if key[0] >= moment:
			if key[0] <= before[0]:
				return key[1]
			return lerp(before[1], key[1], smoothstep(0, 1, (moment - before[0]) / (key[0] - before[0])))
		before = key
	return before[1]

func _process(delta: float) -> void:
	move(delta)

## Pushes the springs: along, and around.
func _knock(along: Vector3, around: Vector3) -> void:
	push_way += along
	bend_way += around

## Stiff springs that swing over once and then rest.
func _swing(delta: float) -> void:
	var steps := maxi(1, ceili(delta / 0.008))
	var dt := delta / steps
	for i in steps:
		push_way += (push_at * -420 - push_way * 25) * dt
		push_at += push_way * dt
		bend_way += (bend_at * -330 - bend_way * 20) * dt
		bend_at += bend_way * dt
	push_at = push_at.limit_length(0.16)
	bend_at = bend_at.limit_length(0.6)

func move(delta: float) -> void:
	var player := run.player
	visible = not player.puppet and player.alive
	if gun != player.gun() or fire != run.fire():
		fire = run.fire()
		gun = player.gun()
		_build()
	var hold: Dictionary = HOLDS[kind]
	since_shot += delta
	if gun.ammo < last_ammo:
		since_shot = 0
		var hard: float = hold.punch * (1 - 0.35 * aim)
		var side := randf_range(-1, 1)
		_knock(Vector3(side * 0.12, 0.28, 1.75) * hard, Vector3(3.3 * (1 - 0.55 * aim), 0.7 * side, 1.5 * side) * hard)
		heat = minf(1.6, heat + 0.16 * hold.punch)
		star.rotation.z = randf() * TAU
		# Small enough that you still see what you shoot at, and smaller while you aim.
		star.scale = Vector3.ONE * randf_range(0.8, 1.15) * (0.8 if hold.punch > 1.5 else 0.6) * (1 - 0.45 * run.player.aiming)
		pumped = false
		if kind not in SHELLS and kind != "harpoon":
			_eject(0)
	last_ammo = gun.ammo
	star.visible = since_shot < 0.045
	light.light_color = Color(1, 0.7, 0.35) if fire == 0 else Run.FIRES[fire]
	if fire > 0 and randf() < delta * (16 if fire == 1 else 28) * (1 - 0.9 * aim) and visible and drawn >= 1:
		run.fx.ember(parts.body.global_transform * Vector3(randf_range(-0.02, 0.02), 0.06, randf_range(parts.muzzle.position.z, -0.05)), Run.FIRES[fire])
	light.light_energy = 3.2 if since_shot < 0.05 else 0.0
	drawn = minf(1, drawn + delta * 3.4)
	aim = player.aiming
	_feel(player, delta)

	# The hands trail behind when you look around, and swing when you walk.
	var turned := Vector2(wrapf(player.yaw - last_yaw, -PI, PI), player.pitch - last_pitch)
	last_yaw = player.yaw
	last_pitch = player.pitch
	lag = (lag + turned * 0.35).limit_length(0.12).lerp(Vector2.ZERO, minf(1, 10 * delta))
	var steady := 1.0 - 0.8 * aim
	var going := clampf(player.moved / 6, 0, 1.3)
	var beat := player.stride * 1.1
	var breath := Time.get_ticks_msec() * 0.001
	# An eight on its side, with the weight on each step.
	var sway := Vector3(sin(beat) * 0.020, -absf(cos(beat)) * 0.020, absf(sin(beat)) * 0.010) * going
	sway += Vector3(sin(breath * 0.9) * 0.0022, sin(breath * 1.7) * 0.0042, 0)
	sway.y -= clampf(player.fall_speed * 0.006, -0.05, 0.05) if not player.on_floor else 0.0
	var roll := Vector3(cos(beat * 2) * 0.012, sin(beat) * 0.020, sin(beat) * 0.034) * going + Vector3(sin(breath * 1.7 - 0.6) * 0.005, 0, sin(breath * 0.9) * 0.006)
	var place: Vector3 = hold.at.lerp(hold.sights - Vector3(0, raised, 0), smoothstep(0, 1, aim)) + sway * steady + Vector3(lag.x * 0.35, -lag.y * 0.35, 0) * steady
	var turn: Vector3 = (hold.turn as Vector3).lerp(Vector3.ZERO, aim)
	turn += Vector3(-lag.y * 0.9, lag.x * 0.9 - player.controls.move.x * 0.02, lag.x * 0.8 - player.controls.move.x * 0.05) * steady
	turn.z += 0.45 * player.lean + 0.10 * player.low
	place += Vector3(-0.04, 0.02, 0) * player.lean
	turn += roll * steady
	# While you run the gun hangs lower, across your chest.
	place += Vector3(-0.035, -0.045, 0.045) * hurry
	turn += Vector3(-0.20, 0.34, 0.16) * hurry
	# And it gives way while your other hand is busy.
	place += Vector3(0.05, -0.085, 0.06) * maxf(busy, reach * 0.55)
	turn += Vector3(-0.22, 0.20, -0.30) * maxf(busy, reach * 0.55)
	# After a long rest you turn it over and look at it.
	var look: float = at(fmod(bored, 16.0), [[9.0, 0.0], [9.7, 1.0], [11.0, 1.0], [11.8, -0.75], [13.0, -0.75], [13.8, 0.0]])
	place += Vector3(-0.07, 0.045, 0.05) * absf(look)
	turn += Vector3(0.16, 0.55, 0.62) * look
	# It comes up in a curve, goes a little too far, and settles.
	var up := 1 - drawn
	var late := sin(clampf(drawn, 0, 1) * PI)
	place += Vector3(0.10, -0.42, 0.10) * pow(up, 2.2) + Vector3(0, 0.022, 0) * late * drawn
	turn += Vector3(-1.05, -0.35, 0.75) * pow(up, 2) + Vector3(0.10, 0, -0.06) * late * drawn
	var back := _slide_after_shot(hold.slide)
	if since_shot > 1 and kind not in SHELLS and kind != "harpoon" and gun.reloading <= 0:
		# A look into the chamber.
		back = maxf(back, at(drawn, [[0.45, 0.0], [0.62, hold.slide * 0.7], [0.70, hold.slide * 0.7], [0.80, 0.0]]))
	var left := Vector3(-0.05, 0.07, -0.17) * reach + Vector3(-0.07, 0.035 + 0.012 * sin(breath * 11), -0.12) * busy
	if busy > 0 and is_instance_valid(run.working) and run.working is Item and run.working.kind == "valve":
		# The hand goes around with the wheel.
		var around := Looks.wheel_turn(run.working.part())
		left += Vector3(cos(around) * 0.06, 0, sin(around) * 0.05) * busy
	var left_turn := Vector3.ZERO
	var mag := Vector3.ZERO
	parts.mag.visible = kind not in SHELLS
	if kind in SHELLS:
		left.z = back
	if gun.reloading > 0:
		var p: float = 1.0 - gun.reloading / gun.data.reload
		if heard >= 1:
			heard = 0
		_hear(p)
		if kind in SHELLS:
			# Shell after shell, then one pump.
			var tilt: float = at(p, [[0, 0.0], [0.12, 1.0], [0.80, 1.0], [0.92, 0.0]])
			turn += Vector3(0.30, 0.18, 0.55) * tilt
			place += Vector3(-0.05, 0.05, 0.03) * tilt
			var loading := clampf((p - 0.10) / 0.68, 0, 1)
			var one := fmod(loading * 4, 1.0) if loading < 1 else 0.0
			var port := Vector3(0, -0.075, -0.12) - (rest.handL as Vector3)
			var low := port + Vector3(-0.03, -0.17, 0.06)
			left = at(one, [[0, low], [0.45, port], [0.7, port + Vector3(0, 0.03, -0.01)], [1, low]]) * at(p, [[0.0, 0.0], [0.10, 1.0], [0.78, 1.0], [0.86, 0.0]])
			left_turn = Vector3(0.5, 0, 0) * tilt
			parts.mag.visible = loading > 0 and loading < 1 and one < 0.7
			mag = left - port + Vector3(0, 0.055, -0.02)
			back = at(p, [[0.84, 0.0], [0.90, hold.slide], [0.97, 0.0]])
			left.z += back
		else:
			var tilt: float = at(p, [[0, 0.0], [0.14, 1.0], [0.66, 1.0], [0.84, 0.35], [1, 0.0]])
			turn += Vector3(0.34, 0.20, 0.42 if kind != "ak47" else -0.55) * tilt
			place += Vector3(-0.05, 0.045, 0.02) * tilt
			var grab := (rest.mag as Vector3) + Vector3(-0.01, 0.005 if kind != "ak47" else -0.09, -0.01) - (rest.handL as Vector3)
			var away := Vector3(-0.10, -0.40, 0.12)
			var rack := (rest.slide as Vector3) + Vector3(0.0, 0.035, 0.05) - (rest.handL as Vector3)
			if kind == "ak47":
				rack = (rest.slide as Vector3) + Vector3(0.03, -0.01, 0.0) - (rest.handL as Vector3)
			left = at(p, [[0, Vector3.ZERO], [0.14, grab], [0.32, grab + away], [0.42, grab + away], [0.60, grab], [0.66, grab], [0.76, rack], [0.84, rack + Vector3(0, 0, hold.slide)], [0.88, rack + Vector3(0, 0, hold.slide)], [1, Vector3.ZERO]])
			left_turn = at(p, [[0, Vector3.ZERO], [0.14, Vector3(0.3, 0, 0)], [0.66, Vector3(0.3, 0, 0)], [0.78, Vector3(-0.3, 0.5, 0.6)], [1, Vector3.ZERO]])
			mag = at(p, [[0.13, Vector3.ZERO], [0.32, away], [0.42, away], [0.60, Vector3.ZERO]])
			var stays: float = 0.0 if last_ammo > 0 else hold.slide
			back = at(p, [[0.76, stays], [0.84, hold.slide], [0.87, hold.slide], [0.91, 0.0]])
	else:
		heard = 1
	if kind == "harpoon":
		# Gone after a shot, and back when the next one is in.
		parts.slide.visible = gun.ammo > 0 and since_shot > 0.30 if gun.reloading <= 0 else 1.0 - gun.reloading / gun.data.reload > 0.76
	parts.slide.position = rest.slide + Vector3(0, 0, back)
	parts.mag.position = rest.mag + mag
	parts.handL.position = rest.handL + left
	parts.handL.rotation = left_turn
	parts.handL.visible = not run.carrying
	_hold_core(delta, place - (hold.at as Vector3))
	calm_at = calm_at.lerp(place, minf(1, 24 * delta)) if posed else place
	calm_turn = calm_turn.lerp(turn, minf(1, 20 * delta)) if posed else turn
	posed = true
	# The springs come on top, so that a shot is felt at once.
	shown.position = calm_at + push_at
	shown.rotation = calm_turn + bend_at

## How far a sight from the bench lifts your view.
var raised := 0.0
## 0, 1 for burning bullets and 2 for white-hot ones.
var fire := 0

## From Surge 5 on everything that glows on the gun burns.
func _heat_up(node: Node) -> void:
	if fire == 0 or node == null or node.name in ["handR", "handL"]:
		return
	if node is MeshInstance3D:
		for i in node.mesh.get_surface_count():
			var from: Material = node.mesh.surface_get_material(i)
			if from and from.resource_name == "glow":
				node.set_surface_override_material(i, Paint.glow(Run.FIRES[fire], 2.6, true))
	for child in node.get_children():
		_heat_up(child)

var core: Node3D
var core_up := 0.0

## The core of a heist, in your left hand.
func _hold_core(delta: float, sway: Vector3) -> void:
	if not core:
		if not run.carrying:
			return
		core = Node3D.new()
		var ball := Models.make("core", Looks.GLOWS.core)
		ball.position.y = 0.095
		ball.scale = Vector3.ONE * 0.48
		core.add_child(ball)
		var hand := Models.make("core_hand", Color(0.2, 1, 0.9))
		Models.dress(hand.find_child("handL", true, false), Data.COLOURS[run.save.data.look.light], Data.COLOURS[run.save.data.look.colour])
		core.add_child(hand)
		Night.stand_out(core)
		for each in core.find_children("*", "MeshInstance3D", true, false):
			each.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for i in each.mesh.get_surface_count():
				var paint: Material = each.get_surface_override_material(i)
				if paint:
					each.set_surface_override_material(i, Paint.held(paint))
		var shine := OmniLight3D.new()
		shine.light_color = Looks.GLOWS.core
		shine.light_energy = 1.6
		shine.omni_range = 9
		core.add_child(shine)
		add_child(core)
	core_up = move_toward(core_up, 1.0 if run.carrying else 0.0, delta * 3.5)
	core.visible = core_up > 0
	var down := 1 - smoothstep(0, 1, core_up)
	core.position = Vector3(-0.235, -0.330 - 0.4 * down, -0.62) + sway * Vector3(0.5, 0.7, 0.3) + Vector3(-0.08, -0.05, 0) * aim
	core.rotation = Vector3(0.12, 0.25, 0.10 + 0.4 * down)
	core.get_child(0).rotation.y += delta * 0.7

var calm_at := Vector3.ZERO
var calm_turn := Vector3.ZERO
var posed := false

## Everything that you do pushes the gun a little.
func _feel(player: Player, delta: float) -> void:
	if player.on_floor and in_the_air:
		_knock(Vector3(0, -0.10 * clampf(last_fall, 0, 14) * 0.5, 0), Vector3(-0.16 * clampf(last_fall, 0, 14) * 0.5, 0, 0.3 * randf_range(-1, 1)))
	elif not player.on_floor and not in_the_air and player.fall_speed > 1:
		_knock(Vector3(0, -0.30, 0.1), Vector3(0.9, 0, 0))
	in_the_air = not player.on_floor
	last_fall = maxf(0, -player.fall_speed)
	if run.touched != touched:
		touched = run.touched
		reach = 1.0
		_knock(Vector3(0, -0.15, 0.1), Vector3(-0.5, 0.6, 0))
	reach = move_toward(reach, 0, delta * 3.2)
	var at_work: bool = is_instance_valid(run.working) and run.working.tended_last
	busy = move_toward(busy, 1.0 if at_work else 0.0, delta * 5)
	var free: bool = since_shot > 0.5 and gun.reloading <= 0 and aim < 0.05 and not player.controls.fire
	hurry = move_toward(hurry, clampf((player.moved - 6.2) / 2.2, 0, 1) if free and player.on_floor and player.lean < 0.1 else 0.0, delta * (4 if free else 9))
	bored = bored + delta if free and player.moved < 0.3 and busy == 0 and lag.length() < 0.01 and drawn >= 1 else 0.0
	heat = maxf(0, heat - delta * 0.55)
	if heat > 0.35 and since_shot > 0.12 and is_inside_tree() and randf() < heat * 30 * delta:
		run.fx.smoke(parts.muzzle.global_position)
	_swing(delta)

## What you hear while reloading: each sound belongs to a moment of the animation.
const CUES := [[0.14, "mag_out"], [0.52, "mag_in"], [0.77, "rack"]]
const SHELL_CUES := [[0.16, "shell_in"], [0.33, "shell_in"], [0.50, "shell_in"], [0.67, "shell_in"], [0.84, "pump"]]

func _hear(now: float) -> void:
	for cue in SHELL_CUES if kind in SHELLS else CUES:
		if heard < cue[0] and now >= cue[0]:
			Sfx.play(cue[1])
			# You see and feel what you hear.
			match cue[1]:
				"mag_out": _knock(Vector3(0, -0.16, 0), Vector3(-0.7, 0, 0.6))
				"mag_in": _knock(Vector3(0, 0.55, 0), Vector3(1.5, 0, -0.5))
				"rack": _knock(Vector3(0, 0, 0.30), Vector3(0.9, 0.4, 0))
				"shell_in": _knock(Vector3(0, 0.22, -0.08), Vector3(0.6, 0, 0.3))
				"pump": _knock(Vector3(0, -0.1, 0.5), Vector3(0.9, 0, 0))
	heard = now

func _slide_after_shot(far: float) -> float:
	if kind == "harpoon":
		# The next harpoon comes up from behind.
		return at(since_shot, [[0.0, 0.30], [0.30, 0.30], [0.56, 0.0]])
	if kind in SHELLS:
		if since_shot > 0.34 and not pumped:
			_eject(1)
			pumped = true
		if since_shot > 0.17 and before_pump <= 0.17:
			Sfx.play("pump")
			_knock(Vector3(0, -0.10, 0.45), Vector3(-0.8, 0.2, 0.9))
		before_pump = since_shot
		return at(since_shot, [[0.18, 0.0], [0.32, far], [0.40, far], [0.54, 0.0]])
	if gun.ammo == 0 and kind != "ak47":
		return at(since_shot, [[0, 0.0], [0.03, far]])
	return at(since_shot, [[0, 0.0], [0.03, far], [0.10, 0.0]])

func _eject(what: int) -> void:
	if not is_inside_tree():
		return
	var turned := run.eye.global_basis
	run.fx.shell(run.eye.global_position + turned * Vector3(0.16, -0.12, -0.42), turned * Vector3(randf_range(1.6, 2.6), randf_range(1.6, 2.6), randf_range(-0.2, 0.7)), what)
	get_tree().create_timer(randf_range(0.35, 0.55)).timeout.connect(func(): Sfx.play("casing"))
