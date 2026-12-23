class_name Moments
## Remembers the best thing you did, for the screen at the end.

const TOGETHER := 5.0
const KINDS := {
	"many": "%d kills in five seconds",
	"far": "A headshot from %d metres",
	"hard": "One hit for %d damage",
	"boss": "You beat %s in %d seconds",
}

## {kind, much, at, more}: how good it was, when, and the name of a boss.
var best := {}
var kills: Array[float] = []
var woke := {}

func _keep(kind: String, much: float, worth: float, at: float, more := "") -> void:
	if worth > best.get("worth", 0.0):
		best = {kind = kind, much = much, worth = worth, at = at, more = more}

func hit(amount: float, now: float) -> void:
	if amount >= 150:
		_keep("hard", amount, amount / 110.0, now)

func kill(far: float, head: bool, now: float) -> void:
	kills.append(now)
	kills = kills.filter(func(when): return now - when <= TOGETHER)
	if kills.size() >= 3:
		_keep("many", kills.size(), kills.size(), now)
	if head and far >= 15:
		_keep("far", far, far / 7.0, now)

func boss(id: String, seconds: float, now: float) -> void:
	_keep("boss", seconds, 7 + 240.0 / maxf(20, seconds), now, id)

func words() -> String:
	return Moments.say(best)

static func say(found: Dictionary) -> String:
	if found.is_empty():
		return ""
	var text := Lang.t(KINDS[found.kind])
	if found.kind == "boss":
		text = text % [Lang.t(Data.BOSSES[found.more].name), found.much]
	else:
		text = text % found.much
	return Lang.t("%s, after %d:%02d") % [text, int(found.at) / 60, int(found.at) % 60]

static func tidy(found) -> Dictionary:
	if not found is Dictionary or not KINDS.has(found.get("kind")):
		return {}
	var clean := {kind = found.kind, more = ""}
	for key in ["much", "worth", "at"]:
		var value = found.get(key)
		if not (value is float or value is int):
			return {}
		clean[key] = maxf(0, value)
	if found.kind == "boss":
		if not found.get("more") is String or not Data.BOSSES.has(found.more):
			return {}
		clean.more = found.more
	return clean
