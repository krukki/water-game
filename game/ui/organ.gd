class_name Organ
extends TextureRect
## A small live 3D picture inside the display: the heart in its jar, or the round of the gun you hold.

const PIXELS := 232
var stage: SubViewport
var parts := {}
var rest := {}
var shown: Node3D
var showing := ""
var beats := 0.0
var flinch := 0.0
var level := 1.0
var glance := Vector2.ZERO
var blink := 2.0
var clock := 0.0
var jump := 0.0
var last_hurt := 9.0
var skin: StandardMaterial3D
var fluid: StandardMaterial3D
## The colour that goes with how you are doing.
var mood := Color(0.2, 1, 0.8)

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	expand_mode = EXPAND_IGNORE_SIZE
	stage = SubViewport.new()
	stage.size = Vector2i(PIXELS, PIXELS)
	stage.transparent_bg = true
	stage.own_world_3d = true
	stage.msaa_3d = Viewport.MSAA_2X
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(stage)
	var eye := Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = 2.3
	eye.position = Vector3(0, 0.55, 5)
	eye.rotation.x = -0.1
	stage.add_child(eye)
	var world := WorldEnvironment.new()
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0, 0, 0, 0)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.75, 0.85, 1)
	air.ambient_light_energy = 0.7
	world.environment = air
	stage.add_child(world)
	for lamp in [[Vector3(-40, -35, 0), Color(1, 0.95, 0.85), 1.7], [Vector3(-10, 140, 0), Color(1, 0.35, 0.8), 1.4], [Vector3(35, 60, 0), Color(0.3, 0.8, 1), 0.7]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = lamp[0]
		sun.light_color = lamp[1]
		sun.light_energy = lamp[2]
		stage.add_child(sun)
	texture = stage.get_texture()

func _show(name: String) -> void:
	if showing == name:
		return
	if shown:
		shown.queue_free()
	showing = name
	shown = Models.make(name, Color(1, 0.9, 0.5), Color.WHITE)
	stage.add_child(shown)
	parts = {}
	rest = {}
	for each in shown.find_children("*", "Node3D", true, false):
		parts[str(each.name)] = each
		rest[str(each.name)] = each.position

func _show_heart() -> void:
	_show("hud_heart")
	skin = StandardMaterial3D.new()
	skin.albedo_texture = Paint.picture("plain")
	skin.roughness = 0.12
	skin.metallic_specular = 0.9
	skin.rim_enabled = true
	skin.rim = 0.7
	fluid = StandardMaterial3D.new()
	fluid.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fluid.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Only the far side of the liquid is drawn, so that the heart stays bright in front of it.
	fluid.cull_mode = BaseMaterial3D.CULL_FRONT
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.7, 1, 1, 0.13)
	glass.roughness = 0.05
	glass.metallic_specular = 1
	glass.rim_enabled = true
	parts.liquid.set_surface_override_material(0, fluid)
	parts.glass.set_surface_override_material(0, glass)
	parts.heart.set_surface_override_material(_tinted(parts.heart), skin)
	parts.lids.set_surface_override_material(0, skin)

func _tinted(which: MeshInstance3D) -> int:
	for i in which.mesh.get_surface_count():
		if which.mesh.surface_get_material(i).resource_name == "tint":
			return i
	return 0

## part is how much health is left, from 0 to 1. since_hurt is in seconds.
func live(delta: float, part: float, since_hurt: float, look := Vector2.ZERO) -> void:
	_show_heart() if showing != "hud_heart" else null
	clock += delta
	if since_hurt < last_hurt:
		flinch = 1
	last_hurt = since_hurt
	flinch = maxf(0, flinch - delta * 2.6)
	level = lerpf(level, part, minf(1, 7 * delta))
	beats += delta * lerpf(3.1, 1.05, clampf(part, 0, 1)) * (0.0 if part <= 0 else 1.0)
	var moment := fmod(beats, 1.0)
	var beat := exp(-moment * 9) + 0.6 * (exp(-(moment - 0.22) * 10) if moment > 0.22 else 0.0)
	mood = Color(0.15, 1, 0.75).lerp(Color(1, 0.85, 0.1), clampf((1 - part) * 2, 0, 1)).lerp(Color(1, 0.12, 0.12), clampf((0.5 - part) * 2.4, 0, 1))
	parts.liquid.scale = Vector3(1, maxf(0.02, level + 0.012 * sin(clock * 4)), 1)
	parts.liquid.rotation.z = 0.05 * sin(clock * 2.3) + flinch * 0.12 * sin(clock * 24)
	fluid.albedo_color = Color(mood.darkened(0.25), 0.72)
	skin.albedo_color = Color(1, 0.27, 0.42).lerp(Color(0.62, 0.30, 0.75), clampf(1 - part, 0, 1) * 0.8).lerp(Color.WHITE, flinch * 0.6)
	var heart: Node3D = parts.heart
	heart.scale = Vector3(1 + 0.11 * beat + 0.12 * flinch, 1 - 0.06 * beat - 0.15 * flinch, 1 + 0.11 * beat)
	# It floats while there is something to float in.
	heart.position = rest.heart + Vector3(0.03 * sin(clock * 1.3) + 0.06 * flinch * sin(clock * 40), minf(0.05 * sin(clock * 1.9), (level - 0.72) * 0.55), 0)
	heart.rotation = Vector3(0, 0.22 * sin(clock * 0.8) + 0.25 * look.x, 0.06 * sin(clock * 1.1) - 0.2 * (1 - part))
	for i in 4:
		parts["arm%d" % i].rotation = Vector3(0.3 * sin(clock * 2.6 + i), 0, 0.28 * sin(clock * 2.1 + i * 1.9) + flinch * 0.5)
	glance = glance.lerp(look, minf(1, 9 * delta))
	parts.pupils.position = rest.pupils + Vector3(glance.x * 0.045 + 0.012 * sin(clock * 0.7), glance.y * 0.04, 0)
	parts.pupils.scale = Vector3.ONE * (1.0 + 0.45 * (1 - part) - 0.4 * flinch)
	blink -= delta
	if blink < -0.12:
		blink = randf_range(1.2, 4)
	var shut := maxf(maxf(0.0, 1.0 - part) * 0.55, maxf(flinch, 1.0 if blink < 0 else 0.0))
	parts.lids.rotation.x = lerpf(-0.9, 0.9, shut) if part > 0 else 1.2
	parts.mouth.scale.y = lerpf(1.0, -1.6, clampf((1 - part) * 1.6, 0, 1)) * (1 + 1.5 * flinch)

func load_round(id: String) -> void:
	_show("round_" + (id if Models.has("round_" + id) else "glock"))

## fired: 1 at the moment of a shot. busy: reloading.
func turn(delta: float, fired: bool, busy: bool) -> void:
	clock += delta
	if fired:
		jump = 1
	jump = maxf(0, jump - delta * 6)
	shown.rotation = Vector3(0.12 * sin(clock * 1.4), shown.rotation.y + delta * (1.6 + 14 * jump + (16.0 if busy else 0.0)), 0.32)
	shown.position = Vector3(0, 0.05 + 0.22 * jump + 0.03 * sin(clock * 2), 0)
	shown.scale = Vector3.ONE * (1.12 + 0.12 * jump)
