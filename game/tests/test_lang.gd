extends "res://tests/suite.gd"
## Portuguese: nothing is missing, nothing is broken, and everything fits.

## Words that are the same everywhere, or that no player ever reads.
const SAME := ["WATER GAME", "NESW", "24H", "World", "MeshInstance3D", "GeometryInstance3D", "Node3D", "Frames", "FrameLines", "Belts", "Ribs", "Rails", "Beams", "Pipes", "Planks", "Plates", "Names",
	"Boards", "Neon", "Cables", "Laundry", "ShopLight", "Moss", "Vex", "Juno", "Pike", "Tally", "English", "Label3D", "Control", "Master", "KEY",
	"no market fits", "Could not save: %s", "backing off", "fighting the boss", "[E] %s", "%s %dm", "%d FPS"]

func _texts() -> Dictionary:
	var found := {}
	var words := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	for folder in ["", "art/", "city/", "core/", "house/", "run/", "ui/"]:
		for file in DirAccess.get_files_at("res://" + folder):
			if not file.ends_with(".gd") or file in ["portuguese.gd", "lang.gd", "bot.gd"]:
				continue
			for line in FileAccess.get_file_as_string("res://" + folder + file).split("\n"):
				if line.strip_edges().begins_with("#") or "OS.get_environment" in line or "shader" in line.to_lower():
					continue
				for each in words.search_all(line):
					# How a tunnel is built has a name too, but nobody reads it.
					if file == "tunnels.gd" and each.get_string(1) == each.get_string(1).to_lower():
						continue
					found[each.get_string(1).c_unescape()] = file
	return found

func _missing(text: String) -> bool:
	if text in SAME or Portuguese.WORDS.has(text) or "://" in text or "+" in text and text == text.to_lower() and not " " in text:
		return false
	if RegEx.create_from_string("[A-Za-z]{2}").search(text) == null:
		return false
	# One small word is a key, not something to read. So is a word with a line or a number in it.
	if RegEx.create_from_string("^[a-z0-9_%:.*/+-]*$").search(text) or RegEx.create_from_string("^[a-z_]+ ?(%[a-z0-9]+ ?)*$").search(text):
		return false
	if RegEx.create_from_string("^[a-z]+[LR]$").search(text) or RegEx.create_from_string("^[A-Z][a-z]+%d$").search(text):
		return false
	if RegEx.create_from_string("^[#./ ]+$").search(text) or text.length() > 400 or text.begins_with(" + "):
		return false
	Lang.now = "pt"
	var said := Lang.t(text)
	Lang.now = "en"
	return said == text

func test_every_line_has_its_portuguese() -> void:
	var texts := _texts()
	check(texts.size() > 700, "%d texts found" % texts.size())
	for text: String in texts:
		check(not _missing(text), "%s: %s" % [texts[text], text])

func test_no_line_is_left_over() -> void:
	var texts := _texts()
	for text in Portuguese.WORDS:
		check(texts.has(text), "still used: " + text)

func test_the_numbers_stay_where_they_are() -> void:
	var holes := RegEx.create_from_string("%[+0-9.]*[a-z%]")
	for text: String in Portuguese.WORDS:
		var before := holes.search_all(text).map(func(m): return m.get_string())
		var after := holes.search_all(Portuguese.WORDS[text]).map(func(m): return m.get_string())
		if not text.contains(" ") and text.count("%") == 0 or not ("%d" in text or "%s" in text or "%." in text):
			continue
		same(after, before, text)

func test_the_letters_exist() -> void:
	var font := Menu.the_font()
	for text: String in Portuguese.WORDS.values() + Lang.NAMES.values():
		for i in text.length():
			var one := text.unicode_at(i)
			check(one == 10 or font.has_char(one), "%s in %s" % [text[i], text])

func test_nothing_is_translated_twice() -> void:
	Lang.now = "pt"
	for text: String in Portuguese.WORDS.values():
		same(Lang.t(text), text, "it stays " + text)
	Lang.now = "en"

func test_cards_fit() -> void:
	Lang.now = "pt"
	var card := Card.new()
	card.font = Menu.the_font()
	for kind in {chip = Data.CHIPS, black = Data.BLACK, deal = Data.DEALS, power = Data.POWERS, pet = Data.PETS, fusion = Data.FUSIONS, gun = Data.GUNS}:
		for id in {chip = Data.CHIPS, black = Data.BLACK, deal = Data.DEALS, power = Data.POWERS, pet = Data.PETS, fusion = Data.FUSIONS, gun = Data.GUNS}[kind]:
			var what := Card.facts(kind, id)
			check(card.lines(what.about).size() <= 4, "%s: %s" % [what.name, what.about])
			var wide := card.font.get_string_size(what.name.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
			check(wide < 330, "%s is %d wide" % [what.name, wide])
	card.free()
	Lang.now = "en"

func test_words_on_the_board_and_in_the_settings() -> void:
	Lang.use("pt")
	same(Lang.now, "pt", "chosen")
	same(Lang.t("Go home"), "Ir para casa", "a line")
	same(Lang.t("LIVE WIRE"), "FIO VIVO", "in capital letters")
	same(Lang.t("Moss"), "Moss", "a name stays")
	var offer := {number = 1, objective = "heist", boss = "warden", event = "toxic_leak", rivals = ["a", "b"], elapsed = 100.0, district = "blackwater"}
	if not Data.EVENTS.has(offer.event):
		offer.event = Data.EVENTS.keys().filter(func(id): return id != "calm")[0]
	check("BRECHA QUENTE  Carregar o núcleo" == Board.title(offer), Board.title(offer))
	check("2 invasores" in Board.details(offer) and "Água Negra" in Board.details(offer) and "O Carcereiro" in Board.details(offer), Board.details(offer))
	Lang.use("something else")
	same(Lang.now, "en", "without a screen it is English")
	same(Lang.t("Go home"), "Go home", "as it was")

func test_the_save_remembers_it() -> void:
	var save := Save.new("user://test_lang.json")
	same(save.data.settings.language, "", "nothing chosen yet")
	save.data.settings.language = "pt"
	save.store()
	same(Save.new("user://test_lang.json").data.settings.language, "pt", "still there")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_lang.json"))
