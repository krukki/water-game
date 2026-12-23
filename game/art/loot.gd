class_name Loot
extends Node3D
## Coins that jump out of something, and then fly to you. The salvage is yours at once: they only show it.

const MOST := 70
## Seconds in the air before they start to come to you.
const LOOSE := 0.55

var coins: Array[Dictionary] = []
## How many reached you in one go. Each one sounds a little higher than the one before.
var streak := 0
var since := 9.0

## Salvage that you still see flying.
func in_the_air() -> int:
	var sum := 0.0
	for coin in coins:
		sum += coin.worth
	return roundi(sum)

func spill(at: Vector3, worth: float, count: int, ahead := Vector3.ZERO, wait := 0.0) -> void:
	count = mini(count, MOST - coins.size())
	for i in count:
		var look := Models.make("coin", Color(1, 0.8, 0.25))
		look.scale = Vector3.ONE * randf_range(0.75, 1.05)
		look.visible = false
		Night.stand_out(look)
		add_child(look)
		var out := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 1.3 + ahead * randf_range(0.8, 2.2)
		coins.append({look = look, at = at, way = out + Vector3.UP * randf_range(3.4, 5.6), worth = worth / count, age = -wait - i * 0.035, floor = at.y - 1.2, spin = randf_range(-9, 9), home = LOOSE + randf() * 0.3})

func step(delta: float, goal: Vector3, city: City) -> void:
	since += delta
	if since > 0.6:
		streak = 0
	for coin in coins.duplicate():
		coin.age += delta
		if coin.age < 0:
			continue
		var look: Node3D = coin.look
		if not coin.has("out"):
			coin.out = true
			coin.floor = city.top_under(coin.at) + 0.12
		if coin.age < coin.home:
			coin.way.y -= 13 * delta
			coin.at += coin.way * delta
			if coin.at.y < coin.floor and coin.way.y < 0:
				coin.at.y = coin.floor
				coin.way = Vector3(coin.way.x * 0.5, -coin.way.y * 0.45, coin.way.z * 0.5)
		else:
			# Faster and faster, so that nobody can run away from it.
			var fast: float = 5 + 34 * (coin.age - coin.home)
			coin.at = coin.at.move_toward(goal, fast * delta)
			if coin.at.distance_to(goal) < 0.4 or coin.age > 4:
				Sfx.play("coin", null, 0.8, 0.9 + 0.06 * mini(streak, 14))
				streak += 1
				since = 0
				coins.erase(coin)
				look.queue_free()
				continue
		look.position = coin.at
		# Right in front of your eyes it would hide everything.
		look.visible = coin.at.distance_to(goal) > 0.9
		look.rotation = Vector3(coin.age * coin.spin * 0.6, coin.age * coin.spin, 0)
