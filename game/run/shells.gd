class_name Shells
extends Node3D
## What flies slower than a bullet, or stays where it hits: grenades, harpoons, and the line that pulls you.

const HEAVY := 15.0
const THROWN := 27.0
const FUSE := 1.5
const SIZE := 4.2
## How far a harpoon can carry someone to a wall.
const CARRY := 8.0
const STEEL := Color(0.55, 0.95, 1)
const HOT := Color(1, 0.55, 0.15)

var run: Run
var grenades: Array[Dictionary] = []
## Harpoons that stick in something: {node, left}
var darts: Array[Dictionary] = []
## Harpoons in someone, about to go off: {body, left, damage, who}
var bombs: Array[Dictionary] = []

func tick(delta: float) -> void:
	for each in grenades.duplicate():
		_fly(each, delta)
	grenades = grenades.filter(func(each): return each.left > 0)
	for each in darts:
		each.left -= delta
		if each.left <= 0 and is_instance_valid(each.node):
			each.node.queue_free()
	darts = darts.filter(func(each): return each.left > 0 and is_instance_valid(each.node))
	for each in bombs:
		each.left -= delta
		if is_instance_valid(each.body) and each.body.alive:
			each.at = each.body.chest()
		if fmod(each.left, 0.16) < delta:
			run.fx.burst(each.at, HOT, 3)
			Sfx.play("mine", each.at)
		if each.left <= 0:
			_burst(each.at, 3.6, each.damage, each.who if is_instance_valid(each.who) else null, false)
	bombs = bombs.filter(func(each): return each.left > 0)
	_rope()

# --- Grenades

func throw(who: Body, from: Vector3, way: Vector3, damage: float, gun: Gun) -> void:
	var kind := gun.quirk()
	var many := {"pops": 0.62, "cluster": 0.7}
	_add(who, from + way * 0.5 - Vector3.UP * 0.1, way * THROWN * (1.5 if kind == "bank" else 1.0) + Vector3.UP * 1.6, damage, SIZE * float(many.get(kind, 1.0)), kind)

func _add(who: Body, at: Vector3, way: Vector3, damage: float, size: float, kind: String) -> void:
	var node := MeshInstance3D.new()
	node.mesh = CapsuleMesh.new()
	node.mesh.radius = 0.055 if kind != "crumb" else 0.035
	node.mesh.height = 0.19 if kind != "crumb" else 0.10
	node.mesh.radial_segments = 8
	node.mesh.rings = 2
	node.material_override = Paint.glow(HOT if who is Player else who.glow, 1.6)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = at
	add_child(node)
	grenades.append({at = at, way = way, left = FUSE if kind != "crumb" else 0.8, damage = damage, size = size, who = who, kind = kind, node = node, bounces = 0})

func _fly(each: Dictionary, delta: float) -> void:
	each.left -= delta
	each.way.y -= HEAVY * (0.25 if each.kind == "bank" else 1.0) * delta
	var gap: Vector3 = each.way * delta
	var far := gap.length()
	var who: Body = each.who if is_instance_valid(each.who) else null
	var way := gap / maxf(far, 0.001)
	var wall := run.city.ray(each.at, way, far + 0.08)
	if who:
		for body in run.bodies:
			if body == who or not body.alive or body.down or body.side() == who.side() or not run.hostile(who, body):
				continue
			# A little wider than a bullet.
			var hit := run._through(body, each.at, way, minf(far, wall.distance) + 0.25)
			if hit.x >= 0:
				each.at += way * hit.x
				each.left = 0
				break
	if each.left > 0:
		if wall.normal != Vector3.ZERO:
			each.at += way * maxf(0, wall.distance - 0.06) + wall.normal * 0.05
			each.bounces += 1
			if each.kind == "bank" and each.bounces <= 3:
				each.way = each.way.bounce(wall.normal)
				var goal := run.black.to_a_head(who, each.at, 30) if who else Vector3.ZERO
				if goal != Vector3.ZERO:
					each.way = goal * each.way.length()
				each.left = FUSE
				run.fx.ring(each.at, 0.6, HOT, 0.2)
			elif each.kind == "bank":
				each.left = 0
			else:
				each.way = each.way.bounce(wall.normal) * 0.42
			if each.way.length() > 1.5:
				Sfx.play("clink", each.at)
		else:
			each.at += gap
	if is_instance_valid(each.node):
		each.node.position = each.at
		each.node.rotation += Vector3(9, 5, 0) * delta
	if randf() < delta * 40:
		run.fx.puff(each.at, HOT, 0.6)
	if each.left <= 0:
		each.node.queue_free()
		_burst(each.at, each.size, each.damage, who, each.kind == "crumb" or each.kind == "pops")
		if each.kind == "cluster":
			for i in 5:
				_add(who if who else run.player, each.at + Vector3.UP * 0.2, Vector3(cos(i * TAU / 5) * 5, 5.5, sin(i * TAU / 5) * 5), each.damage * 0.45, 2.6, "crumb")
		elif each.kind == "warm":
			run.arena.burn(Vector3(each.at.x, run.city.top_under(each.at + Vector3.UP * 0.2), each.at.z), null, 6.0, who)

## A blast by someone with a gun, with what their chips do to whoever is in it.
func _burst(at: Vector3, size: float, damage: float, who: Body, small: bool) -> void:
	var in_it := run.enemies_near(at, size) if who == run.player else []
	for body in in_it:
		if run.build.of("chill") > 0:
			body.slowed = maxf(body.slowed, 0.7 + 0.8 * run.build.of("chill"))
	if who == run.player:
		damage *= 1.0 + run.build.of("wallet") * minf(12, run.pot / 50.0) + (run.build.of("last_breath") if run.player.health < run.player.max_health * 0.35 else 0.0)
		if in_it:
			run.player.last_hit = in_it[0]
		run.cameras.hit_around(at, size * 0.6)
	run.blast(at - Vector3.UP * 0.3, size, damage, who, small)
	if who == run.player and run.build.of("live_wire") > 0:
		for body in in_it:
			if is_instance_valid(body) and body.alive and body.wet():
				run.shock(body, 4 * run.build.of("live_wire"), who, 0)

# --- Harpoons

## Carries someone along, up to a wall if one is near, and holds them there.
func pin(body: Body, way: Vector3, hold := 2.4) -> void:
	if body is Boss or body is Eel or not body.alive:
		if body is Boss:
			body.stun = maxf(body.stun, 0.25)
		return
	var flat := (way * Vector3(1, 0, 1)).normalized()
	if flat == Vector3.ZERO:
		return
	var wall := run.city.ray(body.chest(), flat, CARRY)
	var far := maxf(0, wall.distance - body.radius)
	var held: bool = wall.normal != Vector3.ZERO
	# A push slows down by itself, and ends after a sixth of its speed.
	body.push = flat * 6.0 * (far if held else 3.0)
	body.stun = maxf(body.stun, hold if held else 0.8)
	stick(body, Vector3.UP * body.tall * 0.58 - flat * 0.25, flat, hold if held else 0.8)
	if held:
		run.fx.burst(body.chest() + flat * far, STEEL, 8)
		Sfx.play("stick", body.position + flat * far)

func reel(body: Body, who: Body) -> void:
	if body is Boss or body is Eel or not body.alive:
		return
	var gap := (who.place - body.place) * Vector3(1, 0, 1)
	body.push = gap.normalized() * 6.0 * maxf(0, gap.length() - 2.4)
	body.stun = maxf(body.stun, 1.0)
	run.fx.tracer(who.chest(), body.chest(), STEEL, 0.25, 0.03)
	Sfx.play("reel", who.position if who != run.player else null)

## Leaves a harpoon in something.
func stick(where: Node3D, at: Vector3, way: Vector3, seconds: float) -> void:
	if darts.size() > 24:
		darts[0].left = 0
	var node := Node3D.new()
	var shaft := MeshInstance3D.new()
	shaft.mesh = BoxMesh.new()
	shaft.mesh.size = Vector3(0.035, 0.035, 1.0)
	shaft.position.z = 0.35
	shaft.material_override = Paint.glow(STEEL, 0.9)
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(shaft)
	where.add_child(node)
	node.position = at
	if where == self:
		node.basis = Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.98 else Vector3.RIGHT)
	else:
		node.global_basis = Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.98 else Vector3.RIGHT)
	darts.append({node = node, left = seconds})

func bomb(body: Body, damage: float, who: Body) -> void:
	bombs.append({body = body, at = body.chest(), left = 0.8, damage = damage, who = who})

## What a harpoon does when it hits nobody. While you aim, its line pulls you there.
func in_the_wall(who: Body, at: Vector3, way: Vector3) -> void:
	stick(self, at, way, 5.0)
	if who is Player and who.controls.aim and at.distance_to(who.eyes()) > 3:
		who.hook = at
		who.hook_left = 2.2
		who.hook_near = INF
		who.hook_still = 0.0
		Sfx.play("reel")

func _rope() -> void:
	var me := run.player
	if me.hook != Vector3.INF:
		var from: Vector3 = me.eyes() + run.eye.basis * Vector3(0.18, -0.16, -0.7)
		run.fx.tracer(from, me.hook, STEEL, 0.03, 0.02)
