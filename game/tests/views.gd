extends Node3D
## Pictures from chosen places: godot --path game res://tests/views.tscn -- city|house <name:x,y,z,yaw,pitch> ...
## <name:HALL_NAME:x,y,z,yaw,pitch> counts from the corner of a hall. HALLS=ONE,THE_OTHER makes sure that they are there.
## tunnels takes one of every kind of tunnel.
## halls looks at every hall that HALLS asks for from four places, two of them on its highest floor.
## windows looks at the other halls through eight windows, with clear water and as it is.
## WATER=3 floods the market up to that height.
## LOOK=low uses another quality than high.
## QUICK=1 waits a few frames only, for computers without a graphics card.
## In the house, <name=station,seconds[,row]> uses a station and waits that long first.
func _ready() -> void:
	# SAY=pt takes the pictures in Portuguese.
	Lang.use(OS.get_environment("SAY") if OS.has_environment("SAY") else "en")
	_go.call_deferred()

func _go() -> void:
	var words := OS.get_cmdline_user_args()
	var event := OS.get_environment("EVENT") if OS.has_environment("EVENT") else "calm"
	if OS.has_environment("HOUR"):
		Sea.time = Sea.DAY * float(OS.get_environment("HOUR"))
	var save := Save.new("user://views.json")
	save.data = Save.DEFAULTS.duplicate(true)
	save.data.merge({salvage = 400, rooms = (["crew", "range", "aquarium", "trophies"] if not OS.has_environment("ALL") else ["crew", "range", "aquarium", "trophies", "den", "workshop"]), crew = ["breacher"], team = ["breacher"], pets = ["lamp_squid", "coin_crab"], bosses = ["warden", "static", "anchor"], people = ["moss", "vex", "juno", "pike", "tally"]}, true)
	Game.save = save
	# LOOK=low takes the pictures with that quality. By itself a computer without a graphics card would choose the lowest.
	save.data.settings.quality = OS.get_environment("LOOK") if OS.has_environment("LOOK") else "high"
	Video.use(save.data.settings, get_tree())
	var quick := OS.has_environment("QUICK")
	var eye := Camera3D.new()
	eye.fov = 80
	var stage: Node
	if words[0] == "city":
		var run := Run.new()
		run.manual = true
		run.setup(save, {number = int(OS.get_environment("NUMBER")) if OS.has_environment("NUMBER") else 7, objective = "reactor", boss = "warden", event = event, rivals = [], halls = Array(OS.get_environment("HALLS").replace("_", " ").split(",", false))})
		if OS.has_environment("WATER"):
			run.water = float(OS.get_environment("WATER"))
		stage = run
	else:
		stage = House.new()
		stage.manual = true
	add_child(stage)
	if stage is House:
		var layer := CanvasLayer.new()
		add_child(layer)
		var root := Control.new()
		root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.add_child(root)
		stage.start(save, root)
	add_child(eye)
	eye.make_current()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if stage is Run:
		# Until every mirror has looked around.
		for i in stage.view.mirrors.size() * 7:
			await get_tree().process_frame
	for word in words.slice(1):
		if word == "tunnels":
			# One picture of every kind of tunnel in this market, from its mouth.
			var seen := {}
			for each in stage.city.tunnels:
				if seen.has(each.kind) or FileAccess.file_exists("res://../builds/pictures/t_%s.png" % each.kind):
					continue
				seen[each.kind] = true
				var mouth: Dictionary = each.mouths[0]
				eye.position = mouth.at + Vector3.UP * 1.7 - Vector3(mouth.out.x, 0, mouth.out.y) * 1.5
				eye.rotation = Vector3(0, atan2(-mouth.out.x, -mouth.out.y), 0)
				for i in 8 if quick else 30:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("res://../builds/pictures/t_%s.png" % each.kind)
			continue
		if word == "halls":
			await _halls(stage, eye)
			continue
		if word == "adverts":
			# From under each screen, every third one of them.
			for i in range(0, stage.view.street.screens.size(), 3):
				var one: Dictionary = stage.view.street.screens[i]
				eye.position = one.at + one.out * Vector3(1, 0, 1) * 8.5
				eye.position.y = maxf(stage.city.top_under(eye.position), one.at.y - 6) + 1.7
				eye.look_at(one.at - Vector3.UP * 1.5)
				for k in 8:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("res://../builds/pictures/v_ad_%d.png" % i)
			continue
		if word == "windows":
			await _windows(stage, eye)
			continue
		if "=" in word:
			var how := word.get_slice("=", 1).split(",")
			stage.eye.make_current()
			stage.use(how[0])
			for i in int(float(how[1]) * 60):
				stage.step(1 / 60.0)
				if how.size() > 2 and i == 5:
					stage.menu.column.get_child(int(how[2])).grab_focus()
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://../builds/pictures/v_%s.png" % word.get_slice("=", 0))
			if stage.menu:
				stage.menu.close()
			for i in 120:
				stage.step(1 / 60.0)
			eye.make_current()
			continue
		var name := word.get_slice(":", 0)
		var at := word.get_slice(":", word.count(":")).split_floats(",")
		eye.position = Vector3(at[0], at[1], at[2])
		if word.count(":") > 1:
			# In the tiles of a hall that HALLS asks for.
			eye.position = stage.city.spot_in(word.get_slice(":", 1).replace("_", " "), eye.position)
		eye.rotation_degrees = Vector3(at[4], at[3], 0)
		for i in 6 if quick else 30:
			if stage is House:
				stage.step(1 / 60.0)
			await get_tree().process_frame
		var from := Time.get_ticks_usec()
		for i in 2 if quick else 60:
			await get_tree().process_frame
		print("%s: %.0f frames a second, %d draws" % [name, (2e6 if quick else 60e6) / (Time.get_ticks_usec() - from), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://../builds/pictures/v_%s.png" % name)
	get_tree().quit()

func _windows(run: Run, eye: Camera3D) -> void:
	var panes: ShaderMaterial
	for each in run.find_children("*", "MultiMeshInstance3D", true, false):
		if each.material_override is ShaderMaterial and each.material_override.get_shader_parameter("reach") != null:
			panes = each.material_override
	var capsules: Capsules = run.find_children("*", "", true, false).filter(func(n): return n is Capsules)[0]
	var seen := {}
	for each in capsules.windows:
		if absf(each.out.y) > 0.5 or seen.size() == 8:
			continue
		# How far it is through the water to the next hull.
		var far := 1.0
		while far < 40 and not run.city.shells.any(func(shell): return City.within(shell, each.at + each.out * far) > 0):
			far += 0.5
		if far > 30 or seen.has(each.shell):
			continue
		seen[each.shell] = true
		eye.position = each.at - each.out * 2.2
		eye.look_at(each.at + each.out * 0.01)
		for clear in [true, false]:
			panes.set_shader_parameter("reach", 1e6 if clear else Sea.THICK)
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://../builds/pictures/w%d_%s.png" % [seen.size(), "clear" if clear else "murky"])
		print("window %d in shell %d: %.1f m to the next hull, frames" % [seen.size(), each.shell, far])

## Four pictures of each hall: from the places that lie furthest from its middle and from each other.
func _halls(run: Run, eye: Camera3D) -> void:
	var city := run.city
	for name in OS.get_environment("HALLS").split(",", false):
		var hall := city.hall(name.replace("_", " "))
		var which := city.halls.find(hall)
		var here: Array = Array(city.nodes).filter(func(at): return city.hall_at(at) == which and city.depth(at + Vector3.UP) > 0.8 and Rect2(hall.cells.position * Layout.CELL, hall.cells.size * Layout.CELL).has_point(Vector2(at.x, at.z)))
		var middle: Vector3 = here.reduce(func(a, b): return a + b) / here.size()
		var taken: Array[Vector3] = []
		for i in 4:
			var top: float = here.map(func(at): return at.y).max()
			var pool := here.filter(func(at): return at.y > top - 0.5 if i % 2 else at.y < 0.1)
			var best := Vector3.ZERO
			var most := -1.0
			for at: Vector3 in pool:
				var far := Vector2(at.x - middle.x, at.z - middle.z).length()
				for other in taken:
					far = minf(far, other.distance_to(at))
				far = minf(far, city.ray(at + Vector3.UP * 1.62, (middle + Vector3.UP * 2 - at).normalized(), 30).distance)
				if far > most:
					most = far
					best = at
			taken.append(best)
			eye.position = best + Vector3.UP * 1.62
			eye.look_at(Vector3(middle.x, best.y + (0.2 if i % 2 else 2.2), middle.z))
			for k in 6 if OS.has_environment("QUICK") else 20:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://../builds/pictures/h_%s_%d.png" % [name, i])
			print("%s %d from %s" % [name, i, best])
			_blinding(run, eye)

## Tells what stands where a picture is pure white over a wide spot. A broken shader does that, because the glow spreads it.
func _blinding(run: Run, eye: Camera3D) -> void:
	var image := get_viewport().get_texture().get_image()
	var step := image.get_width() / 60
	var found := []
	for y in range(step, image.get_height() - step, step):
		for x in range(step, image.get_width() - step, step):
			if [Vector2i.ZERO, Vector2i(step, 0), Vector2i(0, step), Vector2i(step, step)].all(func(k): return image.get_pixel(x + k.x, y + k.y).get_luminance() > 0.995):
				found.append(Vector2(x + step / 2, y + step / 2))
	if found.is_empty():
		return
	var middle: Vector2 = found.reduce(func(a, b): return a + b) / found.size() * get_viewport().get_visible_rect().size.x / image.get_width()
	var from := eye.project_ray_origin(middle)
	var way := eye.project_ray_normal(middle)
	print("BLINDING at %s, %d spots:" % [middle, found.size()])
	for each: Node in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if each.is_visible_in_tree() and each.get_aabb().size.length() < 12:
			var at: Vector3 = each.global_transform * each.get_aabb().get_center()
			var far := (at - from).dot(way)
			if far > 0.3 and (from + way * far).distance_to(at) < each.get_aabb().size.length() * 0.5 + 0.2:
				print("  %.1f m  %s  %s" % [far, each.get_path(), each.get_class()])
