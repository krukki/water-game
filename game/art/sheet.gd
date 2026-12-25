class_name Sheet
## Collects flat faces that share one material, and makes one mesh of them.

var v := PackedVector3Array()
var n := PackedVector3Array()
var uv := PackedVector2Array()
var c := PackedColorArray()

## Four corners in order around the face.
func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, normal: Vector3, colour: Color, size := 3.0) -> void:
	blend(a, b, d, e, normal, [colour, colour, colour, colour], size)

## The same with a colour for each corner. flip: cuts it along the other diagonal.
func blend(a: Vector3, b: Vector3, d: Vector3, e: Vector3, normal: Vector3, colours: Array, size := 3.0, flip := false) -> void:
	var facing := (d - a).cross(b - a)
	var spots := [a, b, d, e]
	var order := [1, 2, 3, 1, 3, 0] if flip else [0, 1, 2, 0, 2, 3]
	if facing.dot(normal) <= 0:
		order = [1, 3, 2, 1, 0, 3] if flip else [0, 2, 1, 0, 3, 2]
	for i: int in order:
		var p: Vector3 = spots[i]
		v.append(p)
		n.append(normal)
		c.append(colours[i])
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

## A square bar between two places, closed at both ends.
func rope(from: Vector3, to: Vector3, thick: float, colour: Color) -> void:
	_bar(from, to, thick, colour, 4)

## The same, but round enough for a hand.
func pipe(from: Vector3, to: Vector3, thick: float, colour: Color) -> void:
	_bar(from, to, thick, colour, 6)

func _bar(from: Vector3, to: Vector3, thick: float, colour: Color, sides: int) -> void:
	var way := (to - from).normalized()
	var side := way.cross(Vector3.UP if absf(way.y) < 0.99 else Vector3.RIGHT).normalized()
	var above := side.cross(way).normalized()
	# How far a side lies from the middle, and half of its width.
	var far := thick / 2
	var half := far * tan(PI / sides)
	var rim := []
	for i in sides:
		var turn := TAU * i / sides
		var out := side * cos(turn) + above * sin(turn)
		var wide := (above * cos(turn) - side * sin(turn)) * half
		quad(from + out * far - wide, to + out * far - wide, to + out * far + wide, from + out * far + wide, out, colour)
		rim.append(out * far - wide)
	for end in [[from, -way], [to, way]]:
		for i in range(0, sides, 2):
			quad(end[0], end[0] + rim[i], end[0] + rim[(i + 1) % sides], end[0] + rim[(i + 2) % sides], end[1], colour)

## A plank on its edge that may slope: from one place to another, so far below and above that line, and so thick.
func board(from: Vector3, to: Vector3, below: float, above: float, thick: float, colour: Color) -> void:
	var along := (to - from) * Vector3(1, 0, 1)
	var side := along.normalized().cross(Vector3.UP).normalized()
	var h := side * thick / 2
	var low := Vector3.DOWN * below
	var high := Vector3.UP * above
	for way in [-1, 1]:
		quad(from + h * way + low, to + h * way + low, to + h * way + high, from + h * way + high, side * way, colour)
	var lean := (to - from).normalized().cross(side).normalized()
	lean *= signf(lean.y)
	quad(from - h + high, to - h + high, to + h + high, from + h + high, lean, colour)
	quad(from - h + low, to - h + low, to + h + low, from + h + low, -lean, colour)
	for end in [[from, -along.normalized()], [to, along.normalized()]]:
		quad(end[0] - h + low, end[0] + h + low, end[0] + h + high, end[0] - h + high, end[1], colour)

func show(on: Node3D, paint: Material, shadow := true, called := "") -> MeshInstance3D:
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
	if called:
		shown.name = called
	on.add_child(shown)
	return shown
