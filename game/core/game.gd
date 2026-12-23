extends Node
## Keeps the player's progress and settings for the whole game.

var save: Save
var offers: Array = []
## How many frames a second there are, if you want to know.
var counter: Label
var counter_wait := 0.0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	save = Save.new()
	apply_settings()

func _process(delta: float) -> void:
	if counter == null:
		return
	counter_wait -= delta
	if counter_wait <= 0:
		counter_wait = 0.4
		counter.text = "%d FPS" % Engine.get_frames_per_second()

func _show_counter(shown: bool) -> void:
	if shown and counter == null:
		var layer := CanvasLayer.new()
		layer.layer = 90
		add_child(layer)
		counter = Menu.outlined(Menu._label("", 14, Color(0.55, 1, 0.7)))
		counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		counter.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		counter.offset_right = -8
		counter.offset_top = 2
		counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(counter)
	elif not shown and counter:
		counter.get_parent().queue_free()
		counter = null

func today() -> String:
	return Time.get_date_string_from_system()

func refresh_offers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	offers = Board.offers(save, rng, today())

func apply_settings() -> void:
	var settings: Dictionary = save.data.settings
	Lang.use(settings.language)
	Sfx.set_volume(settings.volume, settings.music)
	Video.use(settings, get_tree())
	Video.window(settings, get_tree())
	if DisplayServer.get_name() != "headless":
		_show_counter(settings.counter)
