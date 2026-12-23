class_name Bench
## Barrels, sights and colours for each gun. You buy them at home, once for each gun.

const BARRELS := {
	"long": {name = "Long Barrel", about = "Shots reach further and stray less", cost = 120, times = {range = 1.3, spread = 0.6}},
	"brake": {name = "Muzzle Brake", about = "It kicks much less", cost = 200, times = {kick = 0.55}},
	"rapid": {name = "Rapid Barrel", about = "Shoots 12% faster", cost = 450, times = {rate = 1.12}},
	"heavy": {name = "Heavy Barrel", about = "Hits 12% harder", cost = 800, times = {damage = 1.12}},
}
const SIGHTS := {
	"dot": {name = "Red Dot", about = "You keep your speed while you aim", cost = 100, times = {}, gives = {light = true}},
	"scope": {name = "Scope", about = "See much closer when you aim, and stray less", cost = 220, times = {spread = 0.85}, gives = {zoom = 0.5}},
	"hunter": {name = "Hunter Sight", about = "Headshots hit 15% harder", cost = 700, times = {}, gives = {heads = 1.15}},
}
const PAINTS := {
	"mint": {name = "Mint", cost = 60, colour = Color(0.35, 0.95, 0.72)},
	"coral": {name = "Coral", cost = 60, colour = Color(1, 0.42, 0.38)},
	"violet": {name = "Violet", cost = 60, colour = Color(0.58, 0.35, 1)},
	"bone": {name = "Bone", cost = 120, colour = Color(0.95, 0.9, 0.78)},
	"ink": {name = "Ink", cost = 200, colour = Color(0.12, 0.13, 0.2)},
	"chrome": {name = "Chrome", cost = 600, colour = Color(0.85, 0.92, 1), shine = true},
	"gold": {name = "Solid Gold", cost = 1500, colour = Color(1, 0.72, 0.18), shine = true},
	"abyss": {name = "Abyss", cost = 2500, colour = Color(0.10, 0.05, 0.2), glow = Color(0.5, 0.15, 1)},
}
## What each part of a gun can be, in the order of the menu.
const PARTS := {barrel = BARRELS, sight = SIGHTS, paint = PAINTS}
const NONE := {owned = [], barrel = "", sight = "", paint = ""}

## What is on a gun: {owned, barrel, sight, paint}.
static func on(data: Dictionary, id: String) -> Dictionary:
	return data.bench.get(id, NONE)

## A gun with everything that you put on it. Two guns in one have the parts of both.
static func gun(data: Dictionary, id: String) -> Dictionary:
	var made := Data.gun(id)
	var changed := false
	for each in id.split("+"):
		var has := on(data, each)
		for from in [BARRELS.get(has.barrel, {}), SIGHTS.get(has.sight, {})]:
			if from.is_empty():
				continue
			if not changed:
				made = made.duplicate()
				changed = true
			for key in from.times:
				made[key] *= from.times[key]
			made.merge(from.get("gives", {}), true)
	return made

static func owns(data: Dictionary, id: String, part: String) -> bool:
	return part in on(data, id).owned

static func buy(data: Dictionary, id: String, slot: String, part: String) -> bool:
	var cost: int = PARTS[slot][part].cost
	if owns(data, id, part) or data.salvage < cost:
		return false
	data.salvage -= cost
	if not data.bench.has(id):
		data.bench[id] = NONE.duplicate(true)
	data.bench[id].owned.append(part)
	data.bench[id][slot] = part
	return true

## Puts it on, or takes it off again.
static func put(data: Dictionary, id: String, slot: String, part: String) -> void:
	if owns(data, id, part):
		data.bench[id][slot] = "" if data.bench[id][slot] == part else part

## It comes from a file, so nothing in it is certain.
static func tidy(found: Dictionary) -> Dictionary:
	var clean := {}
	for id in found:
		if not Data.GUNS.has(id) or not found[id] is Dictionary:
			continue
		var from: Dictionary = found[id]
		var owned = from.get("owned", [])
		var one := NONE.duplicate(true)
		if owned is Array:
			for part in owned:
				if part is String and part not in one.owned and PARTS.values().any(func(all): return all.has(part)):
					one.owned.append(part)
		for slot in PARTS:
			var now = from.get(slot, "")
			if now is String and PARTS[slot].has(now) and now in one.owned:
				one[slot] = now
		clean[id] = one
	return clean

static func total() -> int:
	var much := 0
	for slot in PARTS:
		for part in PARTS[slot]:
			much += PARTS[slot][part].cost
	return much * Data.GUNS.size()

# --- How it looks.

## How far a sight stands above the iron one.
const RAISE := 0.030

## Puts the barrel, the sight and the colour on a model of a gun. line: how high its own sights are.
static func fit(model: Node3D, has: Dictionary, line: float) -> void:
	if has.paint:
		for name in ["body", "slide", "mag"]:
			_paint(model.find_child(name, true, false), PAINTS[has.paint])
	var body: Node3D = model.find_child("body", true, false)
	var muzzle: Node3D = model.find_child("muzzle", true, false)
	if has.barrel:
		var at := muzzle.position
		var long: float = {long = 0.13, brake = 0.065, rapid = 0.075, heavy = 0.09}[has.barrel]
		var wide: float = {long = 0.011, brake = 0.016, rapid = 0.014, heavy = 0.021}[has.barrel]
		_rod(body, at + Vector3(0, 0, -long / 2), wide, long, Color(0.24, 0.26, 0.32))
		match has.barrel:
			"long":
				_rod(body, at + Vector3(0, 0, -long), 0.015, 0.02, Color(0.6, 0.65, 0.72))
			"brake":
				for i in 3:
					_box(body, at + Vector3(0, 0, -0.016 - i * 0.017), Vector3(0.042, 0.008, 0.007), Color(1, 0.55, 0.15), 1.5)
			"rapid":
				for i in 3:
					_rod(body, at + Vector3(cos(i * TAU / 3 + PI / 2) * 0.012, sin(i * TAU / 3 + PI / 2) * 0.012, -long / 2 - 0.006), 0.0065, long, Color(0.75, 0.8, 0.88))
			"heavy":
				for i in 2:
					_rod(body, at + Vector3(0, 0, -0.025 - i * 0.04), 0.0235, 0.007, Color(1, 0.25, 0.3), 1.6)
		muzzle.position.z -= long
	if has.sight:
		var at := Vector3(0, line + RAISE, -0.06)
		# A foot that reaches down to the gun, however high its own sights are.
		var foot := line + RAISE - 0.024 - 0.045
		_box(body, Vector3(0, 0.045 + foot / 2, -0.06), Vector3(0.012, foot, 0.034), Color(0.16, 0.17, 0.22))
		match has.sight:
			"dot", "hunter":
				var half := 0.021
				var ink := Color(0.16, 0.17, 0.22)
				for side in [-1, 1]:
					_box(body, at + Vector3(side * half, 0, 0), Vector3(0.004, half * 2, 0.016), ink)
				_box(body, at + Vector3(0, half, 0), Vector3(half * 2 + 0.004, 0.004, 0.016), ink)
				_box(body, at + Vector3(0, -half - 0.004, 0), Vector3(half * 2 + 0.004, 0.012, 0.030), ink)
				if has.sight == "dot":
					_box(body, at, Vector3(0.0026, 0.0026, 0.001), Color(1, 0.12, 0.1), 3.0)
				else:
					for way in [Vector3(0.007, 0, 0), Vector3(-0.007, 0, 0), Vector3(0, 0.007, 0), Vector3(0, -0.007, 0)]:
						_box(body, at + way, Vector3(0.007, 0.0016, 0.001) if way.y == 0 else Vector3(0.0016, 0.007, 0.001), Color(0.3, 1, 0.45), 3.0)
			"scope":
				for z in [0.045, 0.0, -0.045]:
					_hoop(body, at + Vector3(0, 0, z), 0.026 if z != 0 else 0.0235, Color(0.16, 0.17, 0.22))
				for i in 10:
					var angle := TAU * i / 10
					_box(body, at + Vector3(cos(angle), sin(angle), 0) * 0.0245, Vector3(0.004, 0.016, 0.09), Color(0.20, 0.22, 0.28), 0.0, angle)
				_box(body, at + Vector3(0, -0.032, 0), Vector3(0.014, 0.016, 0.05), Color(0.16, 0.17, 0.22))
				_box(body, at, Vector3(0.0016, 0.044, 0.001), Color(0.3, 0.95, 1), 1.0)
				_box(body, at, Vector3(0.044, 0.0016, 0.001), Color(0.3, 0.95, 1), 1.0)

static func _add(to: Node3D, mesh: Mesh, at: Vector3, colour: Color, light: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	var paint: Material
	if light > 0:
		paint = Paint.glow(colour, light)
	else:
		paint = _metal(colour)
	# As a material of the surface, so that a held gun can change it like all the others.
	node.set_surface_override_material(0, paint)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(node)
	return node

static func _box(to: Node3D, at: Vector3, size: Vector3, colour: Color, light := 0.0, turned := 0.0) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_add(to, mesh, at, colour, light).rotation.z = turned

static func _rod(to: Node3D, at: Vector3, wide: float, long: float, colour: Color, light := 0.0) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = wide
	mesh.bottom_radius = wide
	mesh.height = long
	mesh.radial_segments = 10
	mesh.rings = 1
	_add(to, mesh, at, colour, light).rotation.x = PI / 2

static func _hoop(to: Node3D, at: Vector3, wide: float, colour: Color) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = wide - 0.003
	mesh.outer_radius = wide + 0.004
	mesh.rings = 14
	mesh.ring_segments = 5
	_add(to, mesh, at, colour, 0).rotation.x = PI / 2

static func _metal(colour: Color) -> StandardMaterial3D:
	var key := "bench_" + colour.to_html()
	if not Paint.kept.has(key):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = colour
		paint.roughness = 0.4
		paint.metallic_specular = 0.7
		Paint.kept[key] = paint
	return Paint.kept[key]

## Two tones of one colour: metal is darker than plates, and rubber stays as it is.
static func _paint(node: Node, look: Dictionary) -> void:
	if node == null or node.name in ["handR", "handL"]:
		return
	if node is MeshInstance3D:
		for i in node.mesh.get_surface_count():
			var from: Material = node.mesh.surface_get_material(i)
			var name: String = from.resource_name if from else "metal"
			var tone: float = {metal = 0.72, plate = 1.0, wood = 0.42, tint = 1.0, plain = 0.85}.get(name, 0.0)
			if tone > 0:
				node.set_surface_override_material(i, _coat(name, tone, look))
	for child in node.get_children():
		_paint(child, look)

static func _coat(name: String, tone: float, look: Dictionary) -> StandardMaterial3D:
	var key := "coat_%s_%s" % [name, look.name]
	if not Paint.kept.has(key):
		var paint: StandardMaterial3D = Paint.surface(name, Color.WHITE, Color.WHITE, true).duplicate()
		paint.vertex_color_use_as_albedo = false
		paint.albedo_color = Color(look.colour * tone * 1.15, 1)
		if look.get("shine", false):
			paint.metallic = 0.75
			paint.roughness = 0.2
			paint.emission_enabled = true
			paint.emission = look.colour * 0.18 * tone
		if look.has("glow"):
			paint.emission_enabled = true
			paint.emission = look.glow * (0.32 if name != "metal" else 0.08)
		Paint.kept[key] = paint
	return Paint.kept[key]
