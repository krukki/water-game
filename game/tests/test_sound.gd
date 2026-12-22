extends "res://tests/suite.gd"

func _names(folder: String, found: Dictionary) -> void:
	var pattern := RegEx.create_from_string("Sfx\\.play\\(([^\\n]*)")
	var word := RegEx.create_from_string("\"([a-z_]+)\"")
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			for call in pattern.search_all(FileAccess.get_file_as_string(folder.path_join(file))):
				for each in word.search_all(call.get_string(1)):
					found[each.get_string(1)] = file
	for inner in DirAccess.get_directories_at(folder):
		if inner != "tests" and not inner.begins_with("."):
			_names(folder.path_join(inner), found)

func test_every_sound_that_is_asked_for_exists() -> void:
	var sounds: Node = tree.root.get_node("Sfx")
	var found := {}
	_names("res://", found)
	check(found.size() > 20, "found the sound names: %d" % found.size())
	for name in found:
		check(sounds.RECIPES.has(name), "%s asks for a missing sound: %s" % [found[name], name])

func test_every_sound_can_be_heard_and_is_not_distorted() -> void:
	var sounds: Node = tree.root.get_node("Sfx")
	for name in sounds.RECIPES:
		var data: PackedByteArray = sounds._sound(name).data
		var top := 0
		for i in data.size() / 2:
			top = maxi(top, absi(data.decode_s16(i * 2)))
		check(top > 5000 and top < 32000, "%s peaks at %d" % [name, top])
