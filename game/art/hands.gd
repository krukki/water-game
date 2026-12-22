class_name Hands
extends Node3D
## The gun you see in your own hands.

const SHAPES := {
	"pistol": [[Vector3(0, 0, -0.1), Vector3(0.07, 0.1, 0.36), 0], [Vector3(0, -0.12, 0.05), Vector3(0.06, 0.18, 0.09), 1], [Vector3(0, 0.055, -0.1), Vector3(0.02, 0.015, 0.3), 2]],
	"smg": [[Vector3(0, 0, -0.14), Vector3(0.09, 0.13, 0.5), 0], [Vector3(0, -0.17, -0.1), Vector3(0.05, 0.24, 0.08), 1], [Vector3(0, 0, -0.46), Vector3(0.04, 0.04, 0.16), 1], [Vector3(0.047, 0, -0.14), Vector3(0.01, 0.03, 0.4), 2]],
	"shotgun": [[Vector3(0, 0.02, -0.3), Vector3(0.07, 0.07, 0.75), 1], [Vector3(0, -0.06, -0.3), Vector3(0.1, 0.07, 0.3), 0], [Vector3(0, -0.03, 0.12), Vector3(0.08, 0.13, 0.28), 0], [Vector3(0, 0.06, -0.3), Vector3(0.015, 0.015, 0.7), 2]],
	"harpoon": [[Vector3(0, 0, -0.25), Vector3(0.1, 0.1, 0.8), 0], [Vector3(0, 0.02, -0.75), Vector3(0.03, 0.03, 0.5), 2], [Vector3(0, -0.13, 0.05), Vector3(0.06, 0.18, 0.1), 1], [Vector3(0, 0.1, -0.15), Vector3(0.05, 0.06, 0.2), 1]],
}
var run: Run
var shown: Node3D
var gun: Gun
var light: OmniLight3D

func watch(which: Run) -> void:
	run = which
	light = OmniLight3D.new()
	light.position = Vector3(0.2, -0.1, -1)
	light.omni_range = 9
	light.light_color = Color(1, 0.75, 0.4)
	add_child(light)

func _build() -> void:
	if shown:
		shown.queue_free()
	var kinds := [run._gun_id(gun)]
	var glow := Color(0.1, 0.42, 0.46)
	if gun.data.has("about"):
		glow = Color(0.5, 0.2, 0.4)
		for pair in Data.FUSIONS:
			if Data.FUSIONS[pair].name == gun.data.name:
				kinds = [pair.get_slice("+", 0), pair.get_slice("+", 1)]
	var boxes := []
	var paints := [Color(0.28, 0.31, 0.36), Color(0.13, 0.14, 0.17), null]
	for i in kinds.size():
		for part in SHAPES[kinds[i]]:
			boxes.append([part[0] + Vector3(0, i * 0.11, 0), part[1], paints[part[2]]])
	boxes.append([Vector3(0.03, -0.2, 0.2), Vector3(0.13, 0.13, 0.5), Color(0.16, 0.2, 0.24)])
	boxes.append([Vector3(0.03, -0.13, 0.24), Vector3(0.05, 0.02, 0.3), null])
	shown = Node3D.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = Looks._mesh("hands_" + gun.data.name, boxes, glow)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.add_child(mesh)
	add_child(shown)

func _process(delta: float) -> void:
	var player := run.player
	visible = not player.puppet and not player.camera_spot and player.alive
	if gun != player.gun():
		gun = player.gun()
		_build()
		shown.position.y = -0.7
	var sway := Vector3(sin(player.stride * 1.2) * 0.012, absf(cos(player.stride * 1.2)) * 0.014, 0)
	var rest := Vector3(0.24, -0.24, -0.48) + sway
	if gun.reloading > 0:
		rest += Vector3(0, -0.2, 0.05)
	if run.fx.flash > 0:
		shown.position.z += 0.03
		shown.rotation.x = 0.09
	shown.position = shown.position.lerp(rest, minf(1, 13 * delta))
	shown.rotation = shown.rotation.lerp(Vector3(-0.5 if gun.reloading > 0 else 0.0, 0.04, 0), minf(1, 11 * delta))
	light.light_energy = 2.5 if run.fx.flash > 0 else 0.0
