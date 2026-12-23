extends "res://tests/suite.gd"
## The picture: how good it may be, how large, and how light.

func _fresh() -> Dictionary:
	return Save.DEFAULTS.settings.duplicate(true)

func test_every_quality_says_everything() -> void:
	for id in Video.LEVELS:
		same(Video.PRESETS[id].keys(), Video.PRESETS.high.keys(), id)
		check(Video.PRESETS[id].detail in Video.DETAILS and Video.PRESETS[id].edges in Video.EDGES, id + ": words that exist")
		check(Video.nearest(Video.SCALES, Video.PRESETS[id].scale) == Video.PRESETS[id].scale, id + ": a size from the list")
	same(Save.DEFAULTS.settings.parts, Video.PRESETS.high, "your own starts as the best")
	for id in Video.QUALITIES + (["own"] as Array[String]):
		check(Video.NAMES.has(id) and Video.ABOUT.has(id), id + ": has words")
	for i in Video.LEVELS.size() - 1:
		check(Video.PRESETS[Video.LEVELS[i]].scale < Video.PRESETS[Video.LEVELS[i + 1]].scale, "each one draws more than the one before")

func test_it_guesses_what_a_card_can_do() -> void:
	var small := RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU
	var big := RenderingDevice.DEVICE_TYPE_DISCRETE_GPU
	for each in [["Intel(R) UHD Graphics 620", small, "lowest"], ["Intel(R) HD Graphics 520", small, "lowest"], ["Intel(R) Iris(R) Xe Graphics", small, "low"], ["AMD Radeon(TM) Graphics", small, "lowest"], ["AMD Radeon 780M", small, "low"],
		["NVIDIA GeForce GT 730", big, "low"], ["NVIDIA GeForce GT 1030", big, "low"], ["NVIDIA GeForce MX150", big, "low"], ["NVIDIA GeForce GTX 750 Ti", big, "medium"], ["NVIDIA GeForce GTX 1050 Ti", big, "medium"],
		["NVIDIA GeForce GTX 1660", big, "high"], ["NVIDIA GeForce RTX 3060", big, "high"], ["AMD Radeon RX 7600", big, "high"], ["llvmpipe", RenderingDevice.DEVICE_TYPE_CPU, "lowest"]]:
		same(Video.guess(each[0], each[1]), each[2], each[0])

func test_changing_one_part_makes_it_your_own() -> void:
	var settings := _fresh()
	settings.quality = "low"
	Video.change(settings, "mirrors", true)
	same(settings.quality, "own", "your own")
	check(settings.parts.mirrors and settings.parts.scale == Video.PRESETS.low.scale, "the rest stays as it was")
	check(not Video.PRESETS.low.mirrors, "the preset itself does not change")
	Video.change(settings, "glow", false)
	check(settings.parts.mirrors and not settings.parts.glow, "one after the other")

func test_going_through_a_list() -> void:
	same(Video.next([1, 2, 3], 3, 1), 1, "around the end")
	same(Video.next([1, 2, 3], 1, -1), 3, "around the start")
	same(Video.next([1, 2, 3], 9, 1), 2, "from something that is not in it")

func test_the_sizes_fit_on_the_screen() -> void:
	var small := Vector2i(1366, 768)
	same(Video.sizes(small)[0], small, "the whole screen first")
	check(Video.sizes(small).all(func(one): return one.x <= small.x and one.y <= small.y), "none is too large")
	var settings := _fresh()
	same(Video.wanted(settings, small), small, "a small screen is used as it is")
	same(Video.wanted(settings, Vector2i(3840, 2160)), Vector2i(1920, 1080), "a window on a huge screen")
	settings.fullscreen = true
	same(Video.wanted(settings, Vector2i(3840, 2160)), Vector2i(3840, 2160), "the whole huge screen")
	settings.screen = "1280x720"
	same(Video.wanted(settings, small), Vector2i(1280, 720), "what you chose")
	settings.screen = "9999x9999"
	same(Video.wanted(settings, small), small, "too large for this screen")
	settings.screen = "nonsense"
	same(Video.wanted(settings, small), small, "nonsense")

func test_gamma_lifts_the_dark_only() -> void:
	check(Video._curve(1.0) == null, "nothing to do")
	var strip := Video._curve(1.5).get_image()
	check(strip.get_pixel(0, 0).r == 0 and strip.get_pixel(255, 0).r == 1, "black and white stay")
	check(strip.get_pixel(64, 0).r > 0.35, "dark grey gets lighter")
	check(Video._curve(0.7).get_image().get_pixel(64, 0).r < 0.2, "or darker")

func test_every_air_follows_the_settings() -> void:
	var kept := [Video.now, Video.brightness, Video.gamma, Video.curve]
	Video.now = Video.PRESETS.lowest.duplicate()
	Video.brightness = 1.4
	Video.curve = Video._curve(1.3)
	var damp := Night.air(Color.BLUE, Color.WHITE, true)
	check(not damp.glow_enabled and not damp.ssr_enabled and not damp.volumetric_fog_enabled, "the lowest has no effects")
	near(damp.adjustment_brightness, 1.4, "brightness")
	check(damp.adjustment_color_correction != null, "gamma")
	Video.now = Video.PRESETS.high.duplicate()
	Video.curve = null
	Video._dress(damp)
	check(damp.glow_enabled and damp.ssr_enabled and damp.volumetric_fog_enabled and damp.adjustment_color_correction == null, "and back again")
	check(not Night.air(Color.BLUE, Color.WHITE).volumetric_fog_enabled, "only where the air is damp")
	Video.now = kept[0]
	Video.brightness = kept[1]
	Video.gamma = kept[2]
	Video.curve = kept[3]

func test_broken_settings_are_mended() -> void:
	var file := FileAccess.open("user://test_video.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({settings = {quality = "best ever", gamma = 99.0, limit = 3, screen = 5, parts = {detail = "x", edges = "y", scale = 7.0, glow = false}}}))
	file.close()
	var settings: Dictionary = Save.new("user://test_video.json").data.settings
	same(settings.quality, "auto", "quality")
	same(settings.gamma, 1.8, "gamma")
	same(settings.limit, 20, "a limit that you can still play with")
	same(settings.screen, "", "screen")
	same([settings.parts.detail, settings.parts.edges, settings.parts.scale, settings.parts.glow], ["high", "off", 1.0, false], "parts")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_video.json"))
