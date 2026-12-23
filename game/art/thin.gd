class_name Thin
## Keeps the drawing light. Shapes get coarser versions of themselves for when they are far away,
## and what there is a lot of is drawn in groups, so that only the groups in view cost anything.

static var kept := {}

## The same shape with coarser steps, which the engine changes to with the distance.
static func steps(name: String, mesh: Mesh) -> Mesh:
	if not kept.has(name):
		var made := ImporterMesh.new()
		for i in mesh.get_surface_count():
			made.add_surface(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(i), [], {}, mesh.surface_get_material(i))
		made.generate_lods(60, 25, [])
		kept[name] = made.get_mesh()
	return kept[name]

## Only a part of the faces, for what is never seen from close by. The steps are not always there: then it stays whole.
static func coarse(name: String, mesh: Mesh, part: float) -> Mesh:
	var key := "%s %.2f" % [name, part]
	if kept.has(key):
		return kept[key]
	var made := ArrayMesh.new()
	var from: ImporterMesh = ImporterMesh.new()
	for i in mesh.get_surface_count():
		from.add_surface(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(i), [], {}, mesh.surface_get_material(i))
	from.generate_lods(60, 25, [])
	for i in mesh.get_surface_count():
		var arrays := from.get_surface_arrays(i)
		var best: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var goal := best.size() * part
		for step in from.get_surface_lod_count(i):
			var other := from.get_surface_lod_indices(i, step)
			if absf(other.size() - goal) < absf(best.size() - goal):
				best = other
		arrays[Mesh.ARRAY_INDEX] = best
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		made.surface_set_material(i, mesh.surface_get_material(i))
	kept[key] = made
	return made

## Puts places that lie close together in one group: a group is what lies in one block of this many metres.
static func groups(spots: Array, size: float) -> Array:
	var found := {}
	for spot: Transform3D in spots:
		var block := Vector3i((spot.origin / size).floor())
		if not found.has(block):
			found[block] = []
		found[block].append(spot)
	return found.values()

static func many(mesh: Mesh, spots: Array, paint: Material) -> MultiMeshInstance3D:
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = MultiMesh.new()
	shown.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	shown.multimesh.mesh = mesh
	shown.multimesh.instance_count = spots.size()
	shown.material_override = paint
	for i in spots.size():
		shown.multimesh.set_instance_transform(i, spots[i])
	return shown
