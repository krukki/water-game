class_name Board
## The Breaches on offer at home.

## You read one of these on the way to a market.
const TIPS := [
	"Shocks travel through water. Look where they stand before you fire.",
	"A camera that sees you rings the alarm. Take it over, and it watches for you.",
	"Every market has an alarm post. It cuts the alarm at once.",
	"Vending machines sell cans. They heal a little, and some keep your money.",
	"Badly hurt? Stay out of sight for a moment, and you catch your breath.",
	"Kills heal you, most of all up close.",
	"Two guns become one at the bench. What comes out has a mind of its own.",
	"Some pairs of chips wake up a black chip. Read what you pick up.",
	"Aim at a wall and fire the harpoon. It pulls you there.",
	"A Welder heals the others and puts plates on them. Shoot it first.",
	"A slide takes you under a lot of trouble.",
	"Mine crabs explode when they reach you. Shoot them while they are far away.",
	"The black market opens for a while and shuts again. Its place is on the map.",
	"If you die, half of the salvage you carry is lost.",
]

static func offers(save: Save, rng: RandomNumberGenerator, today: String) -> Array:
	var list := []
	var beaten: Array = save.data.bosses
	var normal := Data.BOSSES.keys().filter(func(id): return not Data.BOSSES[id].has("secret"))
	var fresh := normal.filter(func(id): return id not in beaten)
	for elapsed in [0.0, 0.0, rng.randf_range(30, 110), rng.randf_range(260, 500)]:
		var pool: Array = fresh if fresh and rng.randf() < 0.7 else normal
		var offer := _offer(rng.randi() % 1000000, rng, pool)
		offer.elapsed = elapsed
		if elapsed > 0:
			for i in 1 + rng.randi() % 2:
				offer.rivals.append(Data.INVADERS.keys()[rng.randi() % Data.INVADERS.size()])
		list.append(offer)
	if "blackwater_eel" in save.data.pets:
		list[1].district = "blackwater"
	var fixed := RandomNumberGenerator.new()
	fixed.seed = hash(today)
	var daily := _offer(hash(today) % 1000000, fixed, normal)
	daily.daily = today
	list.append(daily)
	if normal.all(func(id): return id in beaten):
		var last := _offer(rng.randi() % 1000000, rng, ["owner"])
		last.district = "blackwater"
		list.append(last)
	return list

static func _offer(number: int, rng: RandomNumberGenerator, bosses: Array) -> Dictionary:
	return {number = absi(number), objective = Data.OBJECTIVES.keys()[rng.randi() % Data.OBJECTIVES.size()], boss = bosses[rng.randi() % bosses.size()],
		event = Data.EVENTS.keys()[rng.randi() % Data.EVENTS.size()], rivals = [], elapsed = 0.0, district = "market"}

static func title(offer: Dictionary) -> String:
	if offer.get("depth", 1) > 1:
		return "%s  %s" % [Lang.t("DEPTH %d") % offer.depth, Lang.t(Data.OBJECTIVES[offer.objective].name)]
	if offer.get("daily", ""):
		return Lang.t("DAILY DIVE  %s") % Lang.t(Data.OBJECTIVES[offer.objective].name)
	return "%s  %s" % [Lang.t("HOT BREACH" if offer.elapsed > 0 else "BREACH"), Lang.t(Data.OBJECTIVES[offer.objective].name)]

static func _calm(words: String) -> String:
	return words.left(1) + words.substr(1).to_lower()

static func details(offer: Dictionary) -> String:
	var clock := Clock.new()
	clock.left -= offer.elapsed
	clock.deep = Dive.danger(offer.get("depth", 1))
	var words := Lang.t("%s left   Danger %.1f") % [clock.text(), clock.danger()]
	if offer.get("also", []):
		words += "   " + Lang.t("Bosses: %s") % Lang.t(" and ").join(([offer.boss] + offer.also).map(func(id): return Lang.t(Data.BOSSES[id].name)))
	else:
		words += "   " + Lang.t("Boss: %s") % Lang.t(Data.BOSSES[offer.boss].name)
	if offer.get("depth", 1) > 1:
		words += "   " + Lang.t("Salvage x%.1f") % Dive.pay(offer.depth)
	if offer.event != "calm":
		words += "   %s" % _calm(Lang.t(Data.EVENTS[offer.event].name))
	if offer.district == "blackwater":
		words += "   " + Lang.t("Blackwater")
	if offer.elapsed > 0:
		var whole: float = 1.0 + offer.rivals.size()
		var part := Bargain.weight(offer.elapsed, Clock.LENGTH)
		words += "\n" + Lang.t("Already there: %s.   Your share if you team up: up to %d%%") % [Lang.t("an invader") if offer.rivals.size() == 1 else Lang.t("%d invaders") % offer.rivals.size(), roundi(100 * part / (whole - 1 + part))]
	return words
