extends "res://tests/suite.gd"
const PATH := "user://test_save.json"

func _clean() -> void:
	for file in [PATH, PATH + ".bak", PATH + ".broken", PATH + ".tmp"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)

func _write(text: String) -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(text)

func test_progress_survives() -> void:
	_clean()
	var save := Save.new(PATH)
	save.data.salvage = 321
	save.data.augmentations.append("dash")
	save.store()
	var again := Save.new(PATH)
	same(again.data.salvage, 321, "salvage")
	same(again.data.augmentations, ["dash"], "augmentations")

func test_damaged_file_falls_back() -> void:
	_clean()
	var save := Save.new(PATH)
	save.data.salvage = 10
	save.store()
	save.data.salvage = 20
	save.store()
	_write("{ nonsense")
	var again := Save.new(PATH)
	same(again.data.salvage, 10, "last good save")
	check(FileAccess.file_exists(PATH + ".broken"), "damaged file is kept")

func test_older_or_odd_file_gets_defaults() -> void:
	_clean()
	_write('{"salvage": "lots", "augmentations": ["dash", "not_a_thing"], "crew": 7}')
	var save := Save.new(PATH)
	same(save.data.salvage, 0, "wrong kind of value")
	same(save.data.augmentations, ["dash"], "unknown items are dropped")
	check(save.data.crew is Array, "crew is a list")
	check(save.data.settings.has("mouse"), "missing settings")

func test_leaving_a_breach_counts_as_dying() -> void:
	_clean()
	var save := Save.new(PATH)
	save.begin_breach(["overwatch"])
	save.store()
	var again := Save.new(PATH)
	check(again.settle_abandoned(), "noticed")
	check(not again.settle_abandoned(), "only once")
	same(again.data.deaths, 1, "counted")

func test_an_odd_look_becomes_a_plain_one() -> void:
	_clean()
	_write('{"look": {"helmet": "crown", "colour": 4, "suit": "poncho"}}')
	var save := Save.new(PATH)
	same(save.data.look, Save.DEFAULTS.look.merged({suit = "poncho"}, true), "only what exists")
