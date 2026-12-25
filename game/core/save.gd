class_name Save
## Everything that lasts between Breaches.

const DEFAULTS := {
	salvage = 0, augmentations = [], rooms = [], skins = ["rust"], skin = "rust",
	person = "moss", people = ["moss"], gun = "glock", hack = "shock", helper = "turret",
	crew = [], team = [], hurt = [], pets = [], powers = [], power = "", bosses = [],
	look = {helmet = "bubble", suit = "jacket", back = "tanks", colour = "orange", light = "cyan"}, looked = 0,
	# Whether you know that the fishbowl is your health.
	taught = 0,
	# Enemies you have been told about.
	met = [],
	# What you put on each gun.
	bench = {},
	reputation = 0, deaths = 0, escapes = 0, ghost = [], breach = {}, dive = {}, daily = {},
	settings = {mouse = 1.0, view = 85.0, brightness = 1.0, shake = 1.0, volume = 0.7, music = 0.6, fullscreen = false, language = "", sight = "cyan",
		# The picture. See Video for what the words mean. guess is what "auto" stands for on this card, and parts is what "own" is made of.
		quality = "auto", guess = "", card = "", screen = "", gamma = 1.0, vsync = true, limit = 0, counter = false,
		parts = {scale = 1.0, shadows = true, mirrors = true, glow = true, haze = true, detail = "high", edges = "off"}},
}
const KNOWN := {
	augmentations = Data.AUGMENTATIONS, rooms = Data.ROOMS, skins = Data.SKINS, people = Data.PEOPLE,
	crew = Data.CREW, team = Data.CREW, hurt = Data.CREW, pets = Data.PETS, powers = Data.POWERS,
	bosses = Data.BOSSES, met = Data.ENEMIES, ghost = Data.CHIPS, skin = Data.SKINS, person = Data.PEOPLE,
	gun = Data.GUNS, hack = Data.HACKS, helper = {turret = 1, drone = 1}, power = Data.POWERS,
}

var path: String
var data: Dictionary

func _init(file := "user://save.json") -> void:
	path = file
	var found = _read(path)
	if found == null and FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, path + ".broken")
	if found == null:
		found = _read(path + ".bak")
	data = _tidy(found if found != null else {}, DEFAULTS)
	for key in KNOWN:
		if data[key] is Array:
			data[key] = data[key].filter(func(id): return id is String and KNOWN[key].has(id))
		elif data[key] != "" and not KNOWN[key].has(data[key]):
			data[key] = DEFAULTS[key]
	data.dive = Dive.tidy(data.dive)
	data.bench = Bench.tidy(data.bench)
	Video.tidy(data.settings, DEFAULTS.settings)
	if not Data.CROSSHAIRS.has(data.settings.sight):
		data.settings.sight = DEFAULTS.settings.sight
	for part in data.look:
		if not Data.LOOKS[part].has(data.look[part]):
			data.look[part] = DEFAULTS.look[part]

func store() -> void:
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		push_warning("Could not save: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, path + ".bak")
	DirAccess.rename_absolute(path + ".tmp", path)

## carried: the salvage that would be cut in half if you died now.
func begin_breach(chips: Array, carried := 0) -> void:
	data.breach = {chips = chips, pot = carried}

## Closing the game during a Breach counts as dying in it.
func settle_abandoned() -> bool:
	if data.breach.is_empty():
		return false
	var carried = data.breach.get("pot", 0)
	if carried is float or carried is int:
		data.salvage += maxi(0, int(carried * 0.5))
	var chips = data.breach.get("chips", [])
	die(chips if chips is Array else [])
	return true

func die(chips: Array) -> void:
	data.deaths += 1
	data.ghost = chips.filter(func(id): return Data.CHIPS.has(id))
	data.breach = {}
	store()

static func _read(file: String) -> Variant:
	if not FileAccess.file_exists(file):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(file)) != OK or not json.data is Dictionary:
		return null
	return json.data

static func _tidy(found: Dictionary, wanted: Dictionary) -> Dictionary:
	var tidy := wanted.duplicate(true)
	for key in wanted:
		if not found.has(key):
			continue
		var value = found[key]
		if wanted[key] is int and (value is float or value is int):
			tidy[key] = int(value)
		elif wanted[key] is Dictionary and value is Dictionary:
			tidy[key] = _tidy(value, wanted[key]) if not wanted[key].is_empty() else value
		elif typeof(value) == typeof(wanted[key]):
			tidy[key] = value
	return tidy
