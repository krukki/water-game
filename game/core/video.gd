class_name Video
## How the picture is made: its size, its light, and how much work it may be.
## A quality is a set of parts. "auto" picks one for this computer, and takes a lower one when the game runs slowly.

const LEVELS: Array[String] = ["lowest", "low", "medium", "high"]
const PRESETS := {
	lowest = {scale = 0.55, shadows = false, mirrors = false, glow = false, haze = false, detail = "low", edges = "off"},
	low = {scale = 0.7, shadows = false, mirrors = false, glow = true, haze = false, detail = "low", edges = "off"},
	medium = {scale = 0.85, shadows = false, mirrors = false, glow = true, haze = true, detail = "medium", edges = "off"},
	high = {scale = 1.0, shadows = true, mirrors = true, glow = true, haze = true, detail = "high", edges = "off"},
}
const NAMES := {auto = "Automatic", lowest = "Lowest", low = "Low", medium = "Medium", high = "High", own = "Your own"}
const ABOUT := {
	auto = "Fits this computer, and turns itself down when the game runs slowly.", lowest = "For very old computers and laptops.", low = "For laptops and old graphics cards.",
	medium = "For graphics cards of a few years ago.", high = "Everything the game has.", own = "You changed the parts below.",
}
const QUALITIES: Array[String] = ["auto", "lowest", "low", "medium", "high"]
## How many points a shape may be off before it gets more faces, and how far away a lamp still shines.
const DETAIL := {low = [5.0, 26.0], medium = [2.5, 38.0], high = [1.0, 50.0]}
const DETAILS: Array[String] = ["low", "medium", "high"]
const SCALES: Array[float] = [0.4, 0.45, 0.5, 0.55, 0.6, 0.65, 0.7, 0.75, 0.8, 0.85, 0.9, 0.95, 1.0]
const EDGES := {off = "No", fast = "Fast", fine = "Fine"}
const SIZES: Array[Vector2i] = [Vector2i(3840, 2160), Vector2i(2560, 1440), Vector2i(1920, 1080), Vector2i(1600, 900), Vector2i(1366, 768), Vector2i(1280, 720), Vector2i(1024, 576), Vector2i(854, 480)]
const LIMITS: Array[int] = [0, 30, 45, 60, 75, 90, 120, 144, 165, 240]
## The menus are made for a screen of this size.
const PAPER := Vector2i(1280, 720)

## The parts that count right now.
static var now: Dictionary = PRESETS.high.duplicate()
static var brightness := 1.0
static var gamma := 1.0
static var curve: ImageTexture
## Every environment there is, so that a change shows at once.
static var airs: Array[WeakRef] = []
## What the window was last told, so that a size that you gave it by hand stays.
static var told := []
## For how long the game has been too slow.
static var slow := 0.0

## The quality behind the word: "auto" stands for another one.
static func level(settings: Dictionary) -> String:
	if settings.quality != "auto":
		return settings.quality
	var card := RenderingServer.get_video_adapter_name()
	if settings.guess not in LEVELS or settings.card != card:
		# A new game, or a save that has moved to another computer.
		settings.card = card
		settings.guess = guess(card, RenderingServer.get_video_adapter_type())
		if RenderingServer.get_current_rendering_method() == "gl_compatibility" and DisplayServer.get_name() != "headless":
			# This card is too old for the renderer that the game was made for.
			settings.guess = LEVELS[0]
	return settings.guess

## A first idea of what a graphics card can do. Playing shows the rest.
static func guess(card: String, type: int) -> String:
	card = card.to_lower().replace(" ", "_")
	var has := func(names: Array) -> bool: return names.any(func(one): return one in card)
	match type:
		RenderingDevice.DEVICE_TYPE_CPU:
			return "lowest"
		RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
			return "low" if has.call(["iris", "arc", "60m", "80m", "90m"]) else "lowest"
		RenderingDevice.DEVICE_TYPE_DISCRETE_GPU:
			if has.call(["gt_6", "gt_7", "gt_1030", "geforce_mx", "geforce_9", "geforce_8", "_r5_", "r7_2", "rx_550"]):
				return "low"
			if has.call(["gtx_6", "gtx_7", "gtx_9", "gtx_1050", "gtx_1630", "rx_460", "rx_560", "_r7_", "_r9_"]):
				return "medium"
	return "high"

## Everything but the window.
static func use(settings: Dictionary, tree: SceneTree) -> void:
	var which := level(settings)
	now = (settings.parts if which == "own" else PRESETS[which]).duplicate()
	brightness = settings.brightness
	gamma = settings.gamma
	curve = _curve(gamma)
	if DisplayServer.get_name() == "headless":
		return
	if RenderingServer.get_current_rendering_method() != "forward_plus":
		# The simple renderers of old graphics cards know nothing of these.
		now.mirrors = false
		now.haze = false
	var root := tree.root
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if now.scale < 0.99 and now.scale > 0.6 and RenderingServer.get_current_rendering_method() == "forward_plus" else Viewport.SCALING_3D_MODE_BILINEAR
	root.scaling_3d_scale = now.scale
	root.mesh_lod_threshold = DETAIL[now.detail][0]
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if now.edges == "fast" else Viewport.SCREEN_SPACE_AA_DISABLED
	root.msaa_3d = Viewport.MSAA_4X if now.edges == "fine" else Viewport.MSAA_DISABLED
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if settings.vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = settings.limit
	airs = airs.filter(func(one): return one.get_ref() != null)
	for one in airs:
		_dress(one.get_ref())
	tree.call_group("video", "on_video")

## Gives an environment the light and the effects that you chose, now and whenever you change them.
static func dress(air: Environment, haze := false) -> void:
	air.set_meta("haze", haze)
	airs.append(weakref(air))
	_dress(air)

static func _dress(air: Environment) -> void:
	air.glow_enabled = now.glow
	air.ssr_enabled = now.mirrors
	air.volumetric_fog_enabled = now.haze and air.get_meta("haze")
	air.adjustment_brightness = brightness
	air.adjustment_color_correction = curve

## Gamma lifts what is dark and leaves black and white where they are.
static func _curve(power: float) -> ImageTexture:
	if absf(power - 1) < 0.01:
		return null
	var strip := Image.create(256, 1, false, Image.FORMAT_RGB8)
	for i in 256:
		strip.set_pixel(i, 0, Color.WHITE * pow(i / 255.0, 1 / power))
	return ImageTexture.create_from_image(strip)

## The sizes that fit on this screen, the largest first.
static func sizes(screen: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = [screen]
	for one in SIZES:
		if one.x <= screen.x and one.y <= screen.y and one != screen:
			found.append(one)
	return found

static func size_of(words: String) -> Vector2i:
	var parts := words.split("x")
	return Vector2i(int(parts[0]), int(parts[1])) if parts.size() == 2 else Vector2i.ZERO

## The size that counts: the one you chose, or what a new game starts with.
static func wanted(settings: Dictionary, screen: Vector2i) -> Vector2i:
	var chosen := size_of(settings.screen)
	if chosen.x >= 640 and chosen.y >= 360 and chosen.x <= screen.x and chosen.y <= screen.y:
		return chosen
	return screen if settings.fullscreen or screen.y <= 1080 else Vector2i(1920, 1080)

## Makes the window as large as you want it. On the whole screen, a smaller size is drawn and then stretched.
static func window(settings: Dictionary, tree: SceneTree) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var tell := [settings.fullscreen, settings.screen]
	if tell == told:
		return
	told = tell
	var root := tree.root
	var screen := DisplayServer.screen_get_size(root.current_screen)
	var size := wanted(settings, screen)
	var smaller: bool = settings.fullscreen and size.y < screen.y
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT if smaller else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = size if smaller else PAPER
	root.content_scale_factor = float(size.y) / PAPER.y if smaller else 1.0
	if settings.fullscreen:
		root.mode = Window.MODE_FULLSCREEN
		return
	if root.mode != Window.MODE_WINDOWED:
		root.mode = Window.MODE_WINDOWED
	# With its title and its edges it has to fit between the bars of the desktop.
	var free := DisplayServer.screen_get_usable_rect(root.current_screen)
	if size.x > free.size.x or size.y > free.size.y - 30:
		root.mode = Window.MODE_MAXIMIZED
		return
	root.size = size
	root.position = free.position + ((free.size - size) / 2).max(Vector2i(0, 0))

## Looks at how long the frames take. Says whether it has just made the picture simpler.
static func watch(delta: float, settings: Dictionary, tree: SceneTree) -> bool:
	if settings.quality != "auto" or level(settings) == LEVELS[0]:
		return false
	var root := tree.root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(root, true)
	var goal := minf(42, minf(settings.limit if settings.limit else 60, maxf(30, DisplayServer.screen_get_refresh_rate())) * 0.7)
	slow = clampf(slow + (minf(delta, 0.2) if delta > 1 / goal else -delta / 2), 0, 5)
	if slow < 5:
		return false
	# A simpler picture only helps when the graphics card is what is slow.
	var painting := RenderingServer.viewport_get_measured_render_time_gpu(root)
	if painting > 0 and painting < 1000 / goal * 0.6:
		slow = 0
		return false
	slow = 0
	settings.guess = LEVELS[LEVELS.find(settings.guess) - 1]
	use(settings, tree)
	return true

## One step further through a list, and around at its end.
static func next(list: Array, one: Variant, by: int) -> Variant:
	return list[posmod(maxi(0, list.find(one)) + by, list.size())]

static func nearest(list: Array[float], value: float) -> float:
	var best := list[0]
	for one in list:
		if absf(one - value) < absf(best - value):
			best = one
	return best

## Whoever changes one part has a quality of their own from then on.
static func change(settings: Dictionary, part: String, value: Variant) -> void:
	settings.parts = PRESETS[level(settings)].duplicate() if settings.quality != "own" else settings.parts
	settings.quality = "own"
	settings.parts[part] = value

## Settings that make no sense go back to what they were in a new game.
static func tidy(settings: Dictionary, wanted_ones: Dictionary) -> Dictionary:
	if settings.quality not in QUALITIES + (["own"] as Array[String]):
		settings.quality = wanted_ones.quality
	if settings.parts.detail not in DETAILS:
		settings.parts.detail = wanted_ones.parts.detail
	if settings.parts.edges not in EDGES:
		settings.parts.edges = wanted_ones.parts.edges
	settings.parts.scale = clampf(settings.parts.scale, 0.4, 1)
	settings.limit = 0 if settings.limit <= 0 else maxi(20, settings.limit)
	settings.gamma = clampf(settings.gamma, 0.6, 1.8)
	settings.brightness = clampf(settings.brightness, 0.6, 2)
	return settings
