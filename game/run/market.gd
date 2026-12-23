class_name Market
## The black market: a booth in one hall that opens for a while. You pay with the salvage you carry.

## How long after you arrive it opens, and how long it stays.
const WAITS := [70.0, 130.0]
const STAYS := 190.0
const GREEN := Color(0.62, 1, 0.45)
const PRICES := {chip = 35, wakes = 55, heal = 20, gun = 45, secret = 30}
## What a second and a third healing cost more.
const AGAIN := 15
## How much harder you hit a boss whose secret you know.
const SECRET := 0.25
const POOR := "You do not carry enough salvage"
const LINES := ["No names. No receipts.", "It fell off a submarine.", "Touch nothing you cannot pay.", "You smell of salvage. I like that.", "Everything here had an owner. Once."]

var run: Run
var rng := RandomNumberGenerator.new()
## The booth, or nothing if no hall has room for it.
var item: Item
var opens := 0.0
var shuts := 0.0
var open := false
## How far the shutter is up, from 0 to 1.
var up := 0.0
## What there is to buy: {key, kind, id, price, sold}.
var offers: Array[Dictionary] = []

func _init(where: Run) -> void:
	run = where
	rng.seed = hash([run.breach.number, "market"])
	var now := run.clock.elapsed()
	opens = now + rng.randf_range(WAITS[0], WAITS[1])
	# It is gone before the sea comes in.
	shuts = minf(opens + STAYS, Clock.LENGTH - 25)
	var place := _place()
	if place == Vector3.INF or shuts - opens < 40:
		return
	item = run.add_item("market", "", "Trade at the black market", place, 0.1)
	_show(0)

func hall() -> int:
	return run.city.hall_at(item.position + Vector3.UP) if item else -1

## A free place in a hall where neither you nor the boss begins, with its back to something if it can.
func _place() -> Vector3:
	var city := run.city
	var home := city.hall_at(city.dock)
	var halls := range(city.halls.size()).filter(func(i): return i != home and not city.halls[i].arena)
	if halls.is_empty():
		halls = range(city.halls.size()).filter(func(i): return i != home)
	while halls:
		var which: int = halls.pop_at(rng.randi() % halls.size())
		var nodes := []
		for node in city.count():
			var at := city.node_position(node)
			if city.home[node] >= 0 and fmod(at.y, City.UP) == 0 and city.hall_at(at + Vector3.UP) == which:
				nodes.append(at)
		var fallback := Vector3.INF
		for i in mini(260, nodes.size()):
			var at: Vector3 = nodes.pop_at(rng.randi() % nodes.size())
			if city.depth(at + Vector3.UP) < 1.6 or not city._clear_of_doors(at) or run.items.any(func(other): return other.position.distance_to(at) < 4):
				continue
			for turn in 4:
				var ahead := Vector3.BACK.rotated(Vector3.UP, turn * PI / 2)
				if not city._free_for("market", at, turn, true) or city.ray(at + Vector3.UP, ahead, 6).distance < 5:
					continue
				if city.ray(at + Vector3.UP, -ahead, 6).distance < 2:
					return at
				fallback = at
		if fallback != Vector3.INF:
			return fallback
	return Vector3.INF

func tick(delta: float) -> void:
	if item == null:
		return
	var now := run.clock.elapsed()
	if not open and now >= opens and now < shuts:
		open = true
		_stock()
		run.say(Lang.t("The black market has opened in %s") % Lang.t(run.city.halls[hall()].name), GREEN)
		Sfx.play("market_open", item.position)
		if run.player.place.distance_to(item.position) > 30:
			Sfx.play("market_open", null, 0.3)
	elif open and now >= shuts:
		open = false
		run.say(Lang.t("The black market has closed"), Hud.SOFT)
		Sfx.play("market_shut", item.position)
	_show(move_toward(up, float(open), delta * 1.3))

func _show(now: float) -> void:
	up = now
	var shutter: Node3D = item.look.find_child("shutter", true, false)
	shutter.scale.y = lerpf(1, 0.07, smoothstep(0, 1, up))
	var seller: Rig = item.look.get_node("seller")
	seller.visible = up > 0.03
	if seller.visible:
		# Whoever comes close is looked at.
		var way := run.player.place - item.position if run.player else item.basis.z
		var turn := clampf(wrapf(atan2(way.x, way.z) - item.rotation.y, -PI, PI), -0.7, 0.7)
		seller.rotation.y = lerp_angle(seller.rotation.y, PI + turn, 0.08)
		seller.pose(1 / 60.0)

## What the seller has with them today. One chip wakes up a black one, if you own its other half.
func _stock() -> void:
	offers.clear()
	var wanted := Data.CHIPS.keys().filter(func(id): return id not in run.chips and Data.partner(id) in run.chips and Data.black_of(id) not in run.blacks)
	var left := Data.CHIPS.keys()
	for i in 3:
		var from: Array = wanted if i == 0 and wanted else left
		var id: String = from[rng.randi() % from.size()]
		left.erase(id)
		offers.append({key = "chip %d" % i, kind = "chip", id = id, price = price("wakes" if from == wanted else "chip"), sold = false})
	offers.append({key = "heal", kind = "heal", id = "", price = price("heal"), sold = false})
	var guns := Data.CRATE_GUNS.filter(func(id): return not run.player.guns.any(func(gun): return gun.data.name == Data.GUNS[id].name))
	if guns:
		offers.append({key = "gun", kind = "gun", id = guns[rng.randi() % guns.size()], price = price("gun"), sold = false})
	offers.append({key = "secret", kind = "secret", id = run.breach.boss, price = price("secret"), sold = false})

func price(what: String) -> int:
	return roundi(PRICES[what] * run.pay)

func find(key: String) -> Dictionary:
	for offer in offers:
		if offer.key == key:
			return offer
	return {}

## Why you cannot buy something now, or nothing if you can.
func refused(offer: Dictionary) -> String:
	if offer.sold:
		return "Sold"
	if offer.kind == "heal" and run.player.health >= run.player.max_health:
		return "You are not hurt"
	if offer.kind == "secret" and (run.done or run.secret):
		return "You know enough"
	if run.pot < offer.price:
		return POOR
	return ""

func buy(key: String) -> bool:
	var offer := find(key)
	if not open or offer.is_empty() or refused(offer):
		return false
	run.pot -= offer.price
	Sfx.play("buy")
	match offer.kind:
		"chip":
			offer.sold = true
			run.take_chip(offer.id)
		"gun":
			offer.sold = true
			run._take_gun(offer.id)
		"heal":
			run.player.heal(run.player.max_health)
			offer.price += roundi(AGAIN * run.pay)
		"secret":
			offer.sold = true
			run.secret = true
			run.say(Data.BOSSES[offer.id].weak, GREEN)
	return true
