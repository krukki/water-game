class_name Looks
## Makes figures and objects from the Blender models.

## A person or a machine that can move.
static func figure(kind: String, tint: Color, glow: Color, size: float) -> Rig:
	var rig := Rig.new()
	rig.setup(kind, Models.make(kind, glow, tint, true))
	rig.scale = Vector3.ONE * size
	Night.stand_out(rig)
	return rig

## You, wearing what you picked: a dictionary like Save.DEFAULTS.look.
static func hero(look: Dictionary, glow := Color.TRANSPARENT) -> Rig:
	var suit: Color = Data.COLOURS[look.colour]
	var rig := figure("hero", suit, glow if glow.a > 0 else Data.COLOURS[look.light], 1.0)
	for joint in rig.joints:
		for part in ["helmet", "suit", "back"]:
			if joint.begins_with(part + "_"):
				rig.joints[joint].visible = joint == "%s_%s" % [part, look[part]]
	return rig

const CORE := Color(1, 0.62, 0.12)
const GLOWS := {chest = Color(1, 0.75, 0.2), crate = Color(1, 0.25, 0.3), reactor = Color(1, 0.3, 0.25), terminal = Color(0.3, 0.8, 1), valve = Color(0.35, 0.7, 1), seal = Color(1, 0.35, 0.9),
	vault = Color(0.4, 1, 0.5), bomb = Color(1, 0.25, 0.15), prisoner = Color(1, 0.9, 0.4), relay = Color(1, 0.55, 0.15), bench = Color(1, 0.5, 0.1), idol = Color(0.95, 0.2, 0.65),
	camera = Color(1, 0.2, 0.2), chip = Color(0.3, 1, 0.9), gun = Color(1, 0.8, 0.4), health = Color(0.4, 1, 0.35), dock = Color(0.4, 1, 0.7), lift = Color(1, 0.8, 0.2), market = Color(0.62, 1, 0.45), cradle = CORE, core = CORE, hatch = CORE,
	lamp_squid = Color(1, 0.9, 0.4), coin_crab = Color(1, 0.75, 0.2), volt_shrimp = Color(0.5, 0.85, 1), dart_ray = Color(0.7, 1, 0.6), blackwater_eel = Color(0.75, 0.3, 1)}
const MODELS := {reactor = "reactor_core", prisoner = "cage", crate = "gun_chest"}

static func item(kind: String, id: String) -> Node3D:
	var root := Node3D.new()
	var glow: Color = GLOWS.get(id if kind == "creature" else kind, Color.WHITE)
	match kind:
		"creature":
			root.add_child(Models.make(id, glow, glow, true))
		"chip", "health":
			_loose(root, Models.make(kind, glow, glow, true), glow, 1.0)
		"gun":
			# Two guns in one lie there as they are in your hand: the second one is strapped to the first.
			var both := Array(id.split("+"))
			if both.size() > 1 and both[1] != "glock":
				both.reverse()
			var gun := Models.make(both[0] if Models.has(both[0]) else "glock", glow, glow, true)
			if both.size() > 1:
				var second := Models.make(both[1], glow, glow, true)
				second.scale = Vector3.ONE * 0.8
				second.position = Vector3(-0.075, 0.05, -0.10)
				second.rotation.z = 0.5
				gun.add_child(second)
			for part in ["handR", "handL"]:
				for hand in gun.find_children(part, "", true, false):
					hand.visible = false
			gun.position = Vector3(0, -0.04, 0.12)
			_loose(root, gun, glow, 1.9 if both[0] in ["glock", "deagle"] else 1.25)
		"lift":
			if id != "":
				root.add_child(Models.make("lift_button", glow))
		"core":
			_loose(root, Models.make("core", glow), glow, 1.0)
		"snack":
			# The machine itself is part of the furniture.
			pass
		"dock", "hatch":
			var arrow := MeshInstance3D.new()
			var shape := CylinderMesh.new()
			shape.top_radius = 0.32
			shape.bottom_radius = 0
			shape.height = 0.6
			shape.radial_segments = 4
			arrow.mesh = shape
			arrow.material_override = Paint.glow(glow)
			arrow.position.y = 2.2
			root.add_child(arrow)
		_:
			root.add_child(Models.make(MODELS.get(kind, kind), glow))
			if kind == "prisoner":
				var inside := figure("diver", glow, glow, 0.95)
				inside.down = true
				for i in 20:
					inside.pose(0.1)
				root.add_child(inside)
			if kind == "cradle":
				var core := Models.make("core", glow)
				core.name = "core"
				core.position.y = 1.32
				root.add_child(core)
			if kind == "camera":
				_watch(root)
			if kind in ["chest", "crate"]:
				root.add_child(Shine.new())
			if kind == "market":
				var seller := figure("seller", glow, glow, 1.0)
				seller.name = "seller"
				seller.position.z = -0.12
				seller.rotation.y = PI
				root.add_child(seller)
	Night.stand_out(root)
	return root

## How high loose things float over the floor.
const FLOAT := 0.92

## Something that floats and turns, over a ring on the floor and in a beam that you see from afar.
static func _loose(root: Node3D, model: Node3D, glow: Color, size: float) -> void:
	var inner := Node3D.new()
	inner.name = "float"
	inner.position.y = FLOAT
	var sized := Node3D.new()
	sized.scale = Vector3.ONE * size
	sized.add_child(model)
	inner.add_child(sized)
	root.add_child(inner)
	var mark := Node3D.new()
	mark.name = "mark"
	root.add_child(mark)
	for far: float in [0.46, 0.34]:
		var ring := MeshInstance3D.new()
		var shape := TorusMesh.new()
		shape.outer_radius = far
		shape.inner_radius = far - 0.035
		shape.rings = 24
		shape.ring_segments = 4
		ring.mesh = shape
		ring.scale.y = 0.4
		ring.position.y = 0.03
		ring.material_override = Paint.glow(glow, 1.4)
		mark.add_child(ring)
	var beam := MeshInstance3D.new()
	var tall := CylinderMesh.new()
	tall.top_radius = 0.3
	tall.bottom_radius = 0.36
	tall.height = 2.7
	tall.radial_segments = 16
	tall.cap_top = false
	tall.cap_bottom = false
	beam.mesh = tall
	beam.position.y = 1.36
	beam.material_override = Paint.ray(glow, 0.13)
	mark.add_child(beam)
	var light := OmniLight3D.new()
	light.light_color = glow
	light.omni_range = 3.2
	light.light_energy = 1.1
	light.position.y = 0.8
	mark.add_child(light)
	for each: GeometryInstance3D in mark.find_children("*", "GeometryInstance3D", true, false):
		each.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Light in the air: soft at its edges, and lines run through it. It fades where you stand in it.
const GAZE := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 ink : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform float much = 0.1;
uniform float far = 8.0;
varying float gone;
void vertex() { gone = 0.5 - VERTEX.y / far; }
void fragment() {
	float edge = smoothstep(0.0, 0.75, abs(dot(normalize(NORMAL), normalize(VIEW))));
	float line = 0.65 + 0.35 * step(0.82, fract(gone * 9.0 - TIME * 0.9));
	float close = smoothstep(0.5, 3.0, -VERTEX.z);
	ALBEDO = ink.rgb;
	ALPHA = much * edge * line * close * pow(max(1.0 - gone, 0.0), 1.4) * 1.6;
}"

## What a camera sees: a cone in the air, and a spot of light on the floor.
static func _watch(root: Node3D) -> void:
	var head: Node3D = root.find_child("head", true, false)
	var cone := MeshInstance3D.new()
	cone.name = "cone"
	var shape := CylinderMesh.new()
	var far := 8.0
	shape.top_radius = 0.06
	shape.bottom_radius = far * 0.44
	shape.height = far
	shape.radial_segments = 20
	shape.cap_top = false
	shape.cap_bottom = false
	cone.mesh = shape
	cone.rotation.x = PI / 2
	cone.position = Vector3(0, 0.19, -0.42 - far / 2)
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Its own material, since each camera has a colour of its own.
	var paint := ShaderMaterial.new()
	if not Paint.kept.has("gaze"):
		Paint.kept.gaze = Shader.new()
		Paint.kept.gaze.code = GAZE
	paint.shader = Paint.kept.gaze
	paint.set_shader_parameter("far", far)
	cone.material_override = paint
	head.add_child(cone)
	var lamp := SpotLight3D.new()
	lamp.name = "lamp"
	lamp.spot_range = 15
	lamp.spot_angle = 24
	lamp.light_energy = 2.2
	lamp.position = Vector3(0, 0.19, -0.45)
	head.add_child(lamp)

## The lid flies open, light breaks out, and then it slowly goes dark.
static func burst_open(look: Node3D, glow: Color) -> void:
	var lid: Node3D = look.find_child("lid", true, false)
	var latch: Node3D = look.find_child("latch", true, false)
	var shine: Shine = look.get_node_or_null("shine")
	if not look.is_inside_tree():
		if shine:
			shine.free()
		lid.rotation.x = -1.9
		_dim(look)
		return
	if shine:
		shine.end()
	var light := OmniLight3D.new()
	light.light_color = glow
	light.light_specular = 0.0
	light.omni_range = 6
	light.light_energy = 0
	light.position = Vector3(0, 0.7, 0.1)
	look.add_child(light)
	var stood := look.scale
	var play := look.create_tween()
	# It ducks for a moment, as if something in it wants to get out.
	play.tween_property(look, "scale", stood * Vector3(1.07, 0.86, 1.07), 0.07)
	play.parallel().tween_property(latch, "rotation:x", -1.4, 0.07)
	play.tween_property(look, "scale", stood * Vector3(0.95, 1.12, 0.95), 0.08)
	play.parallel().tween_property(lid, "rotation:x", -2.15, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	play.parallel().tween_property(light, "light_energy", 6.0, 0.1)
	play.tween_property(look, "scale", stood, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	play.parallel().tween_property(lid, "rotation:x", -1.9, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	play.tween_property(light, "light_energy", 0.0, 1.4)
	play.tween_callback(_dim.bind(look))
	play.tween_callback(light.queue_free)

static func _dim(look: Node3D) -> void:
	Models.dress(look, Color(0.16, 0.2, 0.22), Color(0.3, 0.3, 0.3))

## Dims something that has been used.
static func spend(look: Node3D) -> void:
	_dim(look)
	for pair in [["lid", Vector3(-1.9, 0, 0)], ["lever", Vector3(2.3, 0, 0)]]:
		var part := look.find_child(pair[0], true, false)
		if part and part.is_inside_tree():
			part.create_tween().tween_property(part, "rotation", pair[1], 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var wheel: Node3D = look.find_child("wheel", true, false)
	if wheel and wheel.is_inside_tree():
		# One last pull until it sits tight, and it springs back a little.
		wheel.create_tween().tween_property(wheel, "rotation:y", wheel.rotation.y - 0.7, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## A valve is shut hand over hand: so many pulls, and so far with each of them.
const PULLS := 6
const PULL := 1.9

## How far the wheel of a valve has gone around, when that much of the work is done.
static func wheel_turn(part: float) -> float:
	var pulls := clampf(part, 0, 1) * PULLS
	return (floorf(pulls) + smoothstep(0.0, 0.8, pulls - floorf(pulls))) * PULL

## Shuts to the right, like every tap, and screws itself down while it does.
static func turn_wheel(look: Node3D, part: float) -> void:
	var wheel: Node3D = look.find_child("wheel", true, false)
	wheel.rotation.y = -wheel_turn(part)
	wheel.position.y = 1.3 - 0.12 * clampf(part, 0, 1)
