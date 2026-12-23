extends "res://tests/suite.gd"

func _names(folder: String, found: Dictionary) -> void:
	var pattern := RegEx.create_from_string("Sfx\\.(play|loop)\\(([^\\n]*)")
	var word := RegEx.create_from_string("\"([a-z_0-9]+)\"")
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			for call in pattern.search_all(FileAccess.get_file_as_string(folder.path_join(file))):
				for each in word.search_all(call.get_string(2)):
					# Names that end like this get the rest of the name added in the code.
					if not each.get_string(1).ends_with("_"):
						found[each.get_string(1)] = file
	for inner in DirAccess.get_directories_at(folder):
		if inner != "tests" and not inner.begins_with("."):
			_names(folder.path_join(inner), found)

func test_every_sound_that_is_asked_for_exists() -> void:
	var sounds: Node = tree.root.get_node("Sfx")
	var found := {}
	_names("res://", found)
	for id in Data.GUNS:
		found["shot_" + id] = "data.gd"
	check(found.size() > 30, "found the sound names: %d" % found.size())
	for name in found:
		check(sounds.SOUNDS.has(name), "%s asks for a missing sound: %s" % [found[name], name])
	for name in sounds.SOUNDS:
		for file in sounds.files(name):
			check(ResourceLoader.exists(file), "no file %s" % file)

## Reads the samples out of a plain 16-bit WAV file.
func _samples(path: String) -> PackedInt32Array:
	var bytes := FileAccess.get_file_as_bytes(path)
	var found := PackedInt32Array()
	for i in range(44, bytes.size() - 1, 2):
		found.append(bytes.decode_s16(i))
	return found

func test_every_sound_can_be_heard_and_is_not_distorted() -> void:
	var sounds: Node = tree.root.get_node("Sfx")
	for name in sounds.SOUNDS:
		for file in sounds.files(name):
			var wave := _samples(file)
			var top := 0
			var first := -1
			for i in wave.size():
				top = maxi(top, absi(wave[i]))
				if first < 0 and absi(wave[i]) > 900:
					first = i
			check(top > 5000 and top < 32700, "%s peaks at %d" % [file, top])
			if name in sounds.LOOPS:
				check(absi(wave[0] - wave[wave.size() - 1]) < 4500, "%s repeats without a click: %d" % [file, absi(wave[0] - wave[wave.size() - 1])])
			else:
				check(first < 44100 * 0.05, "%s starts at once, not after %d" % [file, first])
				check(absi(wave[wave.size() - 1]) < 400, "%s fades out" % file)

func test_a_gun_never_sounds_the_same_twice() -> void:
	var sounds: Node = tree.root.get_node("Sfx")
	for id in Data.GUNS:
		check(sounds.files("shot_" + id).size() >= 3, "%s has versions" % id)
	var last := ""
	for i in 20:
		var now: String = sounds.pick("shot_glock")
		check(now != last, "the same version twice in a row")
		last = now

func test_the_engine_is_only_heard_on_the_way() -> void:
	var sounds: Node = tree.root.get_node("Sfx")
	sounds.on_the_way()
	check(sounds.goals.engine > 0.5, "the engine runs on the way")
	sounds.at_home()
	same(sounds.goals.engine, 0.0, "engine at home")
	sounds.on_the_way()
	sounds.in_market(false, 1.0, 1.0, 0.0)
	same(sounds.goals.engine, 0.0, "engine in the market")
