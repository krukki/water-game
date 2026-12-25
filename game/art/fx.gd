class_name Fx
extends MultiMeshInstance3D
## Short-lived sparks, tracers and rings, all drawn as one batch of small glowing cubes.

const MOST := 900
var sparks: Array[Dictionary] = []
var numbers: Array[Dictionary] = []
var flash := 0.0
## How long to show that a shot hit, or killed.
var hit := 0.0
var hit_head := false
var kill := 0.0
## Where the last hits on you came from: {from, much: 1 takes all your health, left}
var wounds: Array[Dictionary] = []
## Whom you hit a moment ago: {body, left}
var struck: Array[Dictionary] = []
## Sparks right in front of this are left out.
var eye: Camera3D

func _init() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	var cube := BoxMesh.new()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.albedo_color = Color(1.5, 1.5, 1.5)
	cube.material = paint
	multimesh.mesh = cube
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-50, -20, -50), Vector3(260, 120, 260))

func _add(at: Transform3D, colour: Color, life: float, way := Vector3.ZERO, heavy := 0.0) -> void:
	if sparks.size() < MOST - 120:
		sparks.append({at = at, colour = colour, left = life, life = life, way = way, heavy = heavy})

func burst(at: Vector3, colour: Color, count: int) -> void:
	for i in count:
		var way := Vector3(randf_range(-1, 1), randf_range(-0.2, 1.3), randf_range(-1, 1)) * randf_range(1.5, 5.5)
		_add(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * randf_range(0.05, 0.13)), at), colour, randf_range(0.2, 0.6), way, 9)

## Sparks that shoot up out of something that opens.
func fountain(at: Vector3, colour: Color, count: int) -> void:
	for i in count:
		var way := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 1.1 + Vector3.UP * randf_range(2.5, 6.5)
		_add(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * randf_range(0.03, 0.09)), at), colour.lightened(randf() * 0.4), randf_range(0.4, 0.95), way, 9)

## An empty case that flies out of the gun. what: 0 is brass, 1 is a shotgun shell.
func shell(at: Vector3, way: Vector3, what: int) -> void:
	var size := Vector3(0.012, 0.012, 0.035) if what == 0 else Vector3(0.024, 0.024, 0.06)
	_add(Transform3D(Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU) * Basis.from_scale(size), at), Color(0.8, 0.6, 0.15) if what == 0 else Color(0.9, 0.7, 0.05), 0.9, way, 11)
	if sparks:
		sparks[-1].shell = true

func tracer(from: Vector3, to: Vector3, colour: Color, life := 0.07, thick := 0.035) -> void:
	var gap := to - from
	if gap.length() < 0.2:
		return
	var up := Vector3.UP if absf(gap.normalized().y) < 0.98 else Vector3.RIGHT
	var turn := Basis.looking_at(gap, up)
	_add(Transform3D(turn * Basis.from_scale(Vector3(thick, thick, gap.length())), (from + to) / 2), colour, life)

## The trail of your own bullet. It begins right in front of your eyes, so it is thin there, and as thick as others only some steps away.
func own_tracer(from: Vector3, to: Vector3, colour: Color, life: float, thick: float) -> void:
	var gap := from.distance_to(to)
	var at := from
	for each: Vector2 in [Vector2(1.2, 0.2), Vector2(3.5, 0.5), Vector2(INF, 1.0)]:
		var next := from.lerp(to, minf(1, each.x / maxf(gap, 0.01)))
		tracer(at, next, colour, life, thick * each.y)
		at = next

func beam(from: Vector3, to: Vector3, colour: Color, life: float) -> void:
	tracer(from, to, colour, life, 0.05)

## A crooked line of electricity.
func lightning(from: Vector3, to: Vector3, colour: Color, life := 0.18, thick := 0.045) -> void:
	var many := clampi(int(from.distance_to(to) / 1.1), 2, 12)
	var at := from
	for i in many:
		var next := from.lerp(to, (i + 1.0) / many)
		if i < many - 1:
			next += Vector3(randf_range(-0.4, 0.4), randf_range(-0.35, 0.45), randf_range(-0.4, 0.4))
		tracer(at, next, colour.lightened(randf() * 0.5), life * randf_range(0.7, 1.2), thick)
		at = next

func ring(at: Vector3, size: float, colour: Color, life: float) -> void:
	var count := clampi(int(size * 4), 16, 48)
	for i in count:
		var angle := TAU * i / count
		var spot := at + Vector3(cos(angle) * size, 0.12, sin(angle) * size)
		_add(Transform3D(Basis(Vector3.UP, -angle) * Basis.from_scale(Vector3(0.12, 0.1, size * 3.6 / count)), spot), colour, life)

## Air that leaks out and rises.
func puff(at: Vector3, colour: Color, size: float) -> void:
	_add(Transform3D(Basis.from_scale(Vector3.ONE * randf_range(0.04, 0.10) * size), at), colour, randf_range(0.5, 1.1), Vector3(randf_range(-0.6, 0.6), randf_range(0.8, 2.0), randf_range(-0.6, 0.6)), -1.5)

## Thin smoke out of a hot barrel, also right in front of your eyes.
func smoke(at: Vector3) -> void:
	_add(Transform3D(Basis.from_euler(Vector3(randf(), randf(), randf())) * Basis.from_scale(Vector3.ONE * randf_range(0.006, 0.014)), at), Color(0.42, 0.45, 0.52), randf_range(0.35, 0.8), Vector3(randf_range(-0.06, 0.06), randf_range(0.18, 0.4), randf_range(-0.06, 0.06)), -0.2)
	if sparks:
		sparks[-1].shell = true

## A tiny flame on a hot gun.
func ember(at: Vector3, colour: Color) -> void:
	_add(Transform3D(Basis.from_euler(Vector3(randf(), randf(), randf())) * Basis.from_scale(Vector3.ONE * randf_range(0.004, 0.010)), at), colour, randf_range(0.2, 0.5), Vector3(randf_range(-0.05, 0.05), randf_range(0.15, 0.4), randf_range(-0.05, 0.05)), -0.3)
	if sparks:
		sparks[-1].shell = true

## A low ring of dust, where something heavy came down.
func dust(at: Vector3, size: float) -> void:
	for i in 12:
		var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 12 + randf() * 0.3)
		_add(Transform3D(Basis.from_scale(Vector3.ONE * randf_range(0.05, 0.11) * size), at + out * 0.35 * size + Vector3.UP * 0.08), Color(0.45, 0.5, 0.75), randf_range(0.25, 0.5), out * randf_range(1.5, 3.2) * size + Vector3.UP * 0.7, 2.0)

## Light that breaks out in straight lines.
func rays(at: Vector3, colour: Color, count: int, far: float, thick := 0.09, pale := 0.5) -> void:
	for i in count:
		var out := Vector3(randf_range(-1, 1), randf_range(-0.3, 1), randf_range(-1, 1)).normalized()
		tracer(at, at + out * far * randf_range(0.6, 1.2), colour.lightened(pale), randf_range(0.12, 0.3), thick)

func muzzle(_who: Player) -> void:
	flash = 0.05

func number(at: Vector3, amount: float, head: bool) -> void:
	hit = 0.13
	hit_head = head
	numbers.append({at = at + Vector3(randf_range(-0.3, 0.3), 0, 0), text = str(maxi(1, roundi(amount))), head = head, left = 0.7})

## You were hit from there. Hits from the same side add up.
func wound(from: Vector3, much: float) -> void:
	for each in wounds:
		if each.from.distance_to(from) < 1.5:
			each.much = minf(1, each.much * each.left + much)
			each.left = 1.0
			each.from = from
			return
	wounds.append({from = from, much = much, left = 1.0})

func strike(body: Body) -> void:
	struck = struck.filter(func(each): return is_instance_valid(each.body) and each.body != body)
	struck.append({body = body, left = 2.6})
	if struck.size() > 6:
		struck.pop_front()

func step(delta: float, bolts: Array[Dictionary]) -> void:
	flash = maxf(0, flash - delta)
	hit = maxf(0, hit - delta)
	kill = maxf(0, kill - delta)
	for each in numbers:
		each.left -= delta
		each.at.y += delta * 1.4
	numbers = numbers.filter(func(n): return n.left > 0)
	for each in wounds + struck:
		each.left -= delta
	wounds = wounds.filter(func(one): return one.left > 0)
	struck = struck.filter(func(one): return one.left > 0 and is_instance_valid(one.body) and one.body.alive)
	var still: Array[Dictionary] = []
	var count := 0
	for spark in sparks:
		spark.left -= delta
		if spark.left <= 0:
			continue
		if spark.way != Vector3.ZERO:
			spark.way.y -= spark.heavy * delta
			spark.at.origin += spark.way * delta
		still.append(spark)
		if spark.way != Vector3.ZERO and eye and spark.at.origin.distance_squared_to(eye.position) < 1.2 and not spark.get("shell", false):
			continue
		multimesh.set_instance_transform(count, spark.at)
		multimesh.set_instance_color(count, spark.colour * (0.4 + 0.6 * spark.left / spark.life))
		count += 1
	sparks = still
	for shot in bolts:
		if count >= MOST:
			break
		# This close it would only fill the screen.
		if eye and shot.at.distance_squared_to(eye.position) < 2.5:
			continue
		multimesh.set_instance_transform(count, Transform3D(Basis.looking_at(shot.way, Vector3.UP if absf(shot.way.y) < 0.98 else Vector3.RIGHT) * Basis.from_scale(Vector3(0.13, 0.13, 0.55)), shot.at))
		multimesh.set_instance_color(count, shot.glow)
		count += 1
	multimesh.visible_instance_count = count
