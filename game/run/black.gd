class_name Black
extends RefCounted
## What the black chips do, and the chips that need to remember something.

const WHITE := Color(0.96, 0.95, 1)
const ZAP := Color(0.55, 0.9, 1)
const VENOM := Color(0.55, 1, 0.25)
const HOT := Color(1, 0.72, 0.2)
## How far apart two puddles may be for lightning to run between them.
const LINE := 13.0
## How close you have to come to a turret to be shocked by it.
const COIL := 6.0
## Seconds in which three kills have to happen, and how long everything is slow after that.
const QUICK := 4.0
const LONG := 5.0

var run: Run
## Seconds left in which everyone except you is slow.
var overclock := 0.0
var kills: Array[float] = []
var line_wait := 0.0
var coil_wait := 0.0
## Those who hit you and wear a shock for it.
var stung: Array[Body] = []
var sting_wait := 0.0

func _init(which: Run) -> void:
	run = which

func tick(delta: float) -> void:
	var build := run.build
	if overclock > 0:
		overclock -= delta
		if overclock <= 0:
			Sfx.play("overclock_end")
	line_wait -= delta
	if line_wait <= 0 and build.of("power_line") > 0:
		line_wait = 0.45
		_run_lightning()
	coil_wait -= delta
	if coil_wait <= 0 and build.of("tesla") > 0:
		coil_wait = 0.9
		_coils()
	sting_wait -= delta
	if stung and sting_wait <= 0:
		sting_wait = 0.35
		for body in stung.duplicate():
			if is_instance_valid(body) and body.alive and body.position.distance_to(run.player.position) < 45:
				run.fx.lightning(run.player.chest() - Vector3.UP * 0.3, body.chest(), ZAP)
				run.shock(body, 13 * build.of("thorns") * (1 + 0.09 * run.level), run.player, 0)
		stung.clear()

## How fast time goes for someone.
func pace(body: Body) -> float:
	return 1.0 if overclock <= 0 or body == run.player or body == run.player.puppet or body in run.drones or body in run.turrets else 0.3

# --- Power Line

## Which puddles are joined: every one with the two that are nearest to it.
func lines() -> Array:
	var found := []
	var spots := run.puddles.map(func(puddle): return puddle.at)
	spots.sort_custom(func(a, b): return a.distance_squared_to(run.player.place) < b.distance_squared_to(run.player.place))
	spots = spots.slice(0, 9)
	for i in spots.size():
		var others := range(spots.size()).filter(func(k): return k != i and spots[k].distance_to(spots[i]) < LINE and spots[k].distance_to(spots[i]) > 0.6 and absf(spots[k].y - spots[i].y) < 2.5)
		others.sort_custom(func(a, b): return spots[a].distance_squared_to(spots[i]) < spots[b].distance_squared_to(spots[i]))
		for k in others.slice(0, 2):
			var pair := [mini(i, k), maxi(i, k)]
			if pair not in found and run.city.sees(spots[i] + Vector3.UP * 0.7, spots[k] + Vector3.UP * 0.7):
				found.append(pair)
	return found.map(func(pair): return [spots[pair[0]], spots[pair[1]]])

func _run_lightning() -> void:
	var all := lines()
	if all.is_empty():
		return
	var struck := []
	for line in all:
		run.fx.lightning(line[0] + Vector3.UP * 0.5, line[1] + Vector3.UP * 0.5, ZAP, 0.22, 0.05)
		for body in run.bodies:
			if body.alive and not body.down and body not in struck and run.hostile(run.player, body) and _between(body.position, line[0], line[1]):
				struck.append(body)
	Sfx.play("power_line", all[0][0], 0.8)
	for body in struck:
		if is_instance_valid(body) and body.alive:
			run.shock(body, 15 + 2 * run.level, run.player, 0)

static func _between(place: Vector3, from: Vector3, to: Vector3) -> bool:
	var nearest := Geometry3D.get_closest_point_to_segment(place, from, to)
	return Vector2(place.x - nearest.x, place.z - nearest.z).length() < 1.5 and absf(place.y - nearest.y) < 2.4

# --- Smart Round

## The way to the nearest head that a bullet can still reach from here, or nothing.
func to_a_head(who: Body, from: Vector3, most: float) -> Vector3:
	var best := Vector3.ZERO
	var nearest := minf(most, 45.0)
	for body in run.bodies:
		if not body.alive or body.down or not run.hostile(who, body):
			continue
		var head := body.position + Vector3.UP * body.tall * 0.92
		var gap := head.distance_to(from)
		if gap < nearest and gap > 0.3 and run.city.sees(from, head):
			nearest = gap
			best = (head - from).normalized()
	return best

# --- Plague

func burst(enemy: Body) -> void:
	var at := enemy.position
	run.fx.ring(at, 7, VENOM, 0.45)
	run.fx.ring(at, 4, VENOM, 0.3)
	run.fx.burst(enemy.chest(), VENOM, 34)
	Sfx.play("plague", at)
	for other in run.enemies_near(at, 7):
		if other == enemy or not is_instance_valid(other) or not other.alive:
			continue
		var fresh: bool = other.hacked <= 0
		run.fx.lightning(enemy.chest(), other.chest(), VENOM, 0.3, 0.06)
		other.hacked = maxf(other.hacked, 5)
		other.hurt(16 + 3 * run.level, run.player)
		if fresh and is_instance_valid(other) and other.alive:
			run.cast_hack(other, enemy.chest())

# --- Overclock

func count_kill() -> void:
	if run.build.of("overclock") <= 0:
		return
	var now := run.clock.elapsed()
	kills = kills.filter(func(when): return now - when < QUICK)
	kills.append(now)
	if kills.size() >= 3:
		kills.clear()
		if overclock <= 0:
			Sfx.play("overclock")
			run.fx.ring(run.player.place, 6, HOT, 0.5)
			run.fx.ring(run.player.place, 11, HOT, 0.7)
		overclock = LONG

# --- Tesla Turret

func _coils() -> void:
	for turret in run.turrets.duplicate():
		if turret.decoy or not turret.alive:
			continue
		var near := run.enemies_near(turret.position, COIL).filter(func(b): return run.city.sees(turret.chest(), b.chest())).slice(0, 1 if turret.tiny else 4)
		if near.is_empty():
			continue
		run.fx.ring(turret.place, COIL * 0.6, ZAP, 0.25)
		Sfx.play("tesla", turret.position)
		for body in near:
			if is_instance_valid(body) and body.alive:
				run.fx.lightning(turret.position + Vector3.UP * turret.tall, body.chest(), ZAP, 0.25, 0.06)
				run.shock(body, 14 + 2 * run.level, turret, 0)
