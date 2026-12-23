class_name Models
## Loads the Blender models and gives them their materials by name.

static var scenes := {}

static func make(name: String, glow := Color(0.4, 1, 0.8), tint := Color.TRANSPARENT, bold := false) -> Node3D:
	if not scenes.has(name):
		scenes[name] = load("res://art/models/%s.glb" % name)
	var made: Node3D = scenes[name].instantiate()
	dress(made, glow, tint if tint.a > 0 else glow, bold)
	return made

static func has(name: String) -> bool:
	return ResourceLoader.exists("res://art/models/%s.glb" % name)

## Swaps the plain imported materials for the game's own.
static func dress(node: Node, glow: Color, tint: Color, bold := false) -> void:
	if node is MeshInstance3D:
		for i in node.mesh.get_surface_count():
			var from: Material = node.mesh.surface_get_material(i)
			node.set_surface_override_material(i, Paint.surface(from.resource_name if from else "metal", glow, tint, bold))
	for child in node.get_children():
		dress(child, glow, tint, bold)
