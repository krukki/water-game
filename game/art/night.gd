class_name Night
## The look of the whole game: always night, wet floors, and neon that lights what is around it.

## Pink, cyan and violet. The secret district has the colours of the deep instead.
const NEON: Array[Color] = [Color(1, 0.08, 0.55), Color(0.05, 0.85, 1), Color(0.55, 0.15, 1)]
const ABYSS: Array[Color] = [Color(0.1, 1, 0.6), Color(0.05, 0.75, 0.9), Color(1, 0.25, 0.15)]
## The layer of everyone and everything that must stand out of the dark.
const PEOPLE := 2

## damp: you can see the light of the lamps in the air.
static func air(fog: Color, ambient: Color, damp := false) -> Environment:
	var made := Environment.new()
	made.background_mode = Environment.BG_COLOR
	made.background_color = fog * 0.3
	made.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	made.ambient_light_color = ambient
	made.ambient_light_energy = 0.19
	made.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	made.glow_intensity = 0.6
	made.glow_strength = 1.1
	made.glow_bloom = 0.05
	made.glow_hdr_threshold = 1.05
	made.fog_enabled = true
	made.fog_mode = Environment.FOG_MODE_DEPTH
	made.fog_light_color = fog * 0.6
	made.ssr_max_steps = 40
	made.adjustment_enabled = true
	made.adjustment_saturation = 1.08
	# Black stays black, so that the neon counts.
	made.adjustment_contrast = 1.14
	Video.dress(made, damp)
	return made

## Shines from your eyes, and only on people and things: the scenery stays dark behind them.
static func people_light() -> DirectionalLight3D:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-24, 18, 0)
	light.light_energy = 0.7
	light.light_color = Color(1, 0.96, 0.92)
	light.light_cull_mask = PEOPLE
	light.light_volumetric_fog_energy = 0
	light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	return light

static func stand_out(from: Node) -> void:
	if from is GeometryInstance3D:
		from.layers |= PEOPLE
	for each in from.get_children():
		stand_out(each)
