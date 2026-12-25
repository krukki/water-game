class_name Wet
## The floors of the market: dry in one place, damp in the next, and with puddles that show the neon again.

const FLOOR := "
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform sampler2D skin : source_color, filter_nearest_mipmap, repeat_enable;
// Where the water stands, in one colour.
uniform sampler2D damp : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float much = 1.0;
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 paint = texture(skin, UV).rgb * COLOR.rgb;
	// In blocks, like everything else.
	vec2 block = (floor(world.xz * 12.0) + 0.5) / 12.0 + world.y * 3.7;
	float here = texture(damp, block / 21.0).r * 0.75 + texture(damp, block / 5.3).r * 0.25;
	float moist = smoothstep(0.36, 0.52, here) * much;
	float pool = smoothstep(0.555, 0.575, here) * much;
	vec3 up = NORMAL;
	if (pool > 0.5) {
		// A drop falls now and then, and its rings run out.
		vec2 cell = floor(world.xz / 1.7);
		vec2 chance = fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5);
		float time = fract(TIME * (0.18 + 0.14 * chance.x) + chance.y) * 4.0;
		vec2 gap = world.xz - (cell + 0.3 + 0.4 * chance) * 1.7;
		float far = length(gap);
		float ring = sin((far - time * 0.9) * 26.0) * smoothstep(0.25, 0.0, abs(far - time * 0.9)) * smoothstep(0.8, 0.0, far) * step(time, 1.0);
		vec2 lean = gap / max(far, 0.01) * ring * 0.09 + 0.006 * vec2(sin(world.z * 5.0 + TIME), cos(world.x * 4.0 - TIME * 0.8));
		up = normalize(NORMAL + (VIEW_MATRIX * vec4(lean.x, 0.0, lean.y, 0.0)).xyz);
	}
	NORMAL = up;
	ALBEDO = mix(paint * mix(1.0, 0.62, moist), paint * 0.2 + vec3(0.22, 0.24, 0.3), pool);
	ROUGHNESS = mix(mix(0.72, 0.34, moist), 0.05, pool);
	METALLIC = mix(0.05, 0.6, pool);
	SPECULAR = mix(0.4, 1.0, max(moist, pool));
}"

## The material of a floor. much: how wet, from 0 to 1.
static func ground(texture: String, much := 1.0) -> ShaderMaterial:
	var key := "wet_%s_%s" % [texture, much]
	if not Paint.kept.has(key):
		if not Paint.kept.has("wet"):
			Paint.kept.wet = Shader.new()
			Paint.kept.wet.code = FLOOR
		var paint := ShaderMaterial.new()
		paint.shader = Paint.kept.wet
		paint.set_shader_parameter("skin", Paint.picture(texture))
		paint.set_shader_parameter("damp", _damp())
		paint.set_shader_parameter("much", much)
		Paint.kept[key] = paint
	return Paint.kept[key]

static func _damp() -> Texture2D:
	if not Paint.kept.has("damp"):
		var noise := FastNoiseLite.new()
		noise.seed = 3
		noise.frequency = 0.035
		noise.fractal_octaves = 3
		var made := noise.get_seamless_image(128, 128)
		made.generate_mipmaps()
		Paint.kept.damp = ImageTexture.create_from_image(made)
	return Paint.kept.damp
