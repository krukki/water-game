extends Node3D
## Shows models in a row and saves a picture: godot --path game res://tests/gallery.tscn -- <picture> <height> <model> <model> ...
func _ready() -> void:
	var words := OS.get_cmdline_user_args()
	var tall := float(words[1])
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0.62, 0.55, 0.78)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.85, 0.8, 1)
	air.ambient_light_energy = 0.75
	var world := WorldEnvironment.new()
	world.environment = air
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var models := words.slice(2)
	for i in models.size() * 2:
		var bits := models[i % models.size()].split(":")
		var one: Node3D
		if bits[0] == "hero":
			# hero:helmet:suit:back:colour:light
			one = Looks.hero({helmet = bits[1], suit = bits[2], back = bits[3], colour = bits[4], light = bits[5]})
			for k in 20:
				one.pose(0.1)
		else:
			one = Models.make(bits[0], Color(bits[1]) if bits.size() > 1 and bits[1] != "open" else Color(0.4, 1, 0.8))
		# With "open" behind it, a chest shows what is in it.
		var lid := one.find_child("lid", true, false)
		if lid and bits[-1] == "open":
			lid.rotation.x = -1.9
		var turn := 200.0 if i < models.size() else 30.0
		one.rotation_degrees.y = turn
		one.position = Vector3((i % models.size() - (models.size() - 1) / 2.0) * tall * 1.0, 0 if i < models.size() else tall * 1.25, 0)
		add_child(one)
	var eye := Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = tall * 2.6
	eye.position = Vector3(0, tall * 1.15 + 2, 12)
	eye.rotation_degrees.x = -9.4
	add_child(eye)
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://../builds/pictures/%s.png" % words[0])
	get_tree().quit()
