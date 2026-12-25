class_name Arena
extends Node3D
## What the second half of a boss fight does to the place around you:
## a tide that you jump over, lights that you duck under, anchors that fall from the roof, and blades that hang in the air.

const TIDE := 11.5
const TIDE_FAR := 26.0
## How high your feet have to be to let a tide pass under you.
const JUMPED := 0.55
## The height of the lights. Someone who crouches fits under them.
const LIGHT := 1.42
const LIGHT_FAR := 30.0
const TURN := 0.95
const ANCHOR_SIZE := 3.4
const FIRE_SIZE := 2.4
const FIRE_HURTS := 13.0
const FLOOD := 0.85

var run: Run
var tides: Array[Dictionary] = []
var lights: Array[Dictionary] = []
var anchors: Array[Dictionary] = []
var fires: Array[Dictionary] = []

## Whether a boss in its second form has changed the place in this way.
func has(what: String) -> bool:
	return run.bosses.any(func(boss): return boss.alive and boss.second and what in Data.BOSSES[boss.id].second.arena)

## How high a boss holds the water, or minus infinity.
func flood() -> float:
	var high := -INF
	for boss in run.bosses:
		if boss.alive and boss.second and "flood" in Data.BOSSES[boss.id].second.arena:
			high = maxf(high, boss.home.y + FLOOD)
	return high

func tick(delta: float) -> void:
	_tick_tides(delta)
	_tick_lights(delta)
	_tick_anchors(delta)
	_tick_fires(delta)

func _foes(who: Boss) -> Array:
	return run.bodies.filter(func(body): return body.alive and not body.down and body != who and run.hostile(who, body))

## The same place, but over the water.
func dry(at: Vector3) -> Vector3:
	return Vector3(at.x, maxf(at.y, run.water), at.z)

func _ground(body: Body) -> float:
	return run.city.top_under(body.place + Vector3.UP * 0.3)

func tide(who: Boss, wait := 0.0) -> void:
	tides.append({at = who.place, far = 1.0, who = who, hit = [], wait = wait, glow = who.glow})

func _tick_tides(delta: float) -> void:
	for each in tides:
		if each.wait > 0:
			each.wait -= delta
			if each.wait <= 0 and is_instance_valid(each.who):
				each.at = each.who.place
				Sfx.play("tide", each.at)
			continue
		if not is_instance_valid(each.who) or not each.who.alive:
			each.far = INF
			continue
		each.far += TIDE * delta
		var top := dry(each.at)
		run.fx.ring(top, each.far, each.glow.lightened(0.3), 0.035)
		run.fx.ring(top + Vector3.UP * 0.3, each.far - 0.25, each.glow.lightened(0.6), 0.035)
		for body in _foes(each.who):
			var gap := Vector2(body.place.x - each.at.x, body.place.z - each.at.z).length()
			if body in each.hit or absf(gap - each.far) > 0.6 or absf(_ground(body) - each.at.y) > 1.6:
				continue
			each.hit.append(body)
			if body.place.y - _ground(body) < JUMPED:
				body.push = ((body.place - each.at) * Vector3(1, 0, 1)).normalized() * 12
				# Only you can jump.
				body.hurt(each.who.damage * (1.5 if body == run.player else 0.6), each.who)
	tides = tides.filter(func(each): return each.far < TIDE_FAR)

func sweep(who: Boss) -> void:
	var way: Vector3 = (run.player.place - who.place) if who.target == null else (who.target.place - who.place)
	# It begins between two of the lights, never on you.
	lights.append({who = who, angle = atan2(way.x, way.z) + PI / 3, left = 4.2, turn = TURN * (1 if run.rng.randf() < 0.5 else -1), again = {}, warm = 0.5})
	Sfx.play("sweep", who.place)

func _tick_lights(delta: float) -> void:
	for each in lights:
		each.left -= delta
		if not is_instance_valid(each.who) or not each.who.alive:
			each.left = 0
			continue
		each.warm -= delta
		if each.warm <= 0:
			each.angle += each.turn * delta
		var from: Vector3 = each.who.place + Vector3.UP * LIGHT
		for i in 3:
			var way := Vector3.BACK.rotated(Vector3.UP, each.angle + TAU * i / 3)
			var far := minf(LIGHT_FAR, run.city.ray(from, way, LIGHT_FAR).distance)
			run.fx.tracer(from, from + way * far, each.who.glow.lightened(0.0 if each.warm > 0 else 0.4), 0.03, 0.03 if each.warm > 0 else 0.13)
			if each.warm > 0:
				continue
			for body in _foes(each.who):
				var gap: Vector3 = body.place - each.who.place
				var ahead := gap.dot(way)
				if ahead < 0.8 or ahead > far or absf(gap.cross(Vector3.UP).dot(way)) > body.radius + 0.15 or each.again.get(body, 0.0) > run.clock.elapsed():
					continue
				if from.y > body.place.y and from.y < body.place.y + body.tall:
					each.again[body] = run.clock.elapsed() + 0.7
					run.fx.burst(from + way * ahead, each.who.glow, 8)
					body.hurt(each.who.damage * (1.2 if body == run.player else 0.5), each.who)
	lights = lights.filter(func(each): return each.left > 0)

func drop_anchors(who: Boss, many: int) -> void:
	var goal: Vector3 = who.target.place if who.target else run.player.place
	for i in many:
		var spot := goal if i == 0 else run._near(goal, 8)
		anchors.append({at = spot, who = who, left = 1.1 + 0.2 * i, all = 1.1 + 0.2 * i, look = null})

func _tick_anchors(delta: float) -> void:
	for each in anchors:
		var before: float = each.left
		each.left -= delta
		if each.left > 0:
			if fmod(each.left, 0.12) > fmod(before, 0.12):
				run.fx.ring(dry(each.at), ANCHOR_SIZE * clampf(1 - each.left / each.all * 0.6, 0, 1), Color(1, 0.4, 0.15), 0.13)
			if each.look == null and each.left < 0.4:
				each.look = Models.make("fallen_anchor", Color(1, 0.45, 0.2))
				each.look.rotation = Vector3(run.rng.randf_range(-0.25, 0.25), run.rng.randf() * TAU, run.rng.randf_range(-0.25, 0.25))
				add_child(each.look)
			if each.look:
				each.look.position = each.at + Vector3.UP * each.left * 32
		elif before > 0:
			each.look.position = each.at
			Sfx.play("anchor", each.at)
			run.fx.dust(each.at, 1.6)
			run.blast(each.at, ANCHOR_SIZE, _strength(each.who) * 1.7, each.who if is_instance_valid(each.who) else null, true, 0.0)
			burn(each.at, each.who if is_instance_valid(each.who) else null)
		elif each.left < -9:
			# Back into the ground.
			each.look.position.y -= delta * 1.2
	for each in anchors:
		if each.look and each.left <= 0:
			# Nobody needs to see one from inside.
			each.look.visible = Vector2(run.eye.position.x - each.at.x, run.eye.position.z - each.at.z).length() > 1.3
		if each.left < -11 and each.look:
			each.look.queue_free()
	anchors = anchors.filter(func(each): return each.left >= -11)

func _strength(who: Variant) -> float:
	return who.damage if is_instance_valid(who) else 15.0

## A patch of floor that burns for a while.
func burn(at: Vector3, who: Boss, seconds := 9.0, by: Body = null) -> void:
	var look := MeshInstance3D.new()
	look.mesh = CylinderMesh.new()
	look.mesh.height = 0.015
	look.mesh.top_radius = FIRE_SIZE
	look.mesh.bottom_radius = FIRE_SIZE
	look.mesh.radial_segments = 11
	look.mesh.rings = 1
	look.material_override = Paint.embers()
	look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	look.position = Vector3(at.x, maxf(run.city.top_under(at + Vector3.UP * 0.3), at.y - 2) + 0.03, at.z)
	add_child(look)
	fires.append({at = at, who = who, by = by, left = seconds, bite = 0.0, look = look})

func _tick_fires(delta: float) -> void:
	for each in fires:
		each.left -= delta
		each.bite -= delta
		var much := clampf(each.left, 0.01, 1)
		each.look.scale = Vector3(much, 1, much)
		if randf() < delta * 16:
			var out := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * FIRE_SIZE * 0.65
			run.fx.puff(each.at + out + Vector3.UP * 0.1, Color(1, randf_range(0.3, 0.7), 0.1), 1.6)
		if each.bite <= 0:
			each.bite = 0.4
			for body in run.bodies.duplicate():
				var ours: bool = each.by != null
				if not body.alive or (body.side() == "diver" if ours else body.side() == "city") or body.place.y - each.at.y > 0.6 or body.place.distance_to(each.at) > FIRE_SIZE:
					continue
				if ours:
					body.hurt(FIRE_HURTS * 2.2 * each.bite * run.build.of("damage"), each.by if is_instance_valid(each.by) else null)
				else:
					body.hurt(FIRE_HURTS * each.bite * (1.0 if body == run.player else 0.5), each.who if is_instance_valid(each.who) else null)
		if each.left <= 0:
			each.look.queue_free()
	fires = fires.filter(func(each): return each.left > 0)

## Blades that hang around a boss for a moment, and then come for you one by one.
func feathers(who: Boss, many: int) -> void:
	var side := who.facing().cross(Vector3.UP)
	for i in many:
		var turn := PI * (i + 0.5) / many
		var at := who.place + side * cos(turn) * 3.0 + Vector3.UP * (1.6 + sin(turn) * 2.4)
		if not run.city.sees(who.chest(), at):
			continue
		run.bolts.append({at = at, way = -who.facing() * 0.01 + Vector3.UP * 0.3, damage = who.damage * 0.75, who = who, side = who.side(), glow = who.glow, left = 6.0, hold = 0.8 + 0.16 * i})
		run.fx.burst(at, who.glow, 3)
