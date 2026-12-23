class_name Run
extends Node3D
## One Breach, from the dock to the escape.

signal said(text: String, colour: Color)
## Something new is yours: chip, gun, deal, power, pet or fusion, and which one.
signal got(kind: String, id: String)
signal finished

## What a rescued prisoner is worth.
const RESCUE := 60
const BOUNTY := 80
const MOST_LEVELS := 14
const MOST_BODIES := 80

var save: Save
var breach: Dictionary
var city: City
var clock := Clock.new()
var rng := RandomNumberGenerator.new()
var build: Build
var fx: Fx
var view: CityView
var eye: Camera3D
var manual := false
var quiet := false

var player: Player
var bodies: Array[Body] = []
var crew: Array[Diver] = []
var allies: Array[Diver] = []
var turrets: Array[Helper] = []
var drones: Array[Helper] = []
var items: Array[Item] = []
var bolts: Array[Dictionary] = []
var puddles: Array[Dictionary] = []
## Bodies that are still lying around.
var fallen: Array[Rig] = []
var husks: Array[Node3D] = []
var boss: Boss

var water := 0.25
var level := 0
var surge := 0.0
var chips: Array = []
var deals: Array = []
var pot := 0
var kills := 0
## Less than one salvage, kept until it adds up.
var loose := 0.0
var joined_at := 0.0
var done := false
var over := false
var won := false
var result := {}
var new_powers: Array = []
var new_bosses: Array = []
var new_pets: Array = []
var ghost_chips: Array = []

var guard_spot := Vector3.ZERO
var guard_left := 0.0
var hack_wait := 3.0
var turret_wait := 0.0
var power_wait := 0.0
var possess_wait := 0.0
var spawn_wait := 9.0
var quiet_left := 0.0
var rival_wait := INF
var stage := 0
var warned := false
var event := "calm"
var event_clock := 0.0
var acid := false
var focus: Node3D
var used_last := false
## The gun you just put down lies at your feet, so taking it back needs a new press.
var wait_for_release := false
var offered_chip: Item
var prisoners: Array[Diver] = []
var paths := {}
var path_budget := 2
var growth := 0.0
var shake := 0.0
## Seconds left in slow motion.
var slow := 0.0
var last_eye := Transform3D.IDENTITY
var gone := 0.0

func setup(from: Save, what: Dictionary) -> void:
	save = from
	breach = what
	rng.seed = hash([what.number, "run"])
	city = City.new(what.number, what.get("halls", []))
	event = what.get("event", "calm")
	fx = Fx.new()
	add_child(fx)
	joined_at = what.get("elapsed", 0.0)
	clock.left -= joined_at
	stage = clock.stage()
	water = clock.water_goal()
	refresh_build()

	player = Player.new()
	player.title = "You"
	player.guns.append(Gun.new(Data.GUNS[save.data.gun]))
	_admit(player, city.dock + Vector3(-0.6, 0, 0))
	player.max_health = build.of("max_health")
	player.health = player.max_health
	player.yaw = -PI / 2
	eye = Camera3D.new()
	eye.fov = save.data.settings.view
	eye.near = 0.05
	add_child(eye)
	fx.eye = eye
	eye.add_child(Night.people_light())

	ghost_chips = save.data.ghost.duplicate()
	save.data.ghost = []
	_place_items()
	_place_people()
	for i in int(build.of("drones")) + (1 if save.data.helper == "drone" else 0):
		_add_drone()
	if DisplayServer.get_name() != "headless":
		view = CityView.new()
		view.build(self)
		add_child(view)
	_remember()
	if event != "calm":
		say("%s. %s" % [Data.EVENTS[event].name, Data.EVENTS[event].about], Color(1, 0.8, 0.3))

func refresh_build() -> void:
	var before := build.of("max_health") if build else 0.0
	build = Build.new(save.data.augmentations, chips, save.data.pets, deals, level, save.data.person)
	if player:
		player.max_health = build.of("max_health")
		player.health = clampf(player.health + maxf(0, player.max_health - before), 1, player.max_health) if player.alive else 0.0
		while drones.size() < int(build.of("drones")) + (1 if save.data.helper == "drone" else 0):
			_add_drone()

func say(text: String, colour := Color.WHITE) -> void:
	said.emit(text, colour)

func scatter(size: float) -> Vector3:
	return Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.5, 0.5), rng.randf_range(-1, 1)) * size

# --- Every moment.

func _process(delta: float) -> void:
	if not manual:
		slow = maxf(0, slow - delta)
		step(minf(delta, 0.05) * (0.35 if slow > 0 else 1.0))

func step(delta: float) -> void:
	if over:
		_after(delta)
		return
	path_budget = 1
	clock.tick(delta)
	_tick_clock(delta)
	_tick_lifts(delta)
	for body in bodies.duplicate():
		if is_instance_valid(body) and body.alive:
			body.tick(delta)
		if over:
			return
	_make_room(delta)
	_tick_bolts(delta)
	_tick_abilities(delta)
	_tick_items(delta)
	_tick_event(delta)
	if over:
		return
	if not quiet:
		_tick_spawns(delta)
	puddles = puddles.filter(func(puddle): return puddle.until > clock.elapsed())
	_grow_divers(delta)
	_tick_fallen(delta)
	_move_things(delta)
	_move_eye(delta)
	fx.step(delta, bolts)

## It is over, but what was falling still falls, and so do you.
func _after(delta: float) -> void:
	_tick_fallen(delta)
	for body in bodies:
		if body != player and body.alive and body.look:
			body.moved = lerpf(body.moved, 0, minf(1, 4 * delta))
			body.show_pose(delta)
	if not player.alive:
		if gone == 0:
			last_eye = eye.transform
		gone += delta
		var ground := maxf(city.top_under(player.place + Vector3.UP * 0.4), player.place.y - 6) + 0.28
		var from := last_eye.origin
		# To the knees, a moment there, and over to the side.
		var knees := smoothstep(0, 1, clampf(gone / 0.35, 0, 1))
		var down := clampf((gone - 0.75) / 0.5, 0, 1)
		down = down * down
		var after := clampf((gone - 1.25) / 0.35, 0, 1)
		eye.position = Vector3(from.x, lerpf(lerpf(from.y, ground + 0.75, knees), ground, down) + 0.07 * sin(after * PI), from.z) + player.facing().cross(Vector3.UP) * 0.35 * down
		var turned := last_eye.basis.get_euler()
		eye.rotation = Vector3(lerpf(turned.x, -0.25, knees) + 0.4 * down + 0.05 * sin(gone * 9) * (1 - down), turned.y, turned.z + 0.12 * sin(gone * 5) * knees * (1 - down) - 1.25 * down)
	fx.step(delta, bolts)

## Nobody stands so close that you see nothing else.
func _make_room(delta: float) -> void:
	for body in bodies:
		if body == player or body is Helper or not body.alive or not body.look:
			continue
		var gap := Vector3(body.place.x - player.place.x, 0, body.place.z - player.place.z)
		var room := body.radius + player.radius + 0.35
		var near := gap.length() < room and absf(body.place.y - player.place.y) < 1.8 and body != player.puppet
		if near and not body.down:
			var way := gap.normalized() if gap.length() > 0.01 else -player.facing()
			var before := body.place
			body.place = city.walk(body.place, way * minf(delta * 6, room - gap.length()))
			if body.place.is_equal_approx(before):
				body.place = city.walk(body.place, way.cross(Vector3.UP) * delta * 4)
		# With no room at all, a friend is better not drawn.
		body.look.visible = not (near and not body.down and gap.length() < 0.75 and body.side() == player.side() and not player.puppet)

func _tick_clock(delta: float) -> void:
	water = move_toward(water, clock.water_goal() + build.of("water_extra") * minf(1, clock.stage()), delta * 0.25)
	if clock.water_warning() and not warned:
		warned = true
		say("The water is about to rise", Color(0.4, 0.8, 1))
		Sfx.play("alarm")
	if clock.stage() != stage:
		stage = clock.stage()
		warned = false
		say(["", "Danger rises. Elites are out", "Hunters are looking for you", "The city wants you dead", "THE GLASS IS BREAKING. GET TO THE SUBMARINE"][stage], Color(1, 0.35, 0.3))
		Sfx.play("alarm")

func _tick_lifts(delta: float) -> void:
	for i in city.lifts.size():
		var lift := city.lifts[i]
		var by := city.tick_lift(i, delta, bodies)
		if by == 0:
			continue
		for body in bodies:
			if body is Helper and not body.drone and city.on_lift(i, body.place - Vector3.UP * by):
				body.place.y = lift.at
		for item in items:
			if city.on_lift(i, item.position - Vector3.UP * by):
				item.position.y = lift.at
		if city.lift_waits(i):
			Sfx.play("lift", player.place if city.on_lift(i, player.place) else city.lift_middle(i))

## How near you are to deep water, from 0 to 1.
func near_water() -> float:
	if water > player.place.y:
		return 1.0
	var near := 0.0
	for pool in city.pools:
		near = maxf(near, 1 - (Vector2(player.place.x, player.place.z).distance_to(pool[0]) - pool[1]) / 14)
	return clampf(near, 0, 1)

## Whether the water is over your eyes. The helmet closes and opens by itself.
func under_water() -> bool:
	return water > view_from().y

func view_from() -> Vector3:
	if player.camera_spot:
		return player.camera_spot.position + Vector3.UP * 4.5
	if player.puppet and is_instance_valid(player.puppet):
		return player.puppet.position + Vector3.UP * player.puppet.tall * 0.92 + player.aim_way() * player.puppet.radius
	return player.eyes()

func _move_eye(delta: float) -> void:
	shake = maxf(0, shake - delta * 2.5)
	var jolt: float = shake * shake * 0.12 * save.data.settings.shake
	eye.position = view_from() + Vector3(0, sin(player.stride * 2.4) * 0.035, 0)
	eye.fov = save.data.settings.view * (1 - 0.24 * smoothstep(0, 1, player.aiming)) + 7 * player.lean
	eye.rotation = Vector3(player.pitch + rng.randf_range(-jolt, jolt), player.yaw + rng.randf_range(-jolt, jolt), 0)
	if not player.puppet and not player.camera_spot:
		eye.rotation.z = -player.controls.move.x * 0.022 - 0.06 * player.lean

func steps_to(node: int, _who: Body) -> PackedInt32Array:
	if paths.has(node):
		return paths[node]
	if path_budget <= 0:
		return PackedInt32Array()
	path_budget -= 1
	if paths.size() > 200:
		paths.erase(paths.keys()[0])
	paths[node] = city.reach_from(node)
	return paths[node]

# --- Who is here.

func _admit(body: Body, place: Vector3) -> void:
	body.run = self
	body.place = place
	body.last_place = place
	body.position = place
	bodies.append(body)
	add_child(body)

func remove(body: Body) -> void:
	bodies.erase(body)
	if body is Helper:
		turrets.erase(body)
		drones.erase(body)
	elif body is Diver:
		allies.erase(body)
		prisoners.erase(body)
	if player.puppet == body:
		release()
	if player.last_hit == body:
		player.last_hit = null
	if boss == body:
		boss = null
	body.alive = false
	for other in bodies:
		if "target" in other and other.target == body:
			other.target = null
	body.queue_free()

func hostile(a: Body, b: Body) -> bool:
	var one := a.side()
	var two := b.side()
	if one == two:
		return false
	return not ((one == "rival" and two == "diver") or (one == "diver" and two == "rival"))

func enemies_near(place: Vector3, reach: float) -> Array:
	var near := bodies.filter(func(b): return b.alive and not b.down and hostile(player, b) and b.position.distance_to(place) < reach)
	near.sort_custom(func(a, b): return a.position.distance_squared_to(place) < b.position.distance_squared_to(place))
	return near

## Whether someone nearby is after you.
func fighting() -> bool:
	return (boss != null and boss.alive) or enemies_near(player.place, 22).any(func(e): return e is not Enemy or e.awake)

func spawn(kind: String, place: Vector3) -> Enemy:
	var enemy := Enemy.new()
	enemy.run = self
	enemy.become(kind, clock.danger() * build.of("danger"))
	if event == "gang_war" and rng.randf() < 0.5:
		enemy.team = "gang"
	if enemy.team == "gang":
		enemy.glow = Color(0.65, 1, 0.15)
	enemy.look = Looks.figure(kind, enemy.glow, enemy.glow, Data.ENEMIES[kind].size)
	enemy.look.mark(enemy.glow)
	enemy.add_child(enemy.look)
	_admit(enemy, place)
	return enemy

func _place_people() -> void:
	for kind in ["chest", "extra", "main"]:
		for spot: Vector3 in city.spots[kind]:
			if spot.distance_to(city.dock) < 24:
				continue
			for i in _crowd(rng.randi_range(1, 2) + (1 if kind == "main" else 0)):
				spawn(_pick_kind(), _near(spot, 4))
	if ghost_chips and not breach.get("daily", ""):
		var ghost := _add_diver("Your ghost", Color(0.6, 0.9, 1), Data.PEOPLE[save.data.person].gun, city.spots.ghost[0], Looks.hero(save.data.look, Color(0.6, 0.9, 1)))
		ghost.team = "hunter"
		ghost.ghost = true
		ghost.chips = ghost_chips
		say("Something that looks like you is here", Color(0.6, 0.9, 1))
	for id in save.data.team.slice(0, int(build.of("crew_slots"))):
		if id in save.data.crew and id not in save.data.hurt:
			var friend := Diver.new()
			friend.crew_id = id
			friend.team = "diver"
			friend.title = Data.CREW[id].name
			friend.glow = Data.CREW[id].glow
			_dress(friend, 0, "shotgun" if id == "breacher" else ("ak47" if id == "tinker" else "glock"))
			# Beside and behind you, never in front of your eyes.
			_admit(friend, city.walk(city.walk(player.place, Vector3(-0.6, 0, 0)), Vector3(0, 0, -1.4 if crew.is_empty() else 1.4)))
			crew.append(friend)
	for temper in breach.get("rivals", []):
		add_rival(temper, 0.0)
	if joined_at == 0:
		rival_wait = rng.randf_range(80, 230)

func _dress(diver: Diver, at_level: int, gun_id: String, look: Rig = null) -> void:
	diver.run = self
	diver.setup(at_level, gun_id)
	diver.look = look if look else Looks.figure("diver", diver.glow, diver.glow, 1.0)
	diver.look.mark(diver.glow)
	diver.look.hold(Models.make(gun_id, diver.glow, diver.glow, true))
	diver.add_child(diver.look)

func _add_diver(title: String, glow: Color, gun_id: String, place: Vector3, look: Rig = null) -> Diver:
	var diver := Diver.new()
	diver.title = title
	diver.glow = glow
	_dress(diver, _level_since(0), gun_id, look)
	_admit(diver, place)
	return diver

## Someone nobody knows, in a suit that you do know.
func add_rival(temper: String, arrived: float) -> Diver:
	var spots: Array = city.spots.rival
	var guns: Array = Data.INVADERS[temper].guns
	var glow := Data.INVADER_GLOW
	var rival := _add_diver("INVADER", glow, guns[rng.randi() % guns.size()], spots[rng.randi() % spots.size()], Looks.figure("raider", glow, glow, 1.0))
	rival.temper = temper
	rival.team = "rival"
	rival.joined_at = arrived
	rival.level = _level_since(arrived)
	rival.chips = [Data.CHIPS.keys()[rng.randi() % Data.CHIPS.size()]]
	return rival

## How strong a diver has become by now, if they arrived at that time.
func _level_since(arrived: float) -> int:
	return mini(MOST_LEVELS, int((clock.elapsed() - arrived) / 62.0 * Bargain.catch_up(arrived)))

func _grow_divers(delta: float) -> void:
	growth += delta
	if growth < 5:
		return
	growth = 0
	for body in bodies:
		if body is Diver:
			var now: int = level if body.crew_id else _level_since(body.joined_at)
			if now > body.level:
				body.level = now
				body.build = Build.new([], [], [], [], now)
				body.max_health += Build.HEALTH_PER_LEVEL
				body.heal(Build.HEALTH_PER_LEVEL)

func _near(spot: Vector3, size: float) -> Vector3:
	var place := spot
	for i in 8:
		place = city.walk(place, Vector3(rng.randf_range(-size, size), 0, rng.randf_range(-size, size)) / 8)
	return place

# --- Enemies arriving.

## How many come where this many would, if each were as strong as a hall can take.
func _crowd(size: int) -> int:
	return int(size * Data.CROWD + rng.randf())

func _pick_kind() -> String:
	var roll := rng.randf()
	var danger := clock.danger()
	if danger > 1.7 and roll < 0.03 + 0.025 * danger:
		return "enforcer"
	if roll < 0.5:
		return "scrapper"
	return "gunner" if roll < 0.8 else "skimmer"

func _tick_spawns(delta: float) -> void:
	quiet_left -= delta
	spawn_wait -= delta * (0.35 if quiet_left > 0 else 1.0)
	if spawn_wait <= 0:
		var danger := clock.danger() * build.of("danger")
		spawn_wait = rng.randf_range(20, 28) / (0.6 + 0.4 * danger) * (0.55 if clock.broken() or done else 1.0)
		call_group_in(int(3 + 1.8 * danger), clock.stage() >= 2 or done)
	rival_wait -= delta
	if rival_wait <= 0:
		rival_wait = INF
		var count := rng.randi_range(1, 3)
		for i in count:
			add_rival(Data.INVADERS.keys()[rng.randi() % Data.INVADERS.size()], clock.elapsed())
		say("INVASION: %s" % ("a diver docked in your Breach" if count == 1 else "%d divers docked in your Breach" % count), Data.INVADER_GLOW)
		Sfx.play("alarm")

func call_group_in(size: int, hunting: bool, around := Vector3.ZERO) -> void:
	var middle := around if around != Vector3.ZERO else player.place
	var alive := bodies.filter(func(b): return b is Enemy).size()
	var spot := Vector3.ZERO
	for i in 60:
		var node := rng.randi() % city.count()
		var place := city.node_position(node)
		var gap := place.distance_to(middle)
		if gap > 14 and gap < 40 and city.home[node] > 6 and place.y > -0.1 and not city.sees(place + Vector3.UP * 1.5, player.eyes()):
			spot = place
			break
	if spot == Vector3.ZERO:
		return
	for i in mini(_crowd(size), MOST_BODIES - alive):
		var enemy := spawn(_pick_kind(), _near(spot, 5))
		enemy.hunting = hunting
		enemy.awake = hunting

## Where someone is, for finding a path. The player moves so fast that their spot is only refreshed now and then.
func goal_node(place: Vector3) -> int:
	if place != player.place:
		return city.node_at(place)
	if clock.left < player_node_until - 0.3 or player_node < 0:
		player_node = city.node_at(place)
		player_node_until = clock.left
	return player_node

var player_node := -1
var player_node_until := 0.0

# --- Hitting things.

func bullet(who: Body, from: Vector3, way: Vector3, gun: Gun, with: Build) -> void:
	var left: float = gun.data.range
	var bounces := int(with.of("bounce")) + (2 if gun.quirk() == "bounce" else 0)
	var damage: float = gun.data.damage * with.of("damage")
	while true:
		var wall := city.ray(from, way, left)
		var struck := []
		for body in bodies:
			if body == who or not body.alive or body.down or body.side() == who.side() or (who is not Player and not hostile(who, body)):
				continue
			var hit := _through(body, from, way, wall.distance)
			if hit.x >= 0:
				struck.append([hit.x, body, hit.y > 0])
		struck.sort_custom(func(a, b): return a[0] < b[0])
		if gun.quirk() != "pierce":
			struck = struck.slice(0, 1)
		var end: Vector3 = from + way * wall.distance
		for hit in struck:
			var body: Body = hit[1]
			var at: Vector3 = from + way * hit[0]
			end = at if gun.quirk() != "pierce" else end
			_bullet_hit(who, body, at, damage, hit[2], gun, with)
		fx.tracer(from + way * 0.6 - Vector3.UP * 0.12, end, Color(1, 0.9, 0.6) if who is Player else who.glow, 0.06, 0.035 if gun.data.pellets == 1 else 0.012)
		if struck or wall.normal == Vector3.ZERO:
			return
		fx.burst(end, Color(0.8, 0.75, 0.6), 2)
		if gun.quirk() == "turretlet" and rng.randf() < 0.12:
			_add_turretlet(end)
		if bounces <= 0:
			return
		bounces -= 1
		left -= wall.distance
		from = end + wall.normal * 0.05
		way = way.bounce(wall.normal)

## Where a line enters a body: x is the distance or -1, y is 1 for the head.
func _through(body: Body, from: Vector3, way: Vector3, most: float) -> Vector2:
	var gap := Vector2(from.x - body.position.x, from.z - body.position.z)
	var flat := Vector2(way.x, way.z)
	var a := flat.length_squared()
	if a < 0.0001:
		return Vector2(-1, 0)
	var b := gap.dot(flat)
	var c := gap.length_squared() - body.radius * body.radius
	var inside := b * b - a * c
	if inside < 0:
		return Vector2(-1, 0)
	var distance := maxf(0, (-b - sqrt(inside)) / a)
	if distance > most or (-b + sqrt(inside)) < 0:
		return Vector2(-1, 0)
	var height := from.y + way.y * (distance + body.radius * 0.6) - body.position.y
	if height < -0.1 or height > body.tall * 1.06:
		return Vector2(-1, 0)
	return Vector2(distance, 1 if height > body.tall * 0.78 else 0)

func _bullet_hit(who: Body, body: Body, at: Vector3, damage: float, head: bool, gun: Gun, with: Build) -> void:
	var amount := damage * (with.of("headshot") if head else 1.0) * (with.of("backdoor") if body.hacked > 0 else 1.0)
	fx.burst(at, body.glow, 5 if head else 3)
	if who is Player:
		who.last_hit = body
	body.blow = "head" if head and gun.data.pellets < 4 else ("heavy" if gun.data.pellets > 3 or gun.data.damage > 40 else "")
	body.hurt(amount, who, head)
	match gun.quirk():
		"hack":
			if body.alive and rng.randf() < 0.22:
				turn(body, 6)
		"chain":
			for other in enemies_near(at, 8).slice(0, 2):
				if other != body:
					fx.tracer(at, other.chest(), Color(0.5, 0.9, 1))
					other.hurt(amount * 0.6, who)
					break
		"turretlet":
			if rng.randf() < 0.12:
				_add_turretlet(at)
		"explode":
			if not body.alive:
				blast(body.place, 4, damage * 4, who)
	if with.of("live_wire") > 0 and body.wet():
		shock(body, 4, who, 0)

func bolt(who: Body, from: Vector3, toward: Vector3, damage: float, fast: float) -> void:
	bolts.append({at = from, way = (toward - from).normalized() * fast, damage = damage, who = who, side = who.side(), glow = who.glow, left = 4.0})

func _tick_bolts(delta: float) -> void:
	var still: Array[Dictionary] = []
	for shot in bolts:
		shot.left -= delta
		var to: Vector3 = shot.at + shot.way * delta
		if shot.left <= 0 or to.y > 60:
			continue
		if not city.sees(shot.at, to):
			fx.burst(shot.at, shot.glow, 3)
			continue
		var from: Body = shot.who if is_instance_valid(shot.who) else null
		var struck := false
		for body in bodies:
			if absf(body.position.x - to.x) > body.radius + 0.6 or absf(body.position.z - to.z) > body.radius + 0.6:
				continue
			if not body.alive or body.down or body == from or body.side() == shot.side:
				continue
			if (body.side() == "rival" and shot.side == "diver") or (body.side() == "diver" and shot.side == "rival"):
				continue
			if to.y > body.position.y - 0.1 and to.y < body.position.y + body.tall + 0.1:
				body.hurt(shot.damage, from)
				if body != player:
					fx.burst(to, shot.glow, 4)
				struck = true
				break
		if not struck:
			shot.at = to
			still.append(shot)
	bolts = still

func blast(place: Vector3, size: float, damage: float, who: Body) -> void:
	fx.ring(place, size, Color(1, 0.6, 0.25), 0.35)
	fx.burst(place + Vector3.UP, Color(1, 0.6, 0.25), 26)
	Sfx.play("boom", place)
	shake = maxf(shake, clampf(1.6 - place.distance_to(player.place) / 22, 0, 1.2))
	for body in bodies.duplicate():
		if not body.alive or body == who or (who and (body.side() == who.side() or not hostile(who, body))):
			continue
		var gap: float = body.place.distance_to(place)
		if gap < size + body.radius and absf(body.place.y - place.y) < 4:
			body.push = ((body.place - place) * Vector3(1, 0, 1)).normalized() * 11
			body.blow = "blast"
			body.hurt(damage * (1 - 0.5 * gap / (size + body.radius)), who)

## Electricity. In water it reaches everyone standing close, whoever they are.
func shock(target: Body, damage: float, who: Body, jumps: int) -> void:
	var ours := who != null and who.side() == "diver"
	var power := damage * (build.of("hack_damage") if ours else 1.0)
	var hit := [target]
	var at := target
	if target.wet():
		for other in bodies:
			if other != target and other != who and other.alive and other.wet() and other.position.distance_to(target.position) < 6:
				hit.append(other)
		if who == player and player.wet() and player.position.distance_to(target.position) < 6:
			player.hurt(power * 0.35, null)
		fx.ring(Vector3(target.place.x, water, target.place.z), 6, Color(0.5, 0.9, 1), 0.3)
	for i in jumps:
		for other in enemies_near(at.position, 9) if ours else []:
			if other not in hit:
				fx.tracer(at.chest(), other.chest(), Color(0.5, 0.9, 1))
				hit.append(other)
				at = other
				break
	Sfx.play("zap", target.position, 0.7)
	for body in hit:
		if not is_instance_valid(body) or not body.alive:
			continue
		var friend: bool = who != null and body.side() == who.side()
		if friend and body != target:
			continue
		body.stun = maxf(body.stun, 0.3 if body == player else 0.9)
		body.hacked = 4
		fx.burst(body.chest(), Color(0.5, 0.9, 1), 6)
		body.blow = "shock"
		body.hurt(power, who)

func turn(body: Body, seconds: float) -> void:
	if body is Enemy and body is not Boss and body.alive:
		body.turned = seconds
		body.hacked = seconds
		body.awake = true
		body.target = null
		body.think = 0
		fx.burst(body.chest(), Color(0.4, 1, 0.6), 10)

func blind_divers(place: Vector3, reach: float, seconds: float) -> void:
	fx.ring(place, reach, Color(0.8, 0.4, 1), 0.4)
	for body in bodies:
		if body.side() in ["diver", "rival"] and body.position.distance_to(place) < reach and city.sees(place + Vector3.UP * 3, body.chest()):
			body.blind = seconds
	Sfx.play("static", place)

func in_puddle(place: Vector3) -> bool:
	for puddle in puddles:
		if place.distance_to(puddle.at) < 2.2:
			return true
	return false

func on_hurt(body: Body, from: Body, amount: float, head: bool) -> void:
	if body == player:
		Sfx.play("hurt")
		shake = maxf(shake, clampf(amount / 30, 0.15, 0.8))
	elif from and from == player:
		fx.number(body.position + Vector3.UP * body.tall, amount, head)
		Sfx.play("head" if head else "hit", null, 0.5)

func provoke(rival: Diver) -> void:
	if rival.team == "hunter":
		return
	allies.erase(rival)
	rival.team = "hunter"
	if rival.temper:
		rival.title = "INVADER"
		rival.glow = Data.INVADER_GLOW
		rival.look.mark(rival.glow)
	rival.target = player
	save.data.reputation = clampi(save.data.reputation - 1, -10, 10)
	say("%s is now hunting you" % rival.title, Color(1, 0.3, 0.3))

func on_fall(body: Body, from: Body) -> void:
	fx.burst(body.position + Vector3.UP * body.tall * 0.5, body.glow, 18)
	Sfx.play("fall", body.position, 0.6)
	if body == player:
		die()
		return
	var ours := from == null or from.side() == "diver"
	if body is Diver:
		if body in allies or body in prisoners:
			say("%s is dead" % body.title, Color(1, 0.4, 0.4))
		else:
			if ours:
				gain_salvage(20 + 3 * body.level)
				gain_surge(30)
			for id in body.chips:
				drop("chip", id, _near(body.place, 1.5))
			if body.ghost:
				say("You took back what was yours", Color(0.6, 0.9, 1))
	elif body is Enemy:
		_enemy_fell(body, ours)
	_leave_body(body, from)
	remove(body)

func _leave_body(body: Body, from: Body) -> void:
	if body.look == null:
		return
	var rig := body.look
	var stood := body.transform * rig.transform
	body.remove_child(rig)
	body.look = null
	add_child(rig)
	rig.transform = stood
	var way := body.push if from == null or body.push.length() > 2 else body.position - from.position
	rig.fall = Fall.new(rig, Fall.pick(rig.kind, body.blow), way, body.health < -body.max_health * 0.35)
	rig.set_meta("glow", body.glow)
	fallen.append(rig)
	if fallen.size() > 16:
		_bury(fallen[0])

func _bury(rig: Rig) -> void:
	rig.fall.clear()
	fallen.erase(rig)
	rig.queue_free()

func _tick_fallen(delta: float) -> void:
	for rig in fallen.duplicate():
		if not rig.fall.step(delta, city, water):
			_bury(rig)
			continue
		var fall: Fall = rig.fall
		var glow: Color = rig.get_meta("glow")
		var size: float = rig.scale.x
		var middle: Vector3 = rig.transform * (rig.joints.hips.position + Vector3.UP * 0.35)
		# Air and light leave the body.
		if fall.since < 1.5 and rng.randf() < delta * 40:
			fx.puff(middle, Color(0.75, 0.95, 1).lerp(glow, rng.randf() * 0.6), size)
		for what in fall.news:
			match what:
				"spark": fx.burst(middle + scatter(0.4 * size), Color(0.5, 0.9, 1) if fall.how == "shock" else glow, 1)
				"knees", "land":
					fx.dust(rig.position, size)
					Sfx.play("land", rig.position, 0.5)
				"slam":
					fx.burst(middle, glow, 10)
					Sfx.play("land", rig.position, 0.9)
				"pop":
					var at := middle + scatter(0.55 * size)
					fx.burst(at, Color(1, 0.75, 0.35), 12)
					fx.burst(at, glow, 10)
					Sfx.play("boom", at, 0.35)
					if fall.how == "boss":
						fx.rays(middle, glow, 5, 3.0 * size)
						shake = maxf(shake, 0.45)
				"end":
					fx.ring(rig.position, 5 * size, glow, 0.7)
					fx.ring(rig.position, 3 * size, Color(1, 0.8, 0.4), 0.45)
					fx.burst(rig.position + Vector3.UP * 0.5, glow, 60)
					fx.dust(rig.position, size * 2)
					Sfx.play("boom", rig.position)
					shake = 1.2
		fall.news.clear()

func _enemy_fell(enemy: Enemy, ours: bool) -> void:
	if ours:
		kills += 1
		fx.kill = 0.25
		Sfx.play("kill")
		gain_surge(enemy.worth)
		gain_salvage(enemy.salvage)
		player.rush = 3
		# Staying close is dangerous, so it pays.
		player.heal((9 if enemy.position.distance_to(player.position) < 9 else 3) / Data.CROWD)
		for turret in turrets:
			turret.heal(build.of("scrap_feed"))
		if build.of("puddles") > 0:
			puddles.append({at = enemy.place, until = clock.elapsed() + 14})
		if build.of("contagion") > 0 and enemy.hacked > 0:
			for other in enemies_near(enemy.position, 9).slice(0, 1):
				if other != enemy and other.hacked <= 0:
					cast_hack(other)
		if rng.randf() < 0.13 / Data.CROWD:
			drop("health", "", enemy.place)
	if enemy is Boss:
		slow = 1.8
		_boss_fell(enemy)
	elif enemy.kind == "enforcer" and rng.randf() < 1 / Data.CROWD:
		drop("chip", _new_chip(), enemy.place)

# --- Growing stronger.

func surge_needed() -> float:
	return 26.0 + 15.0 * level

func gain_surge(amount: float) -> void:
	if level >= MOST_LEVELS:
		return
	surge += amount * build.of("surge") * Bargain.catch_up(joined_at)
	while surge >= surge_needed() and level < MOST_LEVELS:
		surge -= surge_needed()
		level += 1
		refresh_build()
		player.heal(12)
		say("Surge %d. You hit harder" % level, Color(1, 0.9, 0.4))
		Sfx.play("level")

func gain_salvage(amount: float) -> void:
	loose += (amount * build.of("salvage") * (1.15 if crew.any(func(c): return c.crew_id == "magpie" and not c.down) else 1.0))
	pot += int(loose)
	loose -= int(loose)

func _new_chip() -> String:
	var free := Data.CHIPS.keys().filter(func(id): return id not in chips and not items.any(func(i): return i.kind == "chip" and i.id == id))
	if free.is_empty():
		free = Data.CHIPS.keys()
	return free[rng.randi() % free.size()]

func take_chip(id: String) -> bool:
	if chips.size() >= int(build.of("chip_slots")):
		return false
	chips.append(id)
	_chips_changed(id)
	return true

func swap_chip(slot: int, id: String) -> void:
	if slot < 0 or slot >= chips.size():
		return
	chips[slot] = id
	_chips_changed(id)

func _chips_changed(id: String) -> void:
	refresh_build()
	_fit_guns()
	_remember()
	got.emit("chip", id)
	Sfx.play("chip")

func _remember() -> void:
	save.begin_breach(chips)
	save.store()

func accept_deal(id: String) -> void:
	deals.append(id)
	refresh_build()
	got.emit("deal", id)
	Sfx.play("deal")

# --- Hacks, helpers and other abilities.

func _tick_abilities(delta: float) -> void:
	turret_wait -= delta
	power_wait -= delta
	possess_wait -= delta
	hack_wait -= delta * maxf(0.2, build.of("hack_rate"))
	if hack_wait <= 0:
		hack_wait = 0.4
		var hits := 0
		for other in enemies_near(player.position, 26):
			if hits >= int(build.of("hack_count")):
				break
			if other is Enemy and other.awake and other.turned <= 0 and city.sees(player.eyes(), other.chest()) and not (other is Boss and save.data.hack == "turncoat"):
				cast_hack(other)
				hits += 1
		if hits > 0:
			hack_wait = Data.HACKS[save.data.hack].cooldown

func cast_hack(other: Body) -> void:
	fx.tracer(player.eyes() + Vector3(0, -0.3, 0), other.chest(), Color(0.4, 1, 0.7))
	match save.data.hack:
		"shock":
			shock(other, 26 + 4 * level, player, int(build.of("shock_jumps")))
		"blind":
			for each in enemies_near(other.position, 7):
				each.blind = 6
				each.hacked = 6
			fx.ring(other.position, 7, Color(0.8, 0.5, 1), 0.4)
		"turncoat":
			turn(other, 9)
	Sfx.play("hack")

func place_turret(place: Vector3, extra := false) -> bool:
	if not extra and (save.data.helper != "turret" or turret_wait > 0):
		return false
	if not extra and turrets.filter(func(t): return not t.tiny).size() >= int(build.of("turrets")):
		remove(turrets.filter(func(t): return not t.tiny)[0])
	var turret := Helper.new()
	turret.title = "Turret"
	turret.max_health = 140 * build.of("turret_health")
	turret.life = 45 if not extra else 25
	turret.tall = 1.1
	turret.glow = Color(1, 0.85, 0.35)
	_add_helper(turret, Vector3(place.x, city.top_under(place + Vector3.UP * 0.4), place.z), "turret", 1.0)
	turrets.append(turret)
	if not extra:
		turret_wait = 14
	Sfx.play("place", place)
	return true

func _add_helper(helper: Helper, place: Vector3, shape: String, size: float) -> void:
	helper.team = "diver"
	helper.health = helper.max_health
	helper.look = Looks.figure(shape, helper.glow, helper.glow, size)
	helper.add_child(helper.look)
	_admit(helper, place)

func _add_turretlet(at: Vector3) -> void:
	if turrets.filter(func(t): return t.tiny).size() >= 4:
		return
	var turret := Helper.new()
	turret.tiny = true
	turret.life = 6
	turret.max_health = 20
	turret.tall = 0.5
	turret.glow = Color(1, 0.6, 0.2)
	_add_helper(turret, Vector3(at.x, city.top_under(at + Vector3.UP * 0.3), at.z), "turret", 0.45)
	turrets.append(turret)

func _add_drone(life := INF) -> void:
	var drone := Helper.new()
	drone.drone = true
	drone.life = life
	drone.max_health = 60
	drone.tall = 0.5
	drone.radius = 0.25
	drone.angle = drones.size() * 2.1
	drone.glow = Color(0.4, 1, 0.8)
	_add_helper(drone, player.place + Vector3.UP * 2, "drone", 1.0)
	drones.append(drone)

func lure(place: Vector3, seconds: float) -> void:
	var decoy := Helper.new()
	decoy.decoy = true
	decoy.life = seconds
	decoy.max_health = 260 + 40 * level
	decoy.tall = 0.9
	decoy.glow = Color(1, 0.4, 0.8)
	_add_helper(decoy, Vector3(place.x, city.top_under(place + Vector3.UP), place.z), "drone", 1.6)
	fx.ring(decoy.place, 18, decoy.glow, 0.8)
	Sfx.play("siren", place)

func order_crew() -> void:
	for friend in crew:
		friend.order()

func revive(friend: Diver) -> void:
	if friend.down:
		friend.down = false
		friend.health = friend.max_health * 0.5
		say("%s is back up" % friend.title, friend.glow)

func use_power() -> void:
	var id: String = save.data.power
	if id == "" or power_wait > 0:
		return
	power_wait = Data.POWERS[id].cooldown
	match id:
		"arc":
			fx.ring(player.place, 12, Color(0.4, 0.8, 1), 0.4)
			for other in enemies_near(player.place, 12):
				if is_instance_valid(other) and other.alive:
					shock(other, 45 + 6 * level, player, 0)
		"swarm":
			for i in 3:
				_add_drone(14)
		"quake":
			blast(player.place, 9, 70 + 9 * level, player)
		"blink":
			for i in range(12, 1, -1):
				var spot := player.place + player.facing() * i
				var top := city.top_under(spot + Vector3.UP * City.STEP)
				var before := player.place
				player.place = Vector3(spot.x, top, spot.z)
				if absf(top - before.y) < 1.5 and player._fits(spot.x, spot.z):
					fx.burst(before + Vector3.UP, Color(0.35, 1, 0.6), 16)
					break
				player.place = before
	Sfx.play("power")

func possess(body: Body) -> void:
	if possess_wait > 0 or player.puppet or player.camera_spot or not body.alive or body is not Enemy:
		return
	if body is Boss and body.health > body.max_health * 0.5:
		say("Too strong. Hurt it to half first", Color(1, 0.6, 0.4))
		return
	player.puppet = body
	body.puppet_of = player
	body.hacked = 20
	player.puppet_left = 4.0 if body is Boss else build.of("possess")
	Sfx.play("hack")
	say("You are %s" % body.title, Color(0.4, 1, 0.6))

func release() -> void:
	if player.puppet and is_instance_valid(player.puppet):
		player.puppet.puppet_of = null
		player.puppet.stun = 3
		player.puppet.think = 0
	player.puppet = null
	player.camera_spot = null
	possess_wait = 16.0 / maxf(0.2, build.of("hack_rate"))

## What the player is looking at, for possession.
func aimed_enemy() -> Body:
	var best: Body = null
	var nearest := 0.94
	for other in enemies_near(player.position, 45):
		var fit := player.aim_way().dot((other.chest() - player.eyes()).normalized())
		if fit > nearest and other is Enemy and city.sees(player.eyes(), other.chest()):
			nearest = fit
			best = other
	return best

# --- Things in the city.

func add_item(kind: String, id: String, label: String, place: Vector3, hold: float) -> Item:
	var item := Item.new()
	item.kind = kind
	item.id = id
	item.label = label
	item.hold = hold
	item.position = place
	# An animal needs as much room as an idol.
	var model: String = "idol" if kind == "creature" else Looks.MODELS.get(kind, kind)
	if Things.SIZE.has(model):
		var there := city.tuck(model, place)
		item.position = there[0]
		item.rotation.y = there[1] * PI / 2
	item.look = Looks.item(kind, id)
	item.add_child(item.look)
	items.append(item)
	add_child(item)
	return item

func drop(kind: String, id: String, place: Vector3) -> Item:
	var label := ""
	match kind:
		"chip": label = "%s: %s" % [Data.CHIPS[id].name, Data.CHIPS[id].about]
		"gun": label = "Take %s" % Data.GUNS[id].name
	return add_item(kind, id, label, place, 0.25)

func _place_items() -> void:
	var spots := city.spots
	var passed := joined_at / Clock.LENGTH
	match breach.objective:
		"reactor":
			for i in [1, 2]:
				add_item("valve", "", "Shut the cooling valve", spots.main[i], 5).goal = true
			add_item("reactor", "", "Plant the charge", spots.main[0], 4).goal = true
		"data":
			for spot in spots.main:
				add_item("terminal", "", "Steal the data", spot, 7).goal = true
		"hunt":
			for spot in spots.main:
				add_item("seal", "", "Break the seal", spot, 5).goal = true
	if passed > 0.4:
		remove_item(items[1])
	var extras := Data.EXTRAS.keys()
	for i in mini(3, spots.extra.size()):
		var id: String = extras.pop_at(rng.randi() % extras.size())
		var extra := add_item(id, "", Data.EXTRAS[id].name, spots.extra[i], {vault = 6.0, bomb = 5.0, prisoner = 3.0, relay = 4.0}[id])
		extra.clock = 70
	var chests: Array = spots.chest.duplicate()
	chests.sort_custom(func(a, b): return a.distance_to(city.dock) < b.distance_to(city.dock))
	for i in ceili(chests.size() * (1 - passed)):
		if i % 4 == 0:
			add_item("crate", "", "Open the weapon chest", chests[i], 1.0)
		else:
			add_item("chest", "", "Open", chests[i], 1.0)
	add_item("bench", "", "Join your two guns", spots.bench[0], 2.5)
	for spot in spots.idol:
		var deal: String = Data.DEALS.keys()[rng.randi() % Data.DEALS.size()]
		add_item("idol", deal, "%s: %s" % [Data.DEALS[deal].name, Data.DEALS[deal].about], spot, 1.5)
	var missing := Data.PETS.keys().filter(func(id): return id not in save.data.pets)
	if missing:
		var pet: String = missing[rng.randi() % missing.size()]
		add_item("creature", pet, "Catch the %s" % Data.PETS[pet].name, spots.creature[0], 2)
	for spot in spots.camera:
		add_item("camera", "", "Look through the camera", spot, 0.5)
	for i in city.lifts.size():
		for level in city.lifts[i].calls.size():
			add_item("lift", "%d %d" % [i, level], "Call the lift", city.lifts[i].calls[level], 0.1)
		add_item("lift", str(i), "Ride the lift", city.lift_middle(i), 0.1)
	add_item("dock", "", "Leave in the submarine", city.dock + Vector3(-2.2, 0, 0), 1.5).active = false

func remove_item(item: Item) -> void:
	item.done = true
	items.erase(item)
	if focus == item:
		focus = null
	if offered_chip == item:
		offered_chip = null
	item.queue_free()

func can_leave() -> bool:
	return done or clock.broken()

func usable(item: Item) -> bool:
	if item.done:
		return false
	match item.kind:
		"dock": return can_leave()
		"reactor": return goals_left() == 1
		"lift":
			var which := int(item.id.get_slice(" ", 0))
			return city.lift_waits(which) and (not " " in item.id or absf(city.lifts[which].at - item.position.y) > 1)
		"bench": return player.guns.size() >= 2 and not player.guns[0].data.has("about") and not player.guns[1].data.has("about")
	return true

func _tick_items(delta: float) -> void:
	focus = null
	var nearest := 2.9
	for item in items.duplicate():
		item.marked = maxf(0, item.marked - delta)
		var gap: float = item.position.distance_to(player.place)
		if item.kind == "health" and gap < 1.8 and player.health < player.max_health:
			player.heal(18)
			Sfx.play("pickup")
			remove_item(item)
			continue
		if item.kind == "bomb" and (item.active or gap < 26):
			if not item.active:
				item.active = true
				say("A bomb is ticking nearby", Color(1, 0.6, 0.3))
			item.clock -= delta
			if item.clock <= 0:
				var at: Vector3 = item.position
				remove_item(item)
				blast(at, 13, 85, null)
				continue
		# Leaving comes first, and a chip there is no room for comes last.
		if item.kind == "dock":
			gap -= 1.6
		elif item.kind == "chip" and chips.size() >= int(build.of("chip_slots")):
			gap += 0.8
		if item.kind != "health" and gap < nearest and usable(item):
			nearest = gap
			focus = item
	for body in bodies:
		if body is Diver and body.position.distance_to(player.position) < minf(nearest, 2.9) + 0.6:
			if body.down or (body.team == "rival"):
				focus = body
				nearest = body.position.distance_to(player.position)
	offered_chip = focus if focus is Item and focus.kind == "chip" and chips.size() >= int(build.of("chip_slots")) else null
	var pressed: bool = player.controls.use and not used_last
	used_last = player.controls.use
	if not player.controls.use:
		wait_for_release = false
	elif wait_for_release:
		pass
	elif player.puppet or player.camera_spot:
		pass
	elif focus is Item:
		work(focus, player, delta)
	elif focus is Diver and focus.down:
		focus.bleed += delta
		if focus.bleed > 2:
			focus.bleed = 0
			revive(focus)
	elif focus is Diver and pressed:
		talk(focus)
	if guard_left > 0:
		_tick_guard(delta)

## Loose things turn slowly, so that they catch the eye.
func _move_things(delta: float) -> void:
	for item in items:
		if item.kind in ["chip", "gun", "health", "creature", "dock"]:
			item.look.rotation.y += delta * 1.8
			item.look.position.y = 0.1 + 0.08 * sin(clock.left * 3 + item.position.x)
			item.look.visible = item.kind != "dock" or can_leave()

## What is left of something after it was used.
func _leave_husk(item: Item) -> void:
	var look := item.look
	var stood := item.transform * look.transform
	item.remove_child(look)
	add_child(look)
	look.transform = stood
	if item.kind == "prisoner":
		look.get_child(1).queue_free()
	Looks.spend(look)
	husks.append(look)

func _tick_guard(delta: float) -> void:
	var held := bodies.any(func(b): return (b is Player or b is Diver) and not b.down and b.place.distance_to(guard_spot) < 20)
	if held:
		guard_left -= delta
	if not quiet and int(guard_left / 11) != int((guard_left + delta) / 11):
		call_group_in(int(3 + clock.danger()), true, guard_spot)
	if guard_left <= 0:
		blast(guard_spot, 10, 60, player)
		guard_spot = Vector3.ZERO
		wake_boss()

func work(item: Item, who: Body, delta: float) -> void:
	if item.done or not usable(item) and who == player:
		return
	if item == offered_chip and who == player:
		return
	item.worked += delta
	if item.worked >= item.hold:
		_finish_item(item, who)

func _finish_item(item: Item, who: Body) -> void:
	var mine := who.side() == "diver"
	var at: Vector3 = item.position
	Sfx.play("pickup", at)
	match item.kind:
		"chip":
			if not take_chip(item.id):
				item.worked = 0
				return
			_clear_choice(item)
		"gun":
			_take_gun(item.id)
			wait_for_release = true
		"chest":
			if mine:
				_open_chest(item)
		"crate":
			if mine:
				_open_crate(item)
		"vault":
			if mine:
				for i in 3:
					var chip := drop("chip", _new_chip(), _near(at + Vector3(i - 1, 0, 0.6), 0.6))
					chip.set_meta("choice", at)
				say("Take one", Color(0.5, 1, 0.9))
			call_group_in(int(6 + 2 * clock.danger()), true, at)
		"bomb":
			if mine:
				gain_salvage(40)
				gain_surge(35)
		"relay":
			quiet_left = 75
			say("Alarms are down for a while", Color(0.6, 1, 0.6))
			gain_surge(30)
		"prisoner":
			_free_prisoner(at)
		"idol":
			if mine:
				accept_deal(item.id)
		"bench":
			var ids := [_gun_id(player.guns[0]), _gun_id(player.guns[1])]
			ids.sort()
			var pair := "+".join(ids)
			var fused := Data.fuse(ids[0], ids[1])
			player.guns.remove_at(1)
			player.guns[0] = Gun.new(fused)
			player.held = 0
			got.emit("fusion", pair)
		"creature":
			if mine:
				new_pets.append(item.id)
				got.emit("pet", item.id)
		"camera":
			item.worked = 0
			if possess_wait <= 0:
				player.camera_spot = item
				player.puppet_left = 9
			return
		"lift":
			item.worked = 0
			var which := int(item.id.get_slice(" ", 0))
			var lift := city.lifts[which]
			# Those who ride go one floor up, and from the top back down.
			city.send_lift(which, int(item.id.get_slice(" ", 1)) if " " in item.id else (lift.goal + 1) % lift.floors.size())
			return
		"dock":
			item.worked = 0
			if who == player:
				escape()
			elif who.team == "rival":
				say("%s left with part of the bounty" % who.title, Color(1, 0.7, 0.4))
				pot = maxi(0, pot - BOUNTY / 2)
				remove(who)
			return
		"reactor":
			guard_spot = at
			guard_left = 40
			say("Charge planted. Hold this place for 40 seconds", Color(1, 0.8, 0.3))
			call_group_in(int(4 + clock.danger()), true, at)
		"terminal", "seal", "valve":
			gain_surge(30)
			call_group_in(int(3 + 1.5 * clock.danger()), true, at)
	var goal := item.goal
	if item.kind in ["chest", "crate", "vault", "terminal", "valve", "reactor", "relay", "prisoner", "idol", "bench"]:
		_leave_husk(item)
	remove_item(item)
	if goal and item.kind != "reactor" and goals_left() == 0:
		wake_boss()

## What to do now: {key, words, short, room, at, ready}. What is not ready yet comes after the rest.
func goals() -> Array:
	var one := func(key: String, words: String, short: String, at: Vector3) -> Array:
		return [{key = key, words = words, short = short, room = city.room_at(at), at = at, ready = true}]
	if can_leave():
		return one.call("dock", "Get back to the submarine", "SUBMARINE", city.dock + Vector3(-2.2, 1.6, 0))
	if guard_left > 0:
		return one.call("hold", "Hold this place", "HOLD", guard_spot + Vector3.UP * 2)
	if boss and boss.alive:
		return one.call("boss", ("Beat %s" if boss.awake else "Find %s. It waits for you") % boss.title, boss.title.to_upper(), boss.position + Vector3.UP * (boss.tall + 0.6))
	var list := []
	for item in items:
		if item.goal and not item.done:
			list.append({key = "item %d" % item.get_instance_id(), words = item.label, short = {valve = "VALVE", reactor = "CHARGE", terminal = "DATA", seal = "SEAL"}[item.kind],
				room = city.room_at(item.position), at = item.position + Vector3.UP * 1.6, ready = usable(item)})
	return list

func goals_left() -> int:
	return items.filter(func(i): return i.goal and not i.done).size()

func _clear_choice(taken: Item) -> void:
	if taken.has_meta("choice"):
		for other in items.duplicate():
			if other != taken and other.has_meta("choice") and other.get_meta("choice") == taken.get_meta("choice"):
				remove_item(other)

func swap_offered(slot: int) -> void:
	if offered_chip and slot < chips.size():
		var item := offered_chip
		swap_chip(slot, item.id)
		_clear_choice(item)
		remove_item(item)

func _gun_id(gun: Gun) -> String:
	for id in Data.GUNS:
		if Data.GUNS[id].name == gun.data.name:
			return id
	return "glock"

func gun_slots() -> int:
	return int(build.of("gun_slots"))

## Without the slot for it, the last gun falls to the ground.
func _fit_guns() -> void:
	while player.guns.size() > gun_slots():
		var gun: Gun = player.guns.pop_back()
		if not gun.data.has("about"):
			drop("gun", _gun_id(gun), player.place)
	player.held = mini(player.held, player.guns.size() - 1)

func _take_gun(id: String) -> void:
	var gun := Gun.new(Data.GUNS[id])
	if player.guns.size() < gun_slots():
		player.guns.append(gun)
		player.held = player.guns.size() - 1
	else:
		var old := player.gun()
		player.guns[player.held] = gun
		if not old.data.has("about"):
			drop("gun", _gun_id(old), player.place)
	got.emit("gun", id)

func _open_chest(item: Item) -> void:
	gain_salvage(rng.randi_range(9, 15) * (1.4 if breach.get("district", "") == "blackwater" else 1.0))
	gain_surge(12)
	player.heal(15)
	var here := item.position
	for i in 1 + (1 if rng.randf() < 0.3 * build.of("loot") else 0):
		if rng.randf() < 0.7:
			drop("chip", _new_chip(), _near(here, 1.4))

## Guns only come out of these.
func _open_crate(item: Item) -> void:
	var fresh := Data.CRATE_GUNS.filter(func(id): return not player.guns.any(func(g): return g.data.name == Data.GUNS[id].name))
	if fresh.is_empty():
		fresh = Data.CRATE_GUNS
	drop("gun", fresh[rng.randi() % fresh.size()], _near(item.position, 1.4))

func _free_prisoner(at: Vector3) -> void:
	var friend := _add_diver("FREED DIVER", Color(1, 0.9, 0.4), ["glock", "shotgun"][rng.randi() % 2], at)
	friend.team = "diver"
	friend.joined_at = clock.elapsed()
	prisoners.append(friend)
	say("\"I thought nobody would come.\" Get them to the dock for %d salvage" % RESCUE, friend.glow)

# --- Rival divers.

func talk(rival: Diver, roll := -1.0) -> void:
	if rival.team != "rival" or rival.refused > 0:
		return
	var temper := rival.temper
	var lines: Array = Data.INVADERS[temper].lines
	var line: String = lines[rng.randi() % lines.size()]
	var odds := Bargain.chance(temper, save.data.reputation, false, level - rival.level)
	if breach.get("elapsed", 0.0) > 0:
		odds = minf(0.97, odds + 0.15)
	if (roll if roll >= 0 else rng.randf()) < odds:
		rival.team = "diver"
		allies.append(rival)
		rival.title = "ALLY"
		rival.glow = Color(0.45, 1, 0.55)
		rival.look.mark(rival.glow)
		say("\"%s\" Deal. You split everything" % line, rival.glow)
		Sfx.play("deal")
	else:
		rival.refused = 40
		say("INVADER: \"%s\"" % line, rival.glow)
		if temper == "hothead":
			provoke(rival)

## The next useful thing for a diver who works alone.
func errand_for(who: Body) -> Item:
	var best: Item = null
	var nearest := INF
	for item in items:
		if item.done:
			continue
		var gap: float = item.position.distance_to(who.place)
		if item.kind == "dock":
			if not done and not (clock.broken() and who == player):
				continue
			return item
		if item.kind == "chest":
			gap += 25
		elif not item.goal or not usable(item):
			continue
		if done or guard_left > 0:
			if item.kind != "chest" or gap > 50:
				continue
		if gap < nearest:
			nearest = gap
			best = item
	if done:
		return items.filter(func(i): return i.kind == "dock")[0]
	return best

# --- The boss and the end.

func wake_boss() -> void:
	if boss or done:
		return
	boss = Boss.new()
	boss.run = self
	boss.rise(breach.boss, clock.danger() * build.of("danger"))
	boss.look = Looks.figure("boss_" + breach.boss, boss.glow, boss.glow, Data.BOSSES[breach.boss].size)
	boss.look.mark(boss.glow)
	boss.add_child(boss.look)
	_admit(boss, city.spots.boss[0])
	fx.ring(boss.place, 14, boss.glow, 1.2)
	fx.burst(boss.place + Vector3.UP * 2, boss.glow, 60)
	shake = 1
	say("%s: \"%s\"" % [boss.title, Data.BOSSES[breach.boss].line], boss.glow)
	Sfx.play("boss")

func _boss_fell(fallen: Boss) -> void:
	new_bosses.append(fallen.id)
	if Data.BOSSES[fallen.id].power not in new_powers:
		new_powers.append(Data.BOSSES[fallen.id].power)
	say("%s is down" % fallen.title, fallen.glow)
	got.emit("power", Data.BOSSES[fallen.id].power)
	for i in 2:
		drop("chip", _new_chip(), _near(fallen.place, 2))
	complete()

func complete() -> void:
	if done:
		return
	done = true
	var most := 0.0
	for each in _weights():
		most = maxf(most, each)
	pot += roundi(BOUNTY * most)
	gain_surge(80)
	say("Done. Get back to the submarine", Color(0.5, 1, 0.7))
	Sfx.play("alarm")
	for ally in allies.duplicate():
		if ally.temper == "treacherous" and save.data.reputation < 3 and rng.randf() < 0.5:
			provoke(ally)
			say("%s: \"Nothing personal.\"" % ally.title, Color(1, 0.3, 0.3))
	if not quiet:
		call_group_in(int(5 + 2 * clock.danger()), true)

func _weights() -> Array:
	var weights := [Bargain.weight(joined_at, clock.elapsed())]
	for ally in allies:
		if ally.alive:
			weights.append(Bargain.weight(ally.joined_at, clock.elapsed()))
	return weights

func escape() -> void:
	if over:
		return
	won = done
	var data := save.data
	data.hurt = crew.filter(func(c): return c.down).map(func(c): return c.crew_id)
	data.reputation = clampi(data.reputation + allies.size(), -10, 10)
	for friend in prisoners:
		if friend.alive and friend.place.distance_to(player.place) < 40:
			pot += RESCUE
			data.reputation = mini(10, data.reputation + 1)
	var share: int = Bargain.split(pot, _weights())[0]
	if won:
		data.escapes += 1
	for pair in [[new_powers, data.powers], [new_bosses, data.bosses], [new_pets, data.pets]]:
		for id in pair[0]:
			if id not in pair[1]:
				pair[1].append(id)
	if new_powers and data.power == "" and "trophies" in data.rooms:
		data.power = new_powers[0]
	for skin in [["neon", won], ["shark", data.bosses.size() >= 3], ["gold", "owner" in data.bosses]]:
		if skin[1] and skin[0] not in data.skins:
			data.skins.append(skin[0])
	data.breach = {}
	_end(share)

func die() -> void:
	if over:
		return
	save.data.hurt = crew.filter(func(c): return c.down).map(func(c): return c.crew_id)
	_end(int(Bargain.split(pot, _weights())[0] * 0.5))
	save.die(chips)

func _end(salvage: int) -> void:
	over = true
	var score := pot * 2 + roundi(kills * 3 / Data.CROWD) + level * 25 + (maxi(0, int(clock.left)) if won else 0) + (300 if won else 0)
	result = {won = won, left = can_leave() and player.alive, salvage = salvage, pot = pot, shares = _weights().size(), kills = kills, level = level,
		time = clock.elapsed() - joined_at, score = score, powers = new_powers, pets = new_pets}
	save.data.salvage += salvage
	if breach.get("daily", ""):
		var before: Dictionary = save.data.daily.get(breach.daily, {})
		if score > int(before.get("score", 0)):
			save.data.daily[breach.daily] = {score = score, won = won, time = int(result.time)}
	save.store()
	Sfx.play("win" if won else "lose")
	finished.emit()

# --- What is wrong with the city today.

func _tick_event(delta: float) -> void:
	event_clock += delta
	match event:
		"acid_rain":
			var phase := fposmod(event_clock, 46)
			if phase > 30 and phase - delta <= 30:
				say("The pipes in %s are bursting. Get out from under them" % city.room_at(Vector3(city.leak.get_center().x, 1, city.leak.get_center().y)), Color(0.6, 1, 0.3))
			var raining := phase > 34
			if raining != acid:
				acid = raining
			if acid:
				for body in bodies.duplicate():
					if body.alive and body is not Helper and city.leaks(body.place):
						body.hurt((3.2 if body == player else 5.0) * delta, null)
						if over:
							return
		"leviathan":
			if fposmod(event_clock, 27) < fposmod(event_clock - delta, 27) and event_clock > 5:
				var spot := _near(player.place, 9)
				fx.ring(spot, 8, Color(1, 0.3, 0.2), 3)
				say("It is going to ram the hull. Move", Color(1, 0.4, 0.3))
				Sfx.play("siren", spot)
				bolts_from_above.append({at = spot, left = 3.0})
	for strike in bolts_from_above.duplicate():
		strike.left -= delta
		if strike.left <= 0:
			bolts_from_above.erase(strike)
			blast(strike.at, 8, 55, null)
			if over:
				return

var bolts_from_above: Array[Dictionary] = []
