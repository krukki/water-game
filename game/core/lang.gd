class_name Lang
## The words of the game in the language you chose. Everything is written in English in the code,
## and game/core/portuguese.gd knows what each line is in Portuguese.

const NAMES := {en = "English", pt = "Português"}

static var now := "en"
## The same words in capital letters, for whoever writes them like that.
static var loud := {}

## language: "en", "pt", or nothing for whatever this computer speaks.
static func use(language: String) -> void:
	if not NAMES.has(language):
		# Tests without a screen always read English.
		language = "pt" if OS.get_locale_language() == "pt" and DisplayServer.get_name() != "headless" else "en"
	now = language

## These words in the language of now. What nobody translated stays as it is, like names.
static func t(text: String) -> String:
	if now == "en" or text == "":
		return text
	if Portuguese.WORDS.has(text):
		return Portuguese.WORDS[text]
	if loud.is_empty():
		for each: String in Portuguese.WORDS:
			loud[each.to_upper()] = Portuguese.WORDS[each].to_upper()
	return loud.get(text, text)
