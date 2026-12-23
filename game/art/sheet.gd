class_name Sheet
## Collects flat faces that share one material, and makes one mesh of them.

var v := PackedVector3Array()
var n := PackedVector3Array()
var uv := PackedVector2Array()
var c := PackedColorArray()

## Four corners in order around the face.
func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, normal: Vector3, colour: Color, size := 3.0) -> void:
	var facing := (d - a).cross(b - a)
	for p: Vector3 in ([a, b, d, a, d, e] if facing.dot(normal) > 0 else [a, d, b, a, e, d]):
		v.append(p)
		n.append(normal)
		c.append(colour)
		if absf(normal.y) > 0.5:
			uv.append(Vector2(p.x, p.z) / size)
		else:
			uv.append(Vector2(p.x if absf(normal.z) > 0.5 else p.z, -p.y) / size)

func box(centre: Vector3, size: Vector3, colour: Color, scale := 1.0) -> void:
	var h := size / 2
	for axis in 3:
		for way in [-1.0, 1.0]:
			var normal := Vector3.ZERO
			normal[axis] = way
			var u := Vector3.ZERO
			var w := Vector3.ZERO
			u[(axis + 1) % 3] = h[(axis + 1) % 3]
			w[(axis + 2) % 3] = h[(axis + 2) % 3]
			var middle := centre + normal * h[axis]
			quad(middle - u - w, middle + u - w, middle + u + w, middle - u + w, normal, colour, scale)

## A thin line between two places.
func rope(from: Vector3, to: Vector3, thick: float, colour: Color) -> void:
	var way := (to - from).normalized()
	var side := way.cross(Vector3.UP).normalized() * thick / 2
	var above := side.cross(way).normalized() * thick / 2
	for pair in [[side, above], [above, side], [-side, above], [-above, side]]:
		var out: Vector3 = pair[0]
		var wide: Vector3 = pair[1]
		quad(from + out - wide, to + out - wide, to + out + wide, from + out + wide, out.normalized(), colour)

func show(on: Node3D, paint: Material, shadow := true) -> MeshInstance3D:
	if v.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_COLOR] = c
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, paint)
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	if not shadow:
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(shown)
	return shown
