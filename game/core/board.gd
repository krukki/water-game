class_name Board
## The Breaches on offer at home.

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
			var others := Data.PEOPLE.keys().filter(func(id): return id != save.data.person)
			for i in 1 + rng.randi() % 2:
				offer.rivals.append(others.pop_at(rng.randi() % others.size()))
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
	return {number = absi(number), objective = Data.OBJECTIVES.keys()[rng.randi() % 3], boss = bosses[rng.randi() % bosses.size()],
		event = Data.EVENTS.keys()[rng.randi() % Data.EVENTS.size()], rivals = [], elapsed = 0.0, district = "market"}

static func title(offer: Dictionary) -> String:
	if offer.get("daily", ""):
		return "DAILY DIVE  %s" % Data.OBJECTIVES[offer.objective].name
	return "%s  %s" % ["HOT BREACH" if offer.elapsed > 0 else "BREACH", Data.OBJECTIVES[offer.objective].name]

static func details(offer: Dictionary) -> String:
	var clock := Clock.new()
	clock.left -= offer.elapsed
	var words := "%s left   Danger %.1f   Boss: %s" % [clock.text(), clock.danger(), Data.BOSSES[offer.boss].name]
	if offer.event != "calm":
		words += "   %s" % Data.EVENTS[offer.event].name.capitalize()
	if offer.district == "blackwater":
		words += "   Blackwater"
	if offer.elapsed > 0:
		var whole: float = 1.0 + offer.rivals.size()
		var part := Bargain.weight(offer.elapsed, Clock.LENGTH)
		words += "\nAlready there: %s.   Your share if you team up: up to %d%%" % [", ".join(offer.rivals.map(func(id): return Data.PEOPLE[id].name)), roundi(100 * part / (whole - 1 + part))]
	return words
