class_name Hands
extends Node3D
## The gun you see in your own hands, and everything the hands do with it.

## Where each gun is held, how far its slide travels, and which way the empty shells go.
const HOLDS := {
	"glock": {at = Vector3(0.155, -0.150, -0.40), turn = Vector3(0.01, 0.07, -0.05), slide = 0.034, punch = 0.8, sights = Vector3(0, -0.071, -0.34)},
	"deagle": {at = Vector3(0.150, -0.165, -0.42), turn = Vector3(0.02, 0.08, -0.07), slide = 0.042, punch = 1.9, sights = Vector3(0, -0.099, -0.36)},
	"shotgun": {at = Vector3(0.175, -0.200, -0.36), turn = Vector3(0.04, 0.10, -0.24), slide = 0.105, punch = 2.2, sights = Vector3(0, -0.104, -0.28)},
	"ak47": {at = Vector3(0.165, -0.185, -0.36), turn = Vector3(0.02, 0.07, -0.10), slide = 0.075, punch = 0.75, sights = Vector3(0, -0.116, -0.26)},
}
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
var punch := 0.0
var spin := 0.0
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
	Night.stand_out(model)
	parts = {}
	rest = {}
	for name in ["body", "slide", "mag", "muzzle", "handR", "handL"]:
		parts[name] = model.find_child(name, true, false)
		rest[name] = parts[name].position
	if other:
		# The second gun is simply strapped to the first.
		var second := Models.make(other, glow, glow)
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
	punch = 0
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

func move(delta: float) -> void:
	var player := run.player
	visible = not player.puppet and not player.camera_spot and player.alive
	if gun != player.gun():
		gun = player.gun()
		_build()
	var hold: Dictionary = HOLDS[kind]
	since_shot += delta
	if gun.ammo < last_ammo:
		since_shot = 0
		punch = minf(punch + hold.punch, hold.punch * 1.7)
		spin = randf_range(-1, 1)
		star.rotation.z = randf() * TAU
		star.scale = Vector3.ONE * randf_range(0.8, 1.25) * (1.5 if hold.punch > 1.5 else 1.0)
		pumped = false
		if kind != "shotgun":
			_eject(0)
	last_ammo = gun.ammo
	star.visible = since_shot < 0.045
	light.light_energy = 3.2 if since_shot < 0.05 else 0.0
	punch = lerpf(punch, 0, minf(1, 11 * delta))
	drawn = minf(1, drawn + delta * 4.5)
	aim = player.aiming

	# The hands trail behind when you look around, and swing when you walk.
	var turned := Vector2(wrapf(player.yaw - last_yaw, -PI, PI), player.pitch - last_pitch)
	last_yaw = player.yaw
	last_pitch = player.pitch
	lag = (lag + turned * 0.35).limit_length(0.12).lerp(Vector2.ZERO, minf(1, 10 * delta))
	var steady := 1.0 - 0.8 * aim
	var going := clampf(player.moved / 6, 0, 1.3)
	var sway := Vector3(sin(player.stride * 1.1) * 0.016, -absf(cos(player.stride * 1.1)) * 0.018, 0) * going
	sway += Vector3(sin(Time.get_ticks_msec() * 0.0011) * 0.002, sin(Time.get_ticks_msec() * 0.0017) * 0.003, 0)
	sway.y -= clampf(player.fall_speed * 0.006, -0.05, 0.05) if not player.on_floor else 0.0
	var place: Vector3 = hold.at.lerp(hold.sights, smoothstep(0, 1, aim)) + sway * steady + Vector3(lag.x * 0.35, -lag.y * 0.35, 0) * steady
	var turn: Vector3 = (hold.turn as Vector3).lerp(Vector3.ZERO, aim)
	turn += Vector3(-lag.y * 0.9, lag.x * 0.9 - player.controls.move.x * 0.02, lag.x * 0.8 - player.controls.move.x * 0.05) * steady
	turn.z += 0.45 * player.lean + 0.10 * player.low
	place += Vector3(-0.04, 0.02, 0) * player.lean
	place += Vector3(0, 0.010 * punch, 0.045 * punch)
	turn += Vector3(0.11 * punch * (1 - 0.6 * aim), 0.02 * spin * punch, 0.05 * spin * punch)
	place.y -= 0.35 * pow(1 - drawn, 2)
	turn.x -= 0.9 * pow(1 - drawn, 2)
	var back := _slide_after_shot(hold.slide)
	var left := Vector3.ZERO
	var left_turn := Vector3.ZERO
	var mag := Vector3.ZERO
	parts.mag.visible = kind != "shotgun"
	if kind == "shotgun":
		left.z = back
	if gun.reloading > 0:
		var p: float = 1.0 - gun.reloading / gun.data.reload
		if heard >= 1:
			heard = 0
		_hear(p)
		if kind == "shotgun":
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
	parts.slide.position = rest.slide + Vector3(0, 0, back)
	parts.mag.position = rest.mag + mag
	parts.handL.position = rest.handL + left
	parts.handL.rotation = left_turn
	shown.position = shown.position.lerp(place, minf(1, 26 * delta))
	shown.rotation = shown.rotation.lerp(turn, minf(1, 24 * delta))

## What you hear while reloading: each sound belongs to a moment of the animation.
const CUES := [[0.14, "mag_out"], [0.52, "mag_in"], [0.77, "rack"]]
const SHELL_CUES := [[0.16, "shell_in"], [0.33, "shell_in"], [0.50, "shell_in"], [0.67, "shell_in"], [0.84, "pump"]]

func _hear(now: float) -> void:
	for cue in SHELL_CUES if kind == "shotgun" else CUES:
		if heard < cue[0] and now >= cue[0]:
			Sfx.play(cue[1])
	heard = now

func _slide_after_shot(far: float) -> float:
	if kind == "shotgun":
		if since_shot > 0.34 and not pumped:
			_eject(1)
			pumped = true
		if since_shot > 0.17 and before_pump <= 0.17:
			Sfx.play("pump")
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
