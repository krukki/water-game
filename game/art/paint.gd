class_name Paint
## The materials of everything, made from the small pictures in art/textures.

static var kept := {}

## A small picture from art/textures.
static func picture(name: String) -> Texture2D:
	if not kept.has("picture_" + name):
		kept["picture_" + name] = load("res://art/textures/%s.png" % name)
	return kept["picture_" + name]

## The material for one named surface of a Blender model.
## Bold ones are for people and things that must stand out from the street.
static func surface(name: String, light: Color, tint: Color, bold := false) -> StandardMaterial3D:
	match name:
		"glow":
			return glow(light, 2.0, true)
		"lit":
			if not kept.has("lit"):
				kept.lit = StandardMaterial3D.new()
				kept.lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				kept.lit.vertex_color_use_as_albedo = true
				kept.lit.albedo_color = Color(1.5, 1.5, 1.5)
			return kept.lit
	var key := "surface_%s%s%s" % [name, tint.to_html() if name == "tint" else "", "_bold" if bold else ""]
	if not kept.has(key):
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.albedo_texture = picture({tint = "plate", glass = "plain"}.get(name, name))
		paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		paint.uv1_scale = Vector3.ONE * 1.05
		paint.albedo_color = Color(1.15, 1.15, 1.15)
		paint.roughness = {metal = 0.38, plate = 0.45, glass = 0.08, cloth = 0.95, plain = 0.7}.get(name, 0.7)
		paint.metallic_specular = 0.7 if name in ["metal", "glass"] else 0.35
		if name == "tint":
			paint.albedo_color = tint.lightened(0.1)
		if not bold:
			# Things that nobody has to find stay in the dark.
			paint.albedo_color = Color(paint.albedo_color * 0.72, 1)
		else:
			paint.albedo_color *= 1.05
			paint.rim_enabled = true
			paint.rim = 0.5
			paint.rim_tint = 0.35
		kept[key] = paint
	return kept[key]

## The same material, drawn so that a held gun never sinks into a wall or stretches with the view.
static func held(from: Material) -> Material:
	var key := "held_%d" % from.get_instance_id()
	if not kept.has(key):
		kept[key] = from.duplicate()
		near(kept[key])
	return kept[key]

static func near(paint: BaseMaterial3D) -> void:
	paint.use_z_clip_scale = true
	paint.z_clip_scale = 0.2
	paint.use_fov_override = true
	paint.fov_override = 62.0

## Drawn just outside a figure, seen only around it.
static func edge(colour: Color) -> StandardMaterial3D:
	var key := "edge_" + colour.to_html()
	if not kept.has(key):
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.cull_mode = BaseMaterial3D.CULL_FRONT
		paint.grow = true
		paint.grow_amount = 0.014
		paint.albedo_color = Color(pow(colour.r, 1.5), pow(colour.g, 1.5), pow(colour.b, 1.5)) * 1.25
		kept[key] = paint
	return kept[key]

## Laid over a figure for a moment when it is hit.
static func flash() -> StandardMaterial3D:
	if not kept.has("flash"):
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.albedo_color = Color(1, 0.85, 0.75, 0.45)
		# Weaker close by: someone large would flood the whole screen with it at every bullet.
		paint.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		paint.distance_fade_min_distance = 0.0
		paint.distance_fade_max_distance = 7.0
		kept.flash = paint
	return kept.flash

## Goes from nothing at the top to white at the bottom of the side of a cylinder, or the other way round.
static func fading(down := false) -> GradientTexture2D:
	var key := "fading_%s" % down
	if not kept.has(key):
		var steps := Gradient.new()
		steps.set_color(0, Color(1, 1, 1, 1 if down else 0))
		steps.set_color(1, Color(1, 1, 1, 0 if down else 1))
		var made := GradientTexture2D.new()
		made.gradient = steps
		made.width = 4
		made.height = 64
		made.fill_from = Vector2(0, 0)
		# The side of a cylinder uses the upper half of its picture.
		made.fill_to = Vector2(0, 0.5)
		kept[key] = made
	return kept[key]

## Water on the floor that you must be able to see in the dark.
static func puddle() -> StandardMaterial3D:
	if not kept.has("puddle"):
		var paint := StandardMaterial3D.new()
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.albedo_color = Color(0.05, 0.45, 0.6, 0.55)
		paint.emission_enabled = true
		paint.emission = Color(0.0, 0.22, 0.32)
		paint.roughness = 0.05
		paint.metallic_specular = 0.8
		kept.puddle = paint
	return kept.puddle

## Floor that burns.
static func embers() -> StandardMaterial3D:
	if not kept.has("embers"):
		var paint := StandardMaterial3D.new()
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.albedo_color = Color(0.9, 0.22, 0.03, 0.6)
		paint.emission_enabled = true
		paint.emission = Color(0.9, 0.2, 0.02)
		paint.emission_energy_multiplier = 1.1
		kept.embers = paint
	return kept.embers

## Light that hangs in the air. It hides nothing.
static func ray(colour: Color, much: float) -> StandardMaterial3D:
	var key := "ray_%s_%s" % [colour.to_html(), much]
	if not kept.has(key):
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		paint.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		paint.disable_fog = true
		paint.albedo_texture = fading()
		paint.albedo_color = Color(colour, much)
		kept[key] = paint
	return kept[key]

## grainy: with the dots of a small picture in it, for lamps that you see from close by.
static func glow(colour: Color, strength := 2.4, grainy := false) -> StandardMaterial3D:
	var key := "glow_%s_%s_%s" % [colour.to_html(), strength, grainy]
	if not kept.has(key):
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		# Deepen the colour first, or bright parts burn out to white.
		var bright := 0.45 + strength * 0.5
		paint.albedo_color = Color(pow(colour.r, 1.7) * bright, pow(colour.g, 1.7) * bright, pow(colour.b, 1.7) * bright) if strength >= 1 else colour * strength
		if grainy:
			paint.albedo_texture = picture("plain")
			paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		kept[key] = paint
	return kept[key]
