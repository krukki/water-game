class_name Paint
## Small pixel textures and the materials that use them, all made by code.

static var kept := {}

static func texture(name: String) -> ImageTexture:
	if kept.has(name):
		return kept[name]
	var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name)
	for y in 16:
		for x in 16:
			var shade := rng.randf_range(0.82, 1.0)
			match name:
				"road":
					shade = rng.randf_range(0.6, 0.85) + (0.12 if (x + y * 5) % 23 == 0 else 0.0)
				"wall":
					shade *= 0.72 if y % 8 == 0 or (x + (8 if y / 8 % 2 else 0)) % 16 == 0 else 1.0
				"roof":
					shade *= 0.66 if x == 0 or y == 0 else (0.86 if (x + y) % 4 == 0 else 1.0)
				"metal":
					shade *= 0.8 if y % 4 == 0 else 1.0
			image.set_pixel(x, y, Color(shade, shade, shade))
	kept[name] = ImageTexture.create_from_image(image)
	return kept[name]

## Lit windows for tall walls: dark by default, some glowing.
static func windows() -> ImageTexture:
	if kept.has("windows"):
		return kept.windows
	var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	image.fill(Color.BLACK)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var lights := [Color(1, 0.75, 0.35), Color(0.3, 0.95, 1), Color(1, 0.3, 0.75), Color(0.9, 0.95, 0.7)]
	for y in range(2, 64, 8):
		for x in range(1, 64, 8):
			if rng.randf() < 0.36:
				var colour: Color = lights[rng.randi() % 4] * rng.randf_range(0.35, 1.0)
				image.fill_rect(Rect2i(x, y, 5, 4), colour)
	kept.windows = ImageTexture.create_from_image(image)
	return kept.windows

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
			return glow(light)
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
		paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
		paint.uv1_scale = Vector3.ONE * 1.6
		paint.albedo_color = Color(1.15, 1.15, 1.15)
		paint.roughness = {metal = 0.38, plate = 0.45, glass = 0.08, cloth = 0.95, plain = 0.7}.get(name, 0.7)
		paint.metallic_specular = 0.7 if name in ["metal", "glass"] else 0.35
		if name == "tint":
			paint.albedo_color = tint.lightened(0.1)
		if bold:
			paint.albedo_color *= 1.3
			paint.rim_enabled = true
			paint.rim = 0.8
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

static func solid(name: String) -> StandardMaterial3D:
	var key := "solid_" + name
	if not kept.has(key):
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.albedo_texture = texture(name)
		paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		paint.roughness = 0.75
		paint.metallic_specular = 0.35
		kept[key] = paint
	return kept[key]

## Laid over a figure for a moment when it is hit.
static func flash() -> StandardMaterial3D:
	if not kept.has("flash"):
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.albedo_color = Color(1, 0.85, 0.75, 0.45)
		kept.flash = paint
	return kept.flash

static func glow(colour: Color, strength := 2.4) -> StandardMaterial3D:
	var key := "glow_%s_%s" % [colour.to_html(), strength]
	if not kept.has(key):
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		# Deepen the colour first, or bright parts burn out to white.
		var bright := 0.75 + strength * 0.35
		paint.albedo_color = Color(pow(colour.r, 1.7) * bright, pow(colour.g, 1.7) * bright, pow(colour.b, 1.7) * bright) if strength >= 1 else colour * strength
		kept[key] = paint
	return kept[key]
