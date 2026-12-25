class_name Dive
## Going down again instead of home. What you carry waits at the dock until you go on,
## so you can also stop there and continue another day.

## What a finished market adds to the score, and what each depth adds to that.
const FINISHED := 300
const DEEPER := 150

## How much more everything is worth at this depth. The first one is the market from the board.
static func pay(depth: int) -> float:
	return 1.0 + 0.5 * (depth - 1)

## How much higher the danger is from the first second. You arrive with everything you found above,
## so it has to grow faster than you do.
static func danger(depth: int) -> float:
	return 0.0 if depth < 2 else 2.0 + 1.5 * (depth - 2)

## How much less healing does down there.
static func mends(depth: int) -> float:
	return 1.0 / (1 + 0.25 * (depth - 1))

## How many levels of Surge there is room for.
static func most_levels(depth: int) -> int:
	return Run.MOST_LEVELS + 6 * (depth - 1)

static func bosses(depth: int) -> int:
	return 1 if depth < 3 else 2

## The market under this one. The same daily dive has the same markets below it for everyone.
static func below(breach: Dictionary, beaten: Array) -> Dictionary:
	var depth: int = breach.get("depth", 1) + 1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(breach.number), "below"])
	var daily: String = breach.get("daily", "")
	var pool := Data.BOSSES.keys().filter(func(id): return not Data.BOSSES[id].has("secret") or (daily == "" and id in beaten))
	# Not the same one again that you have just beaten.
	var fresh := pool.filter(func(id): return id != breach.get("boss", "") and id not in breach.get("also", []))
	pool = fresh if fresh.size() >= bosses(depth) else pool
	var offer := Board._offer(rng.randi() % 1000000, rng, pool)
	offer.depth = depth
	offer.also = []
	for i in bosses(depth) - 1:
		var others := pool.filter(func(id): return id != offer.boss and id not in offer.also)
		offer.also.append(others[rng.randi() % others.size()])
	offer.district = "blackwater" if breach.get("district", "") == "blackwater" else "market"
	if daily:
		offer.daily = daily
	return offer

static func score(pot: int, kills: int, level: int, banked: int) -> int:
	return pot * 2 + roundi(kills * 3 / Data.CROWD) + level * 25 + banked

static func finished(depth: int, seconds_left: float) -> int:
	return maxi(0, int(seconds_left)) + FINISHED + DEEPER * (depth - 1)

## Keeps the best result of a daily dive.
static func note_daily(save: Save, daily: String, much: int, won: bool, seconds: float, depth: int) -> void:
	if daily == "":
		return
	var before: Dictionary = save.data.daily.get(daily, {})
	if much > int(before.get("score", 0)):
		save.data.daily[daily] = {score = much, won = won, time = int(seconds), depth = depth}

## What waits at the dock: {offer, pot, chips, blacks, deals, level, surge, health, guns, held, kills, time, banked, best}.
## It comes from a file, so nothing in it is certain. An empty one means that nothing waits.
static func tidy(found: Dictionary) -> Dictionary:
	var offer = found.get("offer")
	if not offer is Dictionary or not Data.BOSSES.has(offer.get("boss")) or not Data.OBJECTIVES.has(offer.get("objective")):
		return {}
	var whole := func(from: Dictionary, key: String, least: int) -> int:
		var value = from.get(key, least)
		return maxi(least, int(value)) if value is int or value is float else least
	var known := func(key: String, all: Dictionary) -> Array:
		var list = found.get(key, [])
		return list.filter(func(id): return id is String and all.has(id)) if list is Array else []
	var guns = found.get("guns", [])
	guns = guns.filter(func(id): return id is String and (Data.GUNS.has(id) or Data.FUSIONS.has(id))) if guns is Array else []
	if guns.is_empty():
		guns = ["glock"]
	var also = offer.get("also", [])
	var event = offer.get("event", "calm")
	var daily = offer.get("daily", "")
	var next := {number = whole.call(offer, "number", 0), objective = offer.objective, boss = offer.boss, event = event if Data.EVENTS.has(event) else "calm", rivals = [], elapsed = 0.0,
		district = "blackwater" if offer.get("district") is String and offer.district == "blackwater" else "market", depth = whole.call(offer, "depth", 2),
		also = also.filter(func(id): return id is String and Data.BOSSES.has(id)) if also is Array else []}
	if daily is String and daily:
		next.daily = daily
	return {offer = next, pot = whole.call(found, "pot", 0), chips = known.call("chips", Data.CHIPS), blacks = known.call("blacks", Data.BLACK), deals = known.call("deals", Data.DEALS),
		level = whole.call(found, "level", 0), surge = whole.call(found, "surge", 0), health = whole.call(found, "health", 1), guns = guns, held = mini(whole.call(found, "held", 0), guns.size() - 1),
		kills = whole.call(found, "kills", 0), time = whole.call(found, "time", 0), banked = whole.call(found, "banked", 0), best = Moments.tidy(found.get("best"))}

## The offer for the market below, with everything you bring there.
static func offer(save: Save) -> Dictionary:
	var waits: Dictionary = save.data.dive
	return waits.offer.merged({carry = waits}) if waits else {}

## Home from the dock after all. Gives back what you bring.
static func leave(save: Save) -> int:
	var waits: Dictionary = save.data.dive
	if waits.is_empty():
		return 0
	save.data.salvage += waits.pot
	save.data.escapes += 1
	paint(save.data, true)
	note_daily(save, waits.offer.get("daily", ""), score(waits.pot, waits.kills, waits.level, waits.banked), true, waits.time, waits.offer.depth - 1)
	save.data.dive = {}
	save.store()
	return waits.pot

## The colours for your submarine that you have earned by now.
static func paint(data: Dictionary, escaped: bool) -> void:
	for skin in [["neon", escaped], ["shark", data.bosses.size() >= 3], ["gold", "owner" in data.bosses]]:
		if skin[1] and skin[0] not in data.skins:
			data.skins.append(skin[0])
