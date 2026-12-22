class_name Looks
## Chunky figures and objects built from boxes. A box is [centre, size, colour], and a colour of null glows.

static var meshes := {}

static func _mesh(key: String, boxes: Array, glow: Color) -> ArrayMesh:
	if meshes.has(key):
		return meshes[key]
	var solid := SurfaceTool.new()
	var bright := SurfaceTool.new()
	solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	bright.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has := [false, false]
	for part in boxes:
		var lit: bool = part[2] != null
		box(solid if lit else bright, part[0], part[1], part[2] if lit else Color.WHITE)
		has[0 if lit else 1] = true
	var mesh := ArrayMesh.new()
	if has[0]:
		solid.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, Paint.solid("metal"))
	if has[1]:
		bright.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, Paint.glow(glow))
	meshes[key] = mesh
	return mesh

static func box(tool: SurfaceTool, centre: Vector3, size: Vector3, colour: Color) -> void:
	var h := size / 2
	for axis in 3:
		for way in [-1.0, 1.0]:
			var normal := Vector3.ZERO
			normal[axis] = way
			var u := Vector3.ZERO
			var v := Vector3.ZERO
			u[(axis + 1) % 3] = h[(axis + 1) % 3]
			v[(axis + 2) % 3] = h[(axis + 2) % 3]
			var middle := centre + normal * h[axis]
			var corners := [middle - u - v, middle + u - v, middle + u + v, middle - u + v]
			var order := [0, 2, 1, 0, 3, 2] if way > 0 else [0, 1, 2, 0, 2, 3]
			for i in order:
				tool.set_normal(normal)
				tool.set_color(colour)
				var c: Vector3 = corners[i]
				tool.set_uv(Vector2(c[(axis + 1) % 3], c[(axis + 2) % 3]) * 1.5)
				tool.add_vertex(c)

static func _shape(kind: String, paint: Color) -> Dictionary:
	var dark := paint.darkened(0.45)
	var light := paint.lightened(0.18)
	var leg := [[Vector3(0, -0.36, 0), Vector3(0.2, 0.72, 0.24), dark], [Vector3(0, -0.7, -0.06), Vector3(0.22, 0.14, 0.36), paint]]
	var person := [
		[Vector3(0, 1.08, 0), Vector3(0.62, 0.66, 0.36), paint], [Vector3(0, 0.76, 0), Vector3(0.5, 0.14, 0.34), dark],
		[Vector3(0, 1.62, 0), Vector3(0.34, 0.34, 0.34), light], [Vector3(0.4, 1.1, -0.12), Vector3(0.18, 0.56, 0.2), dark],
		[Vector3(-0.4, 1.1, -0.12), Vector3(0.18, 0.56, 0.2), dark]]
	match kind:
		"scrapper":
			return {body = person + [[Vector3(0, 1.64, -0.18), Vector3(0.3, 0.07, 0.04), null], [Vector3(0.42, 0.95, -0.55), Vector3(0.05, 0.12, 0.8), null],
				[Vector3(-0.42, 0.95, -0.55), Vector3(0.05, 0.12, 0.8), null], [Vector3(0, 1.9, 0.02), Vector3(0.06, 0.24, 0.4), null]], leg = leg}
		"gunner":
			return {body = person + [[Vector3(0, 1.64, -0.18), Vector3(0.12, 0.12, 0.05), null], [Vector3(0.2, 1.15, -0.5), Vector3(0.12, 0.16, 0.9), dark],
				[Vector3(0.2, 1.15, -0.97), Vector3(0.08, 0.08, 0.06), null], [Vector3(0, 1.2, 0.3), Vector3(0.44, 0.6, 0.24), light], [Vector3(0, 1.3, 0.43), Vector3(0.1, 0.3, 0.03), null]], leg = leg}
		"diver":
			return {body = person + [[Vector3(0, 1.62, -0.02), Vector3(0.42, 0.42, 0.42), light], [Vector3(0, 1.62, -0.22), Vector3(0.28, 0.2, 0.04), null],
				[Vector3(0.15, 1.15, 0.3), Vector3(0.18, 0.6, 0.2), light], [Vector3(-0.15, 1.15, 0.3), Vector3(0.18, 0.6, 0.2), light],
				[Vector3(0, 1.22, -0.19), Vector3(0.36, 0.06, 0.03), null], [Vector3(0.2, 1.15, -0.45), Vector3(0.1, 0.14, 0.7), dark]], leg = leg}
		"enforcer":
			return {body = [[Vector3(0, 1.1, 0), Vector3(0.85, 0.75, 0.55), paint], [Vector3(0, 1.62, 0), Vector3(0.36, 0.28, 0.36), dark], [Vector3(0, 1.64, -0.19), Vector3(0.3, 0.06, 0.04), null],
				[Vector3(0, 1.0, -0.58), Vector3(1.05, 1.25, 0.08), light], [Vector3(0, 1.0, -0.63), Vector3(0.9, 0.05, 0.03), null], [Vector3(0, 1.35, -0.63), Vector3(0.05, 0.5, 0.03), null],
				[Vector3(0.56, 1.2, 0), Vector3(0.24, 0.7, 0.3), dark], [Vector3(-0.56, 1.2, 0), Vector3(0.24, 0.7, 0.3), dark]], leg = leg}
		"skimmer":
			return {body = [[Vector3(0, 0.45, 0), Vector3(0.7, 0.26, 0.8), paint], [Vector3(0, 0.42, -0.42), Vector3(0.24, 0.16, 0.06), null], [Vector3(0.62, 0.5, 0), Vector3(0.6, 0.05, 0.34), dark],
				[Vector3(-0.62, 0.5, 0), Vector3(0.6, 0.05, 0.34), dark], [Vector3(0.88, 0.5, 0), Vector3(0.06, 0.07, 0.36), null], [Vector3(-0.88, 0.5, 0), Vector3(0.06, 0.07, 0.36), null]]}
		"turret":
			return {body = [[Vector3(0, 0.3, 0), Vector3(0.5, 0.6, 0.5), dark], [Vector3(0, 0.8, 0), Vector3(0.5, 0.36, 0.56), paint], [Vector3(0.12, 0.8, -0.55), Vector3(0.1, 0.1, 0.6), dark],
				[Vector3(-0.12, 0.8, -0.55), Vector3(0.1, 0.1, 0.6), dark], [Vector3(0, 1.02, 0), Vector3(0.2, 0.08, 0.3), null]]}
		"drone":
			return {body = [[Vector3(0, 0.25, 0), Vector3(0.34, 0.2, 0.34), paint], [Vector3(0, 0.25, -0.19), Vector3(0.16, 0.08, 0.04), null], [Vector3(0, 0.4, 0), Vector3(0.7, 0.03, 0.1), dark], [Vector3(0, 0.4, 0), Vector3(0.1, 0.03, 0.7), dark]]}
	# Bosses share a heavy frame, with a different silhouette each.
	var boss := person + [[Vector3(0, 1.64, -0.19), Vector3(0.28, 0.08, 0.05), null], [Vector3(0, 1.1, -0.2), Vector3(0.22, 0.22, 0.05), null], [Vector3(0.4, 0.8, -0.15), Vector3(0.26, 0.26, 0.3), light], [Vector3(-0.4, 0.8, -0.15), Vector3(0.26, 0.26, 0.3), light]]
	match kind:
		"boss_warden":
			boss += [[Vector3(0.52, 1.5, 0), Vector3(0.36, 0.26, 0.46), light], [Vector3(-0.52, 1.5, 0), Vector3(0.36, 0.26, 0.46), light], [Vector3(0.52, 1.85, 0), Vector3(0.06, 0.45, 0.06), null], [Vector3(-0.52, 1.85, 0), Vector3(0.06, 0.45, 0.06), null], [Vector3(0.55, 1.0, -0.4), Vector3(0.07, 1.9, 0.07), null]]
		"boss_static":
			for i in 6:
				boss.append([Vector3(cos(i * TAU / 6) * 0.42, 1.95 + 0.1 * (i % 2), sin(i * TAU / 6) * 0.42), Vector3(0.07, 0.5, 0.07), null if i % 2 else dark])
			boss += [[Vector3(0, 0.5, 0), Vector3(0.8, 0.5, 0.7), dark]]
		"boss_anchor":
			boss += [[Vector3(0, 1.35, 0.1), Vector3(1.2, 0.4, 0.6), light], [Vector3(0.75, 0.8, -0.3), Vector3(0.14, 1.5, 0.14), dark], [Vector3(0.75, 0.1, -0.3), Vector3(0.8, 0.16, 0.18), light], [Vector3(0, 1.58, 0.1), Vector3(1.0, 0.05, 0.3), null]]
		"boss_kingfisher":
			boss += [[Vector3(0, 1.62, -0.4), Vector3(0.1, 0.1, 0.5), null], [Vector3(0.75, 1.4, 0.2), Vector3(0.9, 0.06, 0.4), light], [Vector3(-0.75, 1.4, 0.2), Vector3(0.9, 0.06, 0.4), light], [Vector3(0.2, 1.1, -0.8), Vector3(0.08, 0.08, 1.5), dark]]
		_:
			boss += [[Vector3(0, 1.9, 0), Vector3(0.5, 0.1, 0.5), null], [Vector3(0, 0.75, 0.25), Vector3(0.9, 1.4, 0.08), Color(0.35, 0.05, 0.1)], [Vector3(0.45, 1.45, 0), Vector3(0.3, 0.14, 0.44), null], [Vector3(-0.45, 1.45, 0), Vector3(0.3, 0.14, 0.44), null]]
	return {body = boss, leg = leg}

static func figure(kind: String, paint: Color, glow: Color, size: float) -> Node3D:
	# A little of the glow colour in the armour tells the kinds apart in the dark.
	paint = paint.lerp(glow, 0.14).lightened(0.16)
	var shape := _shape(kind, paint)
	var root := Node3D.new()
	var key := "%s_%s_%s" % [kind, paint.to_html(), glow.to_html()]
	var body := MeshInstance3D.new()
	body.name = "body"
	body.mesh = _mesh(key, shape.body, glow)
	root.add_child(body)
	if shape.has("leg"):
		for side in 2:
			var leg := MeshInstance3D.new()
			leg.name = "leg%d" % side
			leg.mesh = _mesh(key + "_leg", shape.leg, glow)
			leg.position = Vector3(0.17 if side else -0.17, 0.74, 0)
			root.add_child(leg)
	root.scale = Vector3.ONE * size
	return root

static func animate(look: Node3D, stride: float, limp: bool) -> void:
	var body: MeshInstance3D = look.get_child(0)
	if look.get_child_count() > 2:
		var swing := sin(stride * 3.2 / look.scale.x) * 0.7
		look.get_child(1).rotation.x = swing
		look.get_child(2).rotation.x = -swing
		body.position.y = absf(sin(stride * 3.2 / look.scale.x)) * 0.05
	look.rotation.x = lerpf(look.rotation.x, 0.5 if limp else 0.0, 0.2)
	if look.has_meta("flash"):
		var left: int = look.get_meta("flash") - 1
		if left <= 0:
			look.remove_meta("flash")
			body.material_overlay = null
		else:
			look.set_meta("flash", left)

static func flash(look: Node3D) -> void:
	look.set_meta("flash", 4)
	look.get_child(0).material_overlay = Paint.flash()

static func item(kind: String, id: String) -> Node3D:
	var steel := Color(0.24, 0.27, 0.3)
	var dark := Color(0.12, 0.13, 0.16)
	var glow := Color(0.4, 1, 0.9)
	var boxes := []
	match kind:
		"chest":
			glow = Color(1, 0.8, 0.3)
			boxes = [[Vector3(0, 0.35, 0), Vector3(1.1, 0.7, 0.7), steel], [Vector3(0, 0.72, 0), Vector3(1.16, 0.1, 0.76), dark], [Vector3(0, 0.45, 0.37), Vector3(0.24, 0.18, 0.04), null], [Vector3(0, 0.45, -0.37), Vector3(0.24, 0.18, 0.04), null]]
		"reactor":
			glow = Color(1, 0.35, 0.3)
			boxes = [[Vector3(0, 0.3, 0), Vector3(2.4, 0.6, 2.4), dark], [Vector3(0, 1.7, 0), Vector3(1.0, 2.4, 1.0), null], [Vector3(0, 3.1, 0), Vector3(2.0, 0.4, 2.0), steel]]
			for corner in [Vector3(0.8, 1.7, 0.8), Vector3(-0.8, 1.7, 0.8), Vector3(0.8, 1.7, -0.8), Vector3(-0.8, 1.7, -0.8)]:
				boxes.append([corner, Vector3(0.24, 2.6, 0.24), steel])
		"terminal":
			glow = Color(0.3, 0.8, 1)
			boxes = [[Vector3(0, 0.6, 0), Vector3(1.0, 1.2, 0.6), steel], [Vector3(0, 1.5, 0), Vector3(1.2, 0.8, 0.14), dark], [Vector3(0, 1.5, 0.09), Vector3(1.0, 0.6, 0.03), null], [Vector3(0, 1.5, -0.09), Vector3(1.0, 0.6, 0.03), null]]
		"valve":
			glow = Color(0.35, 0.7, 1)
			boxes = [[Vector3(0, 0.7, 0), Vector3(0.9, 1.4, 0.9), steel], [Vector3(0, 1.5, 0), Vector3(1.2, 0.12, 0.14), null], [Vector3(0, 1.5, 0), Vector3(0.14, 0.12, 1.2), null], [Vector3(0, 0.2, 0), Vector3(1.3, 0.4, 0.5), dark]]
		"seal":
			glow = Color(1, 0.4, 0.9)
			boxes = [[Vector3(0, 0.2, 0), Vector3(1.4, 0.4, 1.4), dark], [Vector3(0, 1.4, 0), Vector3(0.3, 2.0, 0.3), null], [Vector3(0, 1.4, 0), Vector3(1.1, 0.16, 1.1), steel], [Vector3(0, 2.2, 0), Vector3(0.8, 0.16, 0.8), steel]]
		"vault":
			glow = Color(0.4, 1, 0.5)
			boxes = [[Vector3(0, 0.95, 0), Vector3(1.6, 1.9, 1.3), steel], [Vector3(0, 1.0, 0.67), Vector3(0.6, 0.6, 0.08), null], [Vector3(0, 1.0, -0.67), Vector3(0.6, 0.6, 0.08), null]]
		"bomb":
			glow = Color(1, 0.3, 0.2)
			boxes = [[Vector3(0, 0.4, 0), Vector3(0.8, 0.8, 0.8), dark], [Vector3(0, 0.85, 0), Vector3(0.5, 0.14, 0.5), null], [Vector3(0, 0.4, 0), Vector3(0.9, 0.12, 0.9), Color(0.75, 0.6, 0.1)]]
		"prisoner":
			glow = Color(1, 0.9, 0.5)
			boxes = [[Vector3(0, 0.06, 0), Vector3(1.5, 0.12, 1.5), dark], [Vector3(0, 2.1, 0), Vector3(1.5, 0.12, 1.5), dark], [Vector3(0, 0.9, 0), Vector3(0.5, 1.6, 0.35), Color(0.3, 0.35, 0.4)], [Vector3(0, 2.25, 0), Vector3(0.4, 0.14, 0.4), null]]
			for i in 12:
				var side := (i % 4 - 1.5) * 0.45
				boxes.append([[Vector3(side, 1.05, 0.7), Vector3(side, 1.05, -0.7), Vector3(0.7 * (1 if i % 2 else -1), 1.05, side)][i / 4], Vector3(0.06, 2, 0.06), steel])
		"relay":
			glow = Color(1, 0.6, 0.2)
			boxes = [[Vector3(0, 1.6, 0), Vector3(0.2, 3.2, 0.2), steel], [Vector3(0, 3.2, 0), Vector3(0.9, 0.1, 0.9), dark], [Vector3(0, 3.4, 0), Vector3(0.3, 0.3, 0.3), null], [Vector3(0, 0.5, 0), Vector3(0.8, 1.0, 0.6), dark]]
		"bench":
			glow = Color(1, 0.55, 0.15)
			boxes = [[Vector3(0, 0.45, 0), Vector3(1.8, 0.9, 0.9), dark], [Vector3(0, 0.95, 0), Vector3(1.9, 0.1, 1.0), steel], [Vector3(-0.4, 1.2, 0), Vector3(0.14, 0.5, 0.14), null], [Vector3(0.4, 1.2, 0), Vector3(0.14, 0.5, 0.14), null], [Vector3(0, 1.5, 0), Vector3(1.1, 0.1, 0.2), steel]]
		"idol":
			glow = Color(0.9, 0.25, 0.65)
			boxes = [[Vector3(0, 0.15, 0), Vector3(1.0, 0.3, 1.0), dark], [Vector3(0, 0.95, 0), Vector3(0.6, 1.3, 0.5), Color(0.1, 0.2, 0.18)], [Vector3(0, 1.75, 0), Vector3(0.8, 0.5, 0.6), Color(0.12, 0.24, 0.2)], [Vector3(0.18, 1.8, 0.31), Vector3(0.16, 0.16, 0.04), null], [Vector3(-0.18, 1.8, 0.31), Vector3(0.16, 0.16, 0.04), null], [Vector3(0.18, 1.8, -0.31), Vector3(0.16, 0.16, 0.04), null], [Vector3(-0.18, 1.8, -0.31), Vector3(0.16, 0.16, 0.04), null]]
			for i in 5:
				boxes.append([Vector3((i - 2) * 0.18, 1.3, 0.3), Vector3(0.09, 0.6 + 0.1 * (i % 2), 0.09), Color(0.12, 0.28, 0.24)])
		"creature":
			glow = {"lamp_squid": Color(1, 0.9, 0.4), "coin_crab": Color(1, 0.65, 0.2), "volt_shrimp": Color(0.4, 0.8, 1), "dart_ray": Color(0.5, 1, 0.6)}.get(id, Color(0.6, 0.2, 1))
			boxes = [[Vector3(0, 0.35, 0), Vector3(0.4, 0.3, 0.55), null], [Vector3(0, 0.5, -0.3), Vector3(0.1, 0.1, 0.1), Color(0.05, 0.05, 0.08)], [Vector3(0.3, 0.3, 0), Vector3(0.3, 0.06, 0.2), steel], [Vector3(-0.3, 0.3, 0), Vector3(0.3, 0.06, 0.2), steel]]
		"camera":
			glow = Color(1, 0.2, 0.2)
			boxes = [[Vector3(0, 2.2, 0), Vector3(0.12, 4.4, 0.12), dark], [Vector3(0, 4.5, 0), Vector3(0.4, 0.3, 0.7), steel], [Vector3(0, 4.5, -0.37), Vector3(0.16, 0.16, 0.04), null], [Vector3(0, 1.0, 0.1), Vector3(0.4, 0.5, 0.2), steel]]
		"chip":
			boxes = [[Vector3(0, 0.8, 0), Vector3(0.42, 0.08, 0.42), dark], [Vector3(0, 0.86, 0), Vector3(0.24, 0.05, 0.24), null], [Vector3(0, 0.74, 0), Vector3(0.5, 0.03, 0.3), null]]
		"gun":
			glow = Color(1, 0.85, 0.5)
			boxes = [[Vector3(0, 0.8, 0), Vector3(0.12, 0.18, 0.9), steel], [Vector3(0, 0.64, 0.25), Vector3(0.1, 0.26, 0.14), dark], [Vector3(0, 0.92, 0), Vector3(0.06, 0.04, 0.6), null]]
		"health":
			glow = Color(0.4, 1, 0.4)
			boxes = [[Vector3(0, 0.6, 0), Vector3(0.36, 0.12, 0.12), null], [Vector3(0, 0.6, 0), Vector3(0.12, 0.36, 0.12), null]]
		_:
			boxes = [[Vector3(0, 0.05, 0), Vector3(1.4, 0.1, 1.4), null]]
	var root := Node3D.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = _mesh("item_%s_%s" % [kind, id if kind == "creature" else ""], boxes, glow)
	root.add_child(mesh)
	return root
