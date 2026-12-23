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

const GLOWS := {chest = Color(1, 0.75, 0.2), crate = Color(1, 0.25, 0.3), reactor = Color(1, 0.3, 0.25), terminal = Color(0.3, 0.8, 1), valve = Color(0.35, 0.7, 1), seal = Color(1, 0.35, 0.9),
	vault = Color(0.4, 1, 0.5), bomb = Color(1, 0.25, 0.15), prisoner = Color(1, 0.9, 0.4), relay = Color(1, 0.55, 0.15), bench = Color(1, 0.5, 0.1), idol = Color(0.95, 0.2, 0.65),
	camera = Color(1, 0.2, 0.2), chip = Color(0.3, 1, 0.9), gun = Color(1, 0.8, 0.4), health = Color(0.4, 1, 0.35), dock = Color(0.4, 1, 0.7), lift = Color(1, 0.8, 0.2),
	lamp_squid = Color(1, 0.9, 0.4), coin_crab = Color(1, 0.75, 0.2), volt_shrimp = Color(0.5, 0.85, 1), dart_ray = Color(0.7, 1, 0.6), blackwater_eel = Color(0.75, 0.3, 1)}
const MODELS := {reactor = "reactor_core", prisoner = "cage", crate = "gun_chest"}

static func item(kind: String, id: String) -> Node3D:
	var root := Node3D.new()
	var glow: Color = GLOWS.get(id if kind == "creature" else kind, Color.WHITE)
	match kind:
		"creature":
			root.add_child(Models.make(id, glow, glow, true))
		"gun":
			var gun := Models.make(id if Models.has(id) else "glock", glow, glow, true)
			for part in ["handR", "handL"]:
				gun.find_child(part, true, false).visible = false
			gun.scale = Vector3.ONE * 1.8
			gun.position = Vector3(0, 0.75, 0.2)
			root.add_child(gun)
		"lift":
			if id != "":
				root.add_child(Models.make("lift_button", glow))
		"dock":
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
	Night.stand_out(root)
	return root

## Dims something that has been used.
static func spend(look: Node3D) -> void:
	Models.dress(look, Color(0.16, 0.2, 0.22), Color(0.3, 0.3, 0.3))
	for pair in [["lid", Vector3(-1.9, 0, 0)], ["wheel", Vector3(0, 0, 4.7)]]:
		var part := look.find_child(pair[0], true, false)
		if part and part.is_inside_tree():
			part.create_tween().tween_property(part, "rotation", pair[1], 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
