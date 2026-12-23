extends "res://tests/suite.gd"

func _save(changes := {}) -> Save:
	var save := Save.new("user://test_board.json")
	save.data = Save.DEFAULTS.duplicate(true)
	save.data.merge(changes, true)
	return save

func test_the_daily_dive_is_the_same_for_everyone() -> void:
	var one := RandomNumberGenerator.new()
	var two := RandomNumberGenerator.new()
	one.seed = 1
	two.seed = 2
	var pick := func(list): return list.filter(func(o): return o.has("daily"))[0]
	same(pick.call(Board.offers(_save(), one, "2026-12-22")), pick.call(Board.offers(_save({bosses = ["warden"]}), two, "2026-12-22")), "same day")
	check(pick.call(Board.offers(_save(), one, "2026-12-22")).number != pick.call(Board.offers(_save(), one, "2026-12-23")).number, "another day")

func test_every_offer_can_be_joined() -> void:
	var rng := RandomNumberGenerator.new()
	for i in 200:
		for offer in Board.offers(_save({pets = ["blackwater_eel"], bosses = ["warden", "static", "anchor", "kingfisher"]}), rng, "2026-12-22"):
			check(Bargain.can_join(Clock.LENGTH - offer.elapsed), "too late to join")
			check((offer.elapsed > 0) == (offer.rivals.size() > 0), "a hot breach has someone in it")
			for person in Data.PEOPLE.values():
				check(person.name not in Board.details(offer), "%s is at home, not in there" % person.name)
			check(offer.rivals.is_empty() or "nvader" in Board.details(offer), "says who is there: %s" % Board.details(offer))
			check(Board.title(offer) != "" and Board.details(offer) != "", "has words")

func test_the_owner_waits_for_the_others() -> void:
	var rng := RandomNumberGenerator.new()
	check(not Board.offers(_save(), rng, "x").any(func(o): return o.boss == "owner"), "hidden at first")
	check(Board.offers(_save({bosses = ["warden", "static", "anchor", "kingfisher"]}), rng, "x").any(func(o): return o.boss == "owner"), "then appears")
