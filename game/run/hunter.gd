class_name Hunter
extends Diver
## Someone with a name, who comes when you have been caught three times, and only for you.

var id := ""
var trick := ""
var trick_wait := 4.0
var rushing := 0.0
var side_way := 1.0
var side_wait := 0.0

func become(which: String) -> void:
	var from: Dictionary = Data.HUNTERS[which]
	id = which
	title = from.name
	trick = from.trick
	glow = from.glow
	team = "hunter"

func setup(level_now: int, gun_id: String) -> void:
	super(level_now, gun_id)
	max_health *= 3.6
	health = max_health

## Nobody else matters, unless they stand in the way.
func _notice() -> void:
	target = null
	var best := INF
	for other in run.bodies:
		if not other.alive or other.down or not run.hostile(self, other):
			continue
		var gap := other.position.distance_to(position) * (0.35 if other == run.player else 1.0)
		if gap < best and gap < 40 and (other == run.player or gap < 9) and run.city.sees(chest(), other.chest()):
			best = gap
			target = other

func _move(delta: float, fighting: bool) -> void:
	var goal := run.player.place
	var gap := position.distance_to(run.player.position)
	trick_wait -= delta
	if rushing > 0:
		rushing -= delta
		run.fx.burst(position + Vector3.UP * 0.4, glow, 1)
		speed = 17.0
		go_to(goal, delta, 1.6)
		speed = 7.4
		return
	if trick_wait <= 0 and fighting and target == run.player and gap < 24:
		trick_wait = run.rng.randf_range(6.5, 9)
		_do_trick()
	var good: float = minf(gun.data.range * 0.4, 13)
	if not fighting or gap > good:
		go_to(goal, delta, good * 0.7 if fighting else 2.0)
		return
	# Never stands still.
	side_wait -= delta
	if side_wait <= 0:
		side_wait = run.rng.randf_range(0.6, 1.6)
		side_way = -side_way
	var away := ((place - goal) * Vector3(1, 0, 1)).normalized()
	var before := place
	step_along((away.cross(Vector3.UP) * side_way + away * (0.8 if gap < good * 0.45 else 0.0)).normalized() * 0.7, delta)
	if before.distance_to(place) < 0.002:
		side_wait = 0
	turn_to(run.player.position)

func _do_trick() -> void:
	run.fx.ring(place, 2.5, glow, 0.35)
	match trick:
		"rush":
			rushing = 1.0
			Sfx.play("dash", position)
		"blind":
			run.blind_divers(place, 20, 1.7)
		"mines":
			Sfx.play("mine", position)
			for i in 2:
				var crab := run.spawn("mine_crab", run.city.walk(place, facing().rotated(Vector3.UP, 0.8 - 1.6 * i) * 1.4))
				crab.team = "city"
				crab.awake = true
				crab.hunting = true

func soften(amount: float, from: Body, head: bool) -> float:
	return super(amount, from, head) / 0.7
