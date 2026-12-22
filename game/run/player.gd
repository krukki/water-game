class_name Player
extends Body
## You. This is the only place that reads the keyboard and mouse during a Breach.

const EYES := 1.62
const GRAVITY := 19.0
const JUMP := 7.4

var controls := {move = Vector2.ZERO, jump = false, fire = false, use = false, dash = false}
var yaw := 0.0
var pitch := 0.0
var fall_speed := 0.0
var jumps_left := 0
var on_floor := true
var guns: Array[Gun] = []
var held := 0
var last_hit: Body
var rush := 0.0
var dash_wait := 0.0
var taken := 0.0
var since_hurt := 99.0
var puppet: Body
var puppet_left := 0.0
var puppet_wait := 0.0
var camera_spot: Item
var bot: Bot
var kick := Vector2.ZERO
var slide := Vector3.ZERO

func _init() -> void:
	team = "diver"
	radius = 0.38

## Whether a person is playing, instead of a test.
var human := false

func _input(event: InputEvent) -> void:
	if not human or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		var calm: float = 0.0022 * run.save.data.settings.mouse
		turn_view(event.screen_relative * calm)
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		hold(posmod(held + (1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), guns.size()))
	elif event is InputEventKey and event.pressed and not event.echo:
		_key(event.physical_keycode)

func _key(key: Key) -> void:
	if key >= KEY_1 and key <= KEY_7:
		if run.offered_chip:
			run.swap_offered(key - KEY_1)
		else:
			hold(key - KEY_1)
		return
	match key:
		KEY_SPACE: controls.jump = true
		KEY_SHIFT: controls.dash = true
		KEY_R: gun().reload()
		KEY_F: run.place_turret(place + facing() * 1.6)
		KEY_G: run.use_power()
		KEY_C: run.order_crew()
		KEY_X:
			for friend in run.crew:
				friend.follow = not friend.follow
			if run.crew:
				run.say("Crew: following" if run.crew[0].follow else "Crew: holding here")
		KEY_Q:
			if puppet or camera_spot:
				run.release()
			else:
				var enemy := run.aimed_enemy()
				if enemy:
					run.possess(enemy)

func _read_held_keys() -> void:
	var on := func(key: Key) -> float: return 1.0 if Input.is_physical_key_pressed(key) else 0.0
	var ready := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	controls.move = Vector2(on.call(KEY_D) - on.call(KEY_A), on.call(KEY_W) - on.call(KEY_S)) if ready else Vector2.ZERO
	controls.fire = ready and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	controls.use = ready and Input.is_physical_key_pressed(KEY_E)

func hold(slot: int) -> void:
	if slot < guns.size() and slot != held:
		gun().reloading = 0
		held = slot
		Sfx.play("tick")

func gun() -> Gun:
	return guns[held]

func aim_way() -> Vector3:
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))

func facing() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))

func eyes() -> Vector3:
	return position + Vector3.UP * EYES

func look_at_point(point: Vector3) -> void:
	var way := (point - eyes()).normalized()
	yaw = atan2(-way.x, -way.z)
	pitch = asin(clampf(way.y, -1, 1))

func turn_view(by: Vector2) -> void:
	yaw = wrapf(yaw - by.x, -PI, PI)
	pitch = clampf(pitch - by.y, -1.5, 1.5)

func tick(delta: float) -> void:
	super(delta)
	if bot:
		bot.play(delta)
	elif human:
		_read_held_keys()
	since_hurt += delta
	# Catching your breath, so that one early mistake does not end a Breach.
	if since_hurt > 6 and health < max_health / 2:
		health = minf(max_health / 2, health + 5 * delta)
	rush = maxf(0, rush - delta)
	dash_wait -= delta
	if kick != Vector2.ZERO:
		var part := kick * minf(1, 18 * delta)
		turn_view(Vector2(-part.x, -part.y) * 0.0175)
		kick -= part
	for each in guns:
		each.tick(delta, run.build)
	if puppet or camera_spot:
		_play_puppet(delta)
	else:
		_walk(delta)
		if controls.fire and stun <= 0:
			var before := gun().streak
			kick += gun().pull(run, self, eyes(), aim_way(), run.build, clampf(moved / 6, 0, 1))
			if gun().streak != before:
				run.fx.muzzle(self)
		elif not controls.fire:
			gun().let_go = true
	controls.jump = false
	controls.dash = false

func _wish() -> Vector3:
	var ahead := facing()
	var move: Vector2 = controls.move.limit_length(1)
	return ahead * move.y + ahead.cross(Vector3.UP) * move.x

func _walk(delta: float) -> void:
	var build := run.build
	var depth := run.water - place.y
	var quick := 6.4 * build.of("speed") * (1 + (build.of("adrenal") if rush > 0 else 0.0))
	if depth > 0.4:
		quick *= 1 - clampf(depth / 1.2, 0, 1) * clampf(build.of("water_drag"), 0, 0.8)
	if stun > 0:
		quick *= 0.4
	if controls.dash and build.of("dash") > 0 and dash_wait <= 0:
		dash_wait = 1.6
		slide = (_wish() if controls.move != Vector2.ZERO else facing()) * 17
		Sfx.play("dash")
	slide *= maxf(0, 1 - 5 * delta)
	var by := (_wish() * quick + slide + push) * delta
	push *= maxf(0, 1 - 6 * delta)
	if not _fits(place.x, place.z):
		# Should not happen, but nobody should ever be stuck in a wall.
		place = place.move_toward(run.city.node_position(run.city.node_at(place)), 3 * delta)
	var pieces := ceili(by.length() / 0.3)
	for i in pieces:
		_slide(by / pieces)

	# Deep water carries you, so that you can always reach a ramp.
	var swim := run.water - 1.25
	if on_floor or place.y <= swim + 0.05:
		jumps_left = int(build.of("jumps"))
	if controls.jump and jumps_left > 0:
		jumps_left -= 1
		fall_speed = JUMP
		on_floor = false
	fall_speed -= GRAVITY * delta
	if place.y < swim:
		fall_speed = maxf(fall_speed, 2.5)
	var up := place.y + fall_speed * delta
	if fall_speed > 0 and run.city.blocks(place.x, place.z, up, tall) and not run.city.blocks(place.x, place.z, place.y, tall):
		fall_speed = 0
		up = place.y
	var ground := _floor(place.x, place.z, place.y)
	if up <= ground or (on_floor and fall_speed <= 0 and up - ground < 0.45):
		up = ground
		if fall_speed < -9:
			Sfx.play("land")
		fall_speed = 0
		on_floor = true
	else:
		on_floor = false
	place.y = up
	position = place
	heading = yaw
	rotation.y = yaw

func _slide(by: Vector3) -> void:
	for step in [by, Vector3(by.x, 0, 0), Vector3(0, 0, by.z)]:
		if _fits(place.x + step.x, place.z + step.z):
			place += step
			stride += step.length()
			return

func _fits(x: float, z: float) -> bool:
	for corner in [Vector2(radius, radius), Vector2(-radius, radius), Vector2(radius, -radius), Vector2(-radius, -radius)]:
		if run.city.blocks(x + corner.x, z + corner.y, place.y, tall):
			return false
	return true

func _floor(x: float, z: float, feet: float) -> float:
	var highest := run.city.top_under(Vector3(x, feet + City.STEP, z))
	for corner in [Vector2(radius, radius), Vector2(-radius, radius), Vector2(radius, -radius), Vector2(-radius, -radius)]:
		var top := run.city.top_under(Vector3(x + corner.x, feet + City.STEP, z + corner.y))
		if top <= feet + City.STEP:
			highest = maxf(highest, top)
	return highest

func _play_puppet(delta: float) -> void:
	puppet_left -= delta
	puppet_wait -= delta
	if camera_spot:
		for other in run.bodies:
			if other is Enemy and run.city.sees(run.view_from(), other.chest()):
				other.marked = 20
	elif not is_instance_valid(puppet) or not puppet.alive:
		run.release()
		return
	else:
		var way := _wish()
		puppet.heading = yaw
		if way != Vector3.ZERO and puppet is not Boss:
			puppet.step_along(way, delta * 1.25)
			puppet.heading = yaw
		if controls.fire and puppet_wait <= 0:
			puppet_wait = 0.3 if puppet is Boss else 0.4
			run.bolt(puppet, puppet.chest() + aim_way() * (puppet.radius + 0.4), puppet.chest() + aim_way() * 30, puppet.damage * 2.2, 40)
			if puppet is Boss:
				puppet.hurt(puppet.max_health * 0.008, self)
	if puppet_left <= 0:
		run.release()

func soften(amount: float, _from: Body, _head: bool) -> float:
	since_hurt = 0
	amount *= run.build.of("enemy_damage")
	if bot and bot.tough:
		taken += amount
		return minf(amount, maxf(0, health - 1))
	taken += amount
	return amount

func pull() -> float:
	return 0.7 if puppet or camera_spot else 1.25
