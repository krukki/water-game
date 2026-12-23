extends Node3D
## What a frame costs: godot --path game --resolution 1920x1080 res://tests/weight.tscn -- [parts] [quality ...]
## The names of qualities measure those, one after the other. parts then turns off one thing at a time.
## STRESS=2 draws the qualities twice as wide and high. NUMBER=7 picks the market, CROWD=40 calls that many enemies, SPOTS=3 looks from fewer places.

var run: Run

func _ready() -> void:
	_go.call_deferred()

func _go() -> void:
	var words := OS.get_cmdline_user_args()
	var save := Save.new("user://weight.json")
	save.data = Save.DEFAULTS.duplicate(true)
	Game.save = save
	save.data.settings.merge({vsync = false, quality = "high"}, true)
	Video.use(save.data.settings, get_tree())
	Engine.max_fps = 0
	var from := Time.get_ticks_msec()
	run = Run.new()
	run.setup(save, {number = int(OS.get_environment("NUMBER")) if OS.has_environment("NUMBER") else 7, objective = "data", boss = "warden", event = "calm", rivals = []})
	add_child(run)
	print("built in %d ms, %d nodes, %d bodies" % [Time.get_ticks_msec() - from, get_tree().get_node_count(), run.bodies.size()])
	var layer := CanvasLayer.new()
	add_child(layer)
	var hud := Hud.new()
	layer.add_child(hud)
	if hud.has_method("watch"):
		hud.watch(run)
	run.player.bot = Bot.new(run)
	run.player.bot.idle = true
	run.player.bot.tough = true
	run.quiet = true
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var many := int(OS.get_environment("SPOTS")) if OS.has_environment("SPOTS") else 6
	var spots := []
	for i in run.city.halls.size():
		var here := Array(run.city.nodes).filter(func(at): return run.city.hall_at(at + Vector3.UP) == i and run.city.depth(at + Vector3.UP) > 1.2)
		if here:
			spots.append(here[here.size() / 5])
	spots = spots.slice(0, many)
	if OS.has_environment("CROWD"):
		run.player.place = spots[1]
		run.quiet = false
		run.call_group_in(int(OS.get_environment("CROWD")), true)
		await get_tree().create_timer(3.0).timeout
		spots = [spots[1]]
	await _measure("warming up", spots)
	if words.is_empty():
		await _measure("as it is", spots)
	for word in words:
		if word not in ["parts", "scripts", "step", "more", "looks"]:
			save.data.settings.quality = word
			Video.use(save.data.settings, get_tree())
			if OS.has_environment("STRESS"):
				# So much work that a fast card does not doze off, and its times can be compared.
				get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
				get_viewport().scaling_3d_scale = Video.now.scale * float(OS.get_environment("STRESS"))
			await _measure(word, spots)
	if "looks" in words:
		await _looks(spots)
	if "more" in words:
		await _more(spots)
	if "step" in words:
		_step()
	if "scripts" in words:
		await _scripts(spots)
	if "parts" in words:
		await _parts(spots)
	get_tree().quit()

func _parts(spots: Array) -> void:
	var air := run.view.environment
	var find := func(kind: String) -> Array: return run.find_children("*", kind, true, false)
	await _measure("everything", spots)
	for key in ["ssr_enabled", "volumetric_fog_enabled", "glow_enabled"]:
		air.set(key, false)
		await _measure("no " + key, spots)
		air.set(key, true)
	for sun in find.call("DirectionalLight3D"):
		if sun.shadow_enabled:
			sun.shadow_enabled = false
			await _measure("no shadow of the sun", spots)
			sun.shadow_enabled = true
	var hide := func(name: String, those: Array) -> void:
		var seen := those.filter(func(one): return one.visible)
		for one in seen:
			one.visible = false
		await _measure("no " + name, spots)
		for one in seen:
			one.visible = true
	await hide.call("lamps", find.call("OmniLight3D") + find.call("SpotLight3D"))
	await hide.call("sea", [run.view.sea])
	await hide.call("water", [run.view.water])
	await hide.call("hulls and windows", [run.view.capsules])
	await hide.call("bodies", run.bodies.filter(func(one): return one.look).map(func(one): return one.look))
	await hide.call("things", run.items.filter(func(one): return one.look).map(func(one): return one.look))
	await hide.call("the city", [run.view])
	var viewport := get_viewport()
	var whole := viewport.scaling_3d_scale
	for part in [0.75, 0.5]:
		viewport.scaling_3d_scale = whole * part
		await _measure("at %d%% of the points" % (part * 100), spots)
	viewport.scaling_3d_scale = whole
	run.set_process(false)
	await _measure("nobody thinks", spots)

## What you would miss: how different the picture is without a thing, next to how different it always is.
func _looks(spots: Array) -> void:
	run.set_process(false)
	var sun: Array = run.find_children("*", "DirectionalLight3D", true, false).filter(func(one): return one.shadow_enabled)
	var far := run.view.sea.find_children("*", "GeometryInstance3D", true, false)
	var schools: Array = run.view.sea.schools.map(func(one): return one.many)
	var parts := {
		nothing = [func(): pass, func(): pass],
		sun_shadow = [func(): sun.map(func(one): one.shadow_enabled = false), func(): sun.map(func(one): one.shadow_enabled = true)],
		sun = [func(): sun.map(func(one): one.visible = false), func(): sun.map(func(one): one.visible = true)],
		sea = [func(): run.view.sea.visible = false, func(): run.view.sea.visible = true],
		far_schools = [func(): schools.slice(0, 8).map(func(one): one.visible = false), func(): schools.map(func(one): one.visible = true)],
		sea_past_62 = [func(): far.map(func(one): one.visibility_range_end = 62), func(): far.map(func(one): one.visibility_range_end = 0)],
		coarser = [func(): get_viewport().mesh_lod_threshold = 3, func(): get_viewport().mesh_lod_threshold = 1],
	}
	# Out of windows that have no other hull in front of them.
	var places: Array = run.view.capsules.windows.filter(func(one): return absf(one.out.y) < 0.3 and range(1, 45).all(func(far): return not run.city.shells.any(func(shell): return City.within(shell, one.at + one.out * far) > 0)))
	places = range(0, places.size(), maxi(1, places.size() / 8)).map(func(i): return places[i])
	for name in parts:
		var worst := 0.0
		var all := 0.0
		var many := 0
		for spot in places:
			for k in 1:
				run.eye.position = spot.at - spot.out * 3
				run.eye.look_at(spot.at + spot.out * 0.01)
				for i in 6:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var before := get_viewport().get_texture().get_image()
				parts[name][0].call()
				for i in 6:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var after := get_viewport().get_texture().get_image()
				parts[name][1].call()
				if many == 3:
					before.save_png("res://../builds/pictures/l_%s_a.png" % name)
					after.save_png("res://../builds/pictures/l_%s_b.png" % name)
				var how: Dictionary = before.compute_image_metrics(after, false)
				worst = maxf(worst, how.mean)
				all += how.mean
				many += 1
		print("without %-14s mean difference %.3f, at worst %.3f of 255  fps" % [name, all / many, worst])

## Single shaders, the screen on top, and which meshes have the most faces.
func _more(spots: Array) -> void:
	await _measure("everything", spots)
	var hulls := run.view.capsules.find_children("*", "MeshInstance3D", true, false).filter(func(one): return one.material_override is ShaderMaterial and one.material_override.get_shader_parameter("windows") != null)
	var before := hulls.map(func(one): return one.material_override.get_shader_parameter("windows"))
	for one in hulls:
		one.material_override.set_shader_parameter("windows", 0)
	await _measure("hulls without holes", spots)
	for i in hulls.size():
		hulls[i].material_override.set_shader_parameter("windows", before[i])
	var hud: Control = get_tree().root.find_children("*", "", true, false).filter(func(one): return one is Hud)[0]
	for one in hud.get_children():
		if one is CanvasItem and one.visible:
			one.visible = false
			await _measure("no %s" % one.name, spots)
			one.visible = true
	hud.visible = false
	await _measure("no screen at all", spots)
	hud.visible = true
	var faces := {}
	for one in run.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = one.mesh if one is MeshInstance3D else (one.multimesh.mesh if one is MultiMeshInstance3D else null)
		if mesh == null:
			continue
		var many := 0
		for i in mesh.get_surface_count():
			many += (mesh.surface_get_array_index_len(i) if mesh is ArrayMesh and mesh.surface_get_array_index_len(i) else mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX].size() if mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] else mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX].size()) / 3
		if one is MultiMeshInstance3D:
			many *= one.multimesh.instance_count
		var name := "%s/%s" % [one.get_parent().get_script().resource_path.get_file() if one.get_parent().get_script() else str(one.owner.name if one.owner else one.get_parent().name), "many" if one is MultiMeshInstance3D else str(one.name)]
		name = name.rstrip("0123456789").replace("@", "")
		var was: Array = faces.get(name, [0, 0])
		faces[name] = [was[0] + many, was[1] + 1]
	var names := faces.keys()
	names.sort_custom(func(a, b): return faces[a][0] > faces[b][0])
	for name in names.slice(0, 26):
		print("%-50s %7d faces in %d  fps" % [name, faces[name][0], faces[name][1]])

## How long each part of a step takes, in microseconds.
func _step() -> void:
	run.player.place = run.city.node_position(run.city.nodes.size() / 3) if OS.has_environment("ELSE") else run.player.place
	var delta := 1 / 60.0
	var parts := {
		clock = run._tick_clock, lifts = run._tick_lifts, room = run._make_room, bolts = run._tick_bolts, arena = run.arena.tick, shells = run.shells.tick, black = run.black.tick,
		burning = run._tick_burning, charges = run._tick_charges, abilities = run._tick_abilities, items = run._tick_items, event = run._tick_event, cameras = run.cameras.tick,
		market = run.market.tick, look = run._look_around, alarm = run._tick_alarm, puddles = func(_d): run._tick_puddles(), grow = run._grow_divers, fallen = run._tick_fallen,
		things = run._move_things, eye = run._move_eye, fx = func(d): run.fx.step(d, run.bolts), view = run.view._process, sea = run.view.sea._process,
	}
	for one in get_tree().root.find_children("*", "", true, false):
		if one is Hud:
			parts.hud = one._process
	var kinds := {}
	for round in 200:
		for body in run.bodies.duplicate():
			if not is_instance_valid(body) or not body.alive:
				continue
			var name: String = "body " + (body.kind if body is Enemy else body.get_script().resource_path.get_file()) + (" awake" if body is Enemy and body.awake else "")
			var from := Time.get_ticks_usec()
			body.tick(delta)
			var one: Array = kinds.get(name, [0.0, 0])
			kinds[name] = [one[0] + Time.get_ticks_usec() - from, one[1] + 1]
		for name in parts:
			var from := Time.get_ticks_usec()
			parts[name].call(delta)
			var one: Array = kinds.get(name, [0.0, 0])
			kinds[name] = [one[0] + Time.get_ticks_usec() - from, one[1] + 1]
	var names := kinds.keys()
	names.sort_custom(func(a, b): return kinds[a][0] > kinds[b][0])
	for name in names:
		print("%-28s %7.0f us a frame, %5.0f each  fps" % [name, kinds[name][0] / 200, kinds[name][0] / kinds[name][1]])

## The cost of every script that works each frame, by letting it rest.
func _scripts(spots: Array) -> void:
	get_viewport().scaling_3d_scale = 0.25
	await _measure("everything", spots)
	var kinds := {}
	for one in get_tree().root.find_children("*", "", true, false):
		if one.is_processing() and one != self and one.get_script():
			var name: String = one.get_script().resource_path.get_file()
			kinds[name] = kinds.get(name, []) + [one]
	for name in kinds:
		for one in kinds[name]:
			one.set_process(false)
		await _measure("%s rests (%d)" % [name, kinds[name].size()], spots)
		for one in kinds[name]:
			one.set_process(true)
	for name in kinds:
		for one in kinds[name]:
			one.set_process(false)
	await _measure("all rest", spots)
	for one in get_tree().root.find_children("*", "Control", true, false) + get_tree().root.find_children("*", "Label3D", true, false):
		one.visible = false
	await _measure("and no words", spots)

func _measure(name: String, spots: Array) -> void:
	var view := get_viewport().get_viewport_rid()
	var all := {frame = 0.0, gpu = 0.0, draw = 0.0, think = 0.0, draws = 0.0, faces = 0.0}
	var worst := 0.0
	var count := 0
	for at: Vector3 in spots:
		run.player.place = at
		for turn in 2:
			run.player.yaw = turn * PI * 0.75
			for i in 25:
				await get_tree().process_frame
			for i in 40:
				var from := Time.get_ticks_usec()
				await get_tree().process_frame
				var took := (Time.get_ticks_usec() - from) / 1000.0
				worst = maxf(worst, took)
				count += 1
				all.frame += took
				all.gpu += RenderingServer.viewport_get_measured_render_time_gpu(view)
				all.draw += RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu()
				all.think += Performance.get_monitor(Performance.TIME_PROCESS) * 1000
				all.draws += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
				all.faces += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	for key in all:
		all[key] /= count
	print("%-28s %5.0f fps  frame %5.2f  worst %5.1f  gpu %5.2f  draw %5.2f  process %5.2f ms  %5d draws %5dk faces  %4d MB video  %4d MB memory" % [name, 1000 / all.frame, all.frame, worst, all.gpu, all.draw, all.think, all.draws, all.faces / 1000,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576])
