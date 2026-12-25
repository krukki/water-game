class_name Player
extends Body
## You. This is the only place that reads the keyboard and mouse during a Breach.

const EYES := 1.62
const GRAVITY := 22.0
const JUMP := 8.3
const SPEED := 8.8
## Under water you fall slowly, and swim up a stroke at a time.
const WATER_GRAVITY := 7.0
const STROKE := 4.6
const SLIDE := 19.0
## Standing, and crouched or sliding.
const TALL := 1.8
const CROUCHED := 1.15

var controls := {move = Vector2.ZERO, jump = false, fire = false, use = false, dash = false, aim = false, crouch = false}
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
## Which way and how fast you have been going along the ground, in metres a second.
var drift := Vector3.ZERO
var puppet: Body
var puppet_left := 0.0
var puppet_wait := 0.0
var bot: Bot
## What you shoot with while you carry the core.
var pistol := Gun.new(Data.gun("glock"))
## Where a harpoon pulls you, or infinity.
var hook := Vector3.INF
var hook_left := 0.0
var hook_near := INF
var hook_still := 0.0
const REEL := 25.0
var kick := Vector2.ZERO
var slide := Vector3.ZERO
## How low the eyes are, from 0 to 1.
var low := 0.0
## How far you lean into a slide, from 0 to 1.
var lean := 0.0
var aiming := 0.0
var dashes := 0
## A jump or a click that comes a moment too early waits this long for its turn.
const EARLY := 0.13
var jump_kept := 0.0
var click_kept := 0.0
## Where the last footstep was, in metres walked.
var stepped := 0.0
var beat_wait := 0.0

func _init() -> void:
	team = "diver"
	radius = 0.38

## Whether a person is playing, instead of a test.
var human := false

func _input(event: InputEvent) -> void:
	if not human or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		turn_view(event.screen_relative * mouse_calm())
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		click()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		hold(posmod(held + (1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), guns.size()))
	elif event is InputEventKey and event.pressed and not event.echo:
		_key(event.physical_keycode)

## How far the view turns for each dot of the mouse. Less while you aim, as much as the picture is closer.
func mouse_calm() -> float:
	return 0.0022 * run.save.data.settings.mouse * (1 - gun().data.get("zoom", 0.24) * smoothstep(0, 1, aiming))

## However short it is, a click fires once.
func click() -> void:
	click_kept = EARLY
	gun().let_go = true

func _key(key: Key) -> void:
	if key >= KEY_1 and key <= KEY_7:
		hold(key - KEY_1)
		return
	match key:
		KEY_SPACE: controls.jump = true
		KEY_SHIFT: controls.dash = true
		KEY_R: gun().reload()
		KEY_F: run.place_turret(run.in_front(place, facing(), 1.6))
		KEY_G: run.use_power()
		KEY_C: run.order_crew()
		KEY_M:
			run.show_map = not run.show_map
			Sfx.play("chart")
		KEY_X:
			for friend in run.crew:
				friend.follow = not friend.follow
			if run.crew:
				run.say("Crew: following" if run.crew[0].follow else "Crew: holding here")
		KEY_Q:
			if puppet:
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
	controls.aim = ready and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	controls.use = ready and Input.is_physical_key_pressed(KEY_E)
	controls.crouch = ready and Input.is_physical_key_pressed(KEY_CTRL)

func hold(slot: int) -> void:
	if run.carrying:
		run.put_down()
		return
	if slot < guns.size() and slot != held:
		gun().reloading = 0
		held = slot
		Sfx.play("tick")

func gun() -> Gun:
	return pistol if run and run.carrying else guns[held]

func aim_way() -> Vector3:
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))

func facing() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))

func eyes() -> Vector3:
	return position + Vector3.UP * (EYES - 0.62 * low)

func look_at_point(point: Vector3) -> void:
	var way := (point - eyes()).normalized()
	yaw = atan2(-way.x, -way.z)
	pitch = asin(clampf(way.y, -1, 1))

func turn_view(by: Vector2) -> void:
	yaw = wrapf(yaw - by.x, -PI, PI)
	pitch = clampf(pitch - by.y, -1.5, 1.5)

func tick(delta: float) -> void:
	var before := place
	_live(delta)
	var way := (place - before) * Vector3(1, 0, 1) / maxf(delta, 0.001)
	drift = drift.lerp(way.limit_length(14), minf(1, delta * 5))

func _live(delta: float) -> void:
	super.tick(delta)
	if bot:
		bot.play(delta)
	elif human:
		_read_held_keys()
	since_hurt += delta
	# Catching your breath, so that one early mistake does not end a Breach.
	if since_hurt > 6 and health < max_health / 2:
		health = minf(max_health / 2, health + 5 * delta)
	rush = maxf(0, rush - delta)
	beat_wait -= delta
	if human and beat_wait <= 0 and health < max_health * 0.33:
		beat_wait = lerpf(0.42, 0.85, clampf(health / max_health * 3, 0, 1))
		Sfx.play("beat")
	aiming = move_toward(aiming, 1.0 if controls.aim and gun().reloading <= 0 else 0.0, delta * 8)
	_duck(delta)
	dash_wait -= delta
	if kick != Vector2.ZERO:
		var part := kick * minf(1, 18 * delta)
		turn_view(Vector2(-part.x, -part.y) * 0.0175)
		kick -= part
	for each in guns:
		each.tick(delta, run.build)
	pistol.tick(delta, run.build)
	if puppet:
		_play_puppet(delta)
	else:
		_walk(delta)
		_get_out(delta)
		click_kept -= delta
		if (controls.fire or click_kept > 0) and stun <= 0:
			var before := gun().streak
			var rounds := gun().ammo
			kick += gun().pull(run, self, eyes(), aim_way(), run.build, clampf(moved / 9, 0, 1) * (1 - 0.5 * low), aiming) * (1 - 0.25 * low)
			if gun().streak != before:
				run.fx.muzzle(self)
			if gun().ammo < rounds or rounds == 0:
				click_kept = 0
		else:
			gun().let_go = true
	controls.jump = false
	controls.dash = false

## Down in a tenth of a second, and up again as fast, if there is room.
func _duck(delta: float) -> void:
	var sliding := slide.length() > 4.5 and on_floor
	lean = move_toward(lean, 1.0 if sliding else 0.0, delta * 7)
	var bent: bool = (sliding or controls.crouch or not _room_to_stand()) and not puppet
	low = move_toward(low, 1.0 if bent else 0.0, delta * 11)
	tall = lerpf(TALL, CROUCHED, low)

func _room_to_stand() -> bool:
	if low == 0:
		return true
	return _clear(place.x, place.z, place.y, TALL)

func _wish() -> Vector3:
	var ahead := facing()
	var move: Vector2 = controls.move.limit_length(1)
	return ahead * move.y + ahead.cross(Vector3.UP) * move.x

func _walk(delta: float) -> void:
	var build := run.build
	var depth := run.water - place.y
	var quick := SPEED * (1 - (0.35 if not gun().data.has("light") else 0.05) * aiming) * build.of("speed") * (1 + (build.of("adrenal") if rush > 0 else 0.0))
	if depth > 0.4:
		quick *= 1 - clampf(depth / 1.2, 0, 1) * clampf(build.of("water_drag"), 0, 0.8)
	if stun > 0:
		quick *= 0.4
	# Anyone can slide along the ground. Piston Dash adds a second one, also in the air.
	if dash_wait <= 0:
		dashes = 1 + int(build.of("dash"))
	if controls.dash and dashes > 0 and (on_floor or build.of("dash") > 0) and slide.length() < 9:
		dashes -= 1
		dash_wait = 1.0
		slide = (_wish().normalized() if controls.move != Vector2.ZERO else facing()) * SLIDE
		Sfx.play("dash")
	slide *= maxf(0, 1 - (3.6 if on_floor else 2.4) * delta)
	if slide.length() < 1:
		slide = Vector3.ZERO
	var by := (_wish() * quick * (1 - 0.6 * lean) * (1 - 0.3 * maxf(0, low - lean)) + slide + push) * delta
	push *= maxf(0, 1 - 6 * delta)
	if hook != Vector3.INF:
		by = _reel_in(delta) * delta
	if low < 1 and not _clear(place.x, place.z, place.y, tall) and _clear(place.x, place.z, place.y, CROUCHED):
		# You came down where a round wall leans over you. Duck, until there is room again.
		low = maxf(low, 0.1)
	elif not _clear(place.x, place.z, place.y, tall) or run.city.fenced(place.x, place.z, place.y, radius):
		# Should not happen, but nobody should ever be stuck in a wall.
		var beside := _free_beside()
		place = place.move_toward(beside if beside != Vector3.INF else run.city.node_position(run.city.node_at(place)), 3 * delta)
	var pieces := ceili(by.length() / 0.3)
	for i in pieces:
		_slide(by / pieces)

	# You walk on the bottom of deep water, and every jump there is a stroke up.
	var swimming := depth > 1.2
	if on_floor or swimming:
		jumps_left = int(build.of("jumps"))
	jump_kept = EARLY if controls.jump else jump_kept - delta
	if jump_kept > 0 and jumps_left > 0:
		jump_kept = 0
		jumps_left -= 1
		fall_speed = JUMP if on_floor or depth < 1.6 else STROKE
		Sfx.play("swim" if swimming else "jump")
		on_floor = false
	if hook == Vector3.INF:
		fall_speed -= (WATER_GRAVITY if swimming else GRAVITY) * delta
	if swimming and hook == Vector3.INF:
		fall_speed = clampf(fall_speed, -3.0, 5.5)
	var up := place.y + fall_speed * delta
	var ground := _floor(place.x, place.z, place.y)
	if up <= ground or (on_floor and fall_speed <= 0 and up - ground < 0.45):
		up = ground
		if fall_speed < -9:
			Sfx.play("land")
		fall_speed = 0
		on_floor = true
	else:
		on_floor = false
	if not _clear(place.x, place.z, up, tall) and _clear(place.x, place.z, place.y, tall) and not _give_way(up) and fall_speed > 0:
		fall_speed = 0
		up = place.y
	place.y = up
	if on_floor and slide == Vector3.ZERO and stride - stepped > 2.7:
		stepped = stride
		Sfx.play("splash" if depth > 0.1 else "step")
	position = place
	heading = yaw
	rotation.y = yaw

## Along the line of the harpoon. Let go of the aim, and you fly on.
func _reel_in(delta: float) -> Vector3:
	var gap := hook - (place + Vector3.UP * 1.1)
	hook_left -= delta
	hook_still = hook_still + delta if gap.length() > hook_near - 0.03 else 0.0
	hook_near = minf(hook_near, gap.length())
	var way := gap.normalized()
	if gap.length() < 1.3 or hook_still > 0.2 or hook_left <= 0 or not controls.aim:
		hook = Vector3.INF
		slide = way * Vector3(1, 0, 1) * 9
		# A hop at the end, onto the edge above.
		fall_speed = 8.0 if way.y > -0.2 else 2.0
		on_floor = false
		return slide
	on_floor = false
	fall_speed = way.y * REEL
	return way * Vector3(1, 0, 1) * REEL

func _slide(by: Vector3) -> void:
	for step in [by, Vector3(by.x, 0, 0), Vector3(0, 0, by.z)]:
		if _fits(place.x + step.x, place.z + step.z):
			place += step
			stride += step.length()
			return

func _fits(x: float, z: float) -> bool:
	if not _clear(x, z, place.y, tall) or run.city.fenced(x, z, place.y, radius):
		return false
	# What you step up on needs room over it too.
	var ground := _floor(x, z, place.y)
	return ground <= place.y + 0.01 or (_clear(x, z, ground, tall) and not run.city.fenced(x, z, ground, radius))

## Whether nothing solid is where a body of this height would be, on any side of it.
func _clear(x: float, z: float, feet: float, high: float) -> bool:
	for corner in [Vector2(radius, radius), Vector2(-radius, radius), Vector2(radius, -radius), Vector2(-radius, -radius)]:
		if run.city.blocks(x + corner.x, z + corner.y, feet, high):
			return false
	return not run.city.squeezed(x, z, feet, radius, high)

## Where you last stood on a way that leads home, where you have been pushing since, and for how long.
var last_good := Vector3.INF
var pushed_at := Vector3.ZERO
var pushing := 0.0
var hopped := false
var look_again := 0.0

## You can fall into a gap between boxes that nobody can walk or jump out of.
## Whoever pushes and jumps there for four seconds without getting a step further is back where the way was.
func _get_out(delta: float) -> void:
	if not on_floor:
		hopped = true
		return
	if place.distance_to(pushed_at) > 1.2:
		pushed_at = place
		pushing = 0.0
		hopped = false
	if controls.move.length() > 0.5:
		pushing += delta
	look_again -= delta
	if look_again > 0:
		return
	look_again = 0.25
	if run.city.leads_home(place):
		last_good = place
		pushing = 0.0
		hopped = false
	elif pushing > 4 and hopped and last_good != Vector3.INF:
		pushing = 0.0
		if _open_to(last_good):
			return
		place = last_good
		fall_speed = 0.0
		slide = Vector3.ZERO
		position = place
		Sfx.play("land")

## Whether nothing stands between here and there.
func _open_to(there: Vector3) -> bool:
	var many := maxi(1, ceili(place.distance_to(there) / 0.2))
	for i in range(1, many + 1):
		var at := place.lerp(there, i / float(many))
		if not _clear(at.x, at.z, at.y, tall) or run.city.fenced(at.x, at.z, at.y, radius):
			return false
	return true

## The nearest place at the same height where you fit at least crouched, or INF.
func _free_beside() -> Vector3:
	for far: float in [0.2, 0.4, 0.6, 0.9, 1.2]:
		for i in 8:
			var there := place + Vector3.RIGHT.rotated(Vector3.UP, i * PI / 4) * far
			if _clear(there.x, there.z, there.y, CROUCHED) and not run.city.fenced(there.x, there.z, there.y, radius):
				return there
	return Vector3.INF

## A round wall leans over you as you jump, and under you as you fall: it pushes you aside.
func _give_way(up: float) -> bool:
	for far in [0.06, 0.12, 0.2, 0.3]:
		for i in 8:
			var by: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, i * PI / 4) * far
			if _clear(place.x + by.x, place.z + by.z, up, tall) and _clear(place.x + by.x, place.z + by.z, place.y, tall) and not run.city.fenced(place.x + by.x, place.z + by.z, up, radius):
				place += by
				return true
	return false

func _floor(x: float, z: float, feet: float) -> float:
	var highest := run.city.top_under(Vector3(x, feet + City.STEP, z))
	for corner in [Vector2(radius, radius), Vector2(-radius, radius), Vector2(radius, -radius), Vector2(-radius, -radius)]:
		var top := run.city.top_under(Vector3(x + corner.x, feet + City.STEP, z + corner.y))
		if top <= feet + City.STEP:
			highest = maxf(highest, top)
	highest = maxf(highest, run.city.slim_top(x, z, radius, feet))
	var rail := run.city.rail_top(x, z, radius, feet + City.STEP)
	return rail if rail > highest and rail <= feet + City.STEP and _clear(x, z, rail, tall) else highest

func _play_puppet(delta: float) -> void:
	puppet_left -= delta
	puppet_wait -= delta
	if not is_instance_valid(puppet) or not puppet.alive:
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
			run.bolt(puppet, puppet.chest() + aim_way() * (puppet.radius + 0.4), puppet.chest() + aim_way() * 30, puppet.damage * 2.6, 44)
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
	return 0.7 if puppet else (2.6 if run.carrying else 1.25)
