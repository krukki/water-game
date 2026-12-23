extends Node
## Keeps the player's progress and settings for the whole game.

var save: Save
var offers: Array = []

func _ready() -> void:
	save = Save.new()
	apply_settings()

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
	if DisplayServer.get_name() == "headless":
		return
	var wanted := DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	var now := DisplayServer.window_get_mode()
	if (now == DisplayServer.WINDOW_MODE_FULLSCREEN) != settings.fullscreen:
		DisplayServer.window_set_mode(wanted)
