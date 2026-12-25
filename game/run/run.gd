class_name Run
extends Node3D
## One Breach, from the dock to the escape.

signal said(text: String, colour: Color)
## Something new is yours: chip, gun, deal, power, pet or fusion, and which one.
signal got(kind: String, id: String)
signal finished
## You stand at the black market, and it is open.
signal trade
## You stand at the submarine and everything is done: home, or deeper?
signal docked

## What a rescued prisoner is worth.
const RESCUE := 60
## A can from a vending machine: what it costs, how much it heals, how many there are, and how often it keeps your money.
const CAN := 10
const CAN_HEALS := 14.0
const CANS := 2
const KEEPS := 0.12
## What a gun is worth that you have already.
const SPARE := 15.0
const BOUNTY := 80
## How much health each of two bosses has, of what it would have alone.
const TOGETHER := 0.65
const MOST_LEVELS := 14
const MOST_BODIES := 80
## How long the alarm rings, in seconds.
const ALARM := 18.0
## How far a puddle reaches from its middle.
const PUDDLE := 2.2
const ALARM_RED := Color(1, 0.22, 0.18)

var save: Save
var breach: Dictionary
var city: City
var clock := Clock.new()
var rng := RandomNumberGenerator.new()
var build: Build
var fx: Fx
## What is drawn, and what is behind a wall.
var sight: Sight
var loot := Loot.new()
var cameras: Cameras
var market: Market
var arena: Arena
var shells: Shells
## What Surge does to your bullets: nothing, from level 5 they burn, from level 10 they are white-hot.
const FIRES := [Color(1, 0.9, 0.6), Color(1, 0.42, 0.08), Color(0.62, 0.8, 1)]
const BURNS := 5
const HOTTER := 10
var moments := Moments.new()
## Who hurt you last.
var killer := ""
var _split_wait := 0.0
## Whether you hold the core of a heist.
var carrying := false
## How far away enemies notice the core that you hold.
const SHINES := 45.0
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
## The boss that is here, or the first of them. Deep down there are two.
var boss: Boss
var bosses: Array[Boss] = []

var water := 0.25
var level := 0
var surge := 0.0
var chips: Array = []
var deals: Array = []
## The black chips that are awake.
var blacks: Array = []
var black: Black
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
## Which halls you have been in, for the map.
var seen_halls := {}
var show_map := false
var look_wait := 0.0
## Whether you know where the boss is weak.
var secret := false
var depth := 1
## How much more everything is worth down here.
var pay := 1.0
## How much of the healing from kills and chests is left down here.
var mends := 1.0
var most_levels := MOST_LEVELS
## Kills, seconds and score from the markets above this one.
var kills_above := 0
var time_above := 0.0
var banked := 0

var guard_spot := Vector3.ZERO
var guard_left := 0.0
var hack_wait := 3.0
var turret_wait := 0.0
var power_wait := 0.0
var possess_wait := 0.0
var spawn_wait := 9.0
var quiet_left := 0.0
## The alarm rings for this long, and brings these groups: {left, size, at}.
var alarm_left := 0.0
var alarm_waves: Array[Dictionary] = []
## After someone cut the alarm post nothing can ring it any more.
var alarm_cut := false
var rival_wait := INF
var stage := 0
var warned := false
var event := "calm"
var event_clock := 0.0
var acid := false
var focus: Node3D
var used_last := false
## Counts what you have pressed, so that your hand can reach for it.
var touched := 0
## What you worked at last. Its bar stays on the screen until it is back at zero.
var working: Node3D
## The gun you just put down lies at your feet, so taking it back needs a new press.
var wait_for_release := false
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
	add_child(loot)
	cameras = Cameras.new(self)
	sight = Sight.new(self)
	black = Black.new(self)
	joined_at = what.get("elapsed", 0.0)
	clock.left -= joined_at
	stage = clock.stage()
	water = clock.water_goal()
	depth = what.get("depth", 1)
	clock.deep = Dive.danger(depth)
	pay = Dive.pay(depth)
	mends = Dive.mends(depth)
	most_levels = Dive.most_levels(depth)
	var carry: Dictionary = what.get("carry", {})
	if carry:
		chips = carry.chips.duplicate()
		blacks = carry.blacks.duplicate()
		deals = carry.deals.duplicate()
		level = mini(carry.level, most_levels)
		surge = carry.surge
		pot = carry.pot
		kills_above = carry.kills
		time_above = carry.time
		banked = carry.banked
		moments.best = carry.get("best", {})
	save.data.dive = {}
	refresh_build()

	player = Player.new()
	player.title = "You"
	for id in carry.get("guns", [save.data.gun]):
		player.guns.append(Gun.new(Bench.gun(save.data, id)))
	player.pistol = Gun.new(Bench.gun(save.data, "glock"))
	player.held = carry.get("held", 0)
	_admit(player, city.dock + Vector3(-0.6, 0, 0))
	player.max_health = build.of("max_health")
	player.health = clampf(carry.get("health", player.max_health), 1, player.max_health)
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
	market = Market.new(self)
	arena = Arena.new()
	arena.run = self
	add_child(arena)
	shells = Shells.new()
	shells.run = self
	add_child(shells)
	_place_people()
	for i in int(build.of("drones")) + (1 if save.data.helper == "drone" else 0):
		_add_drone()
	if DisplayServer.get_name() != "headless":
		view = CityView.new()
		view.build(self)
		add_child(view)
	_remember()
	if depth > 1:
		say(Lang.t("Depth %d. Salvage is worth %.1f times as much, and they hit harder") % [depth, pay], Color(0.45, 1, 0.65))
	if event != "calm":
		say("%s. %s" % [Lang.t(Data.EVENTS[event].name), Lang.t(Data.EVENTS[event].about)], Color(1, 0.8, 0.3))

func refresh_build() -> void:
	var before := build.of("max_health") if build else 0.0
	build = Build.new(save.data.augmentations, chips, save.data.pets, deals, level, save.data.person, blacks)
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
			var time := delta * black.pace(body)
			if body is Enemy:
				time = body.sleep_on(time)
			if time > 0:
				body.tick(time)
		if over:
			return
	_make_room(delta)
	_tick_bolts(delta * (0.3 if black.overclock > 0 else 1.0))
	arena.tick(delta)
	shells.tick(delta)
	black.tick(delta)
	_tick_burning(delta)
	_tick_charges(delta)
	if over:
		return
	_tick_abilities(delta)
	_tick_items(delta)
	_tick_event(delta)
	if over:
		return
	cameras.tick(delta)
	market.tick(delta)
	_look_around(delta)
	_tick_alarm(delta)
	if not quiet:
		_tick_spawns(delta)
	_tick_puddles()
	_grow_divers(delta)
	_tick_fallen(delta)
	_move_things(delta)
	_move_eye(delta)
	sight.tick(delta)
	fx.step(delta, bolts)

## The map only shows the halls you have been in.
func _look_around(delta: float) -> void:
	look_wait -= delta
	if look_wait <= 0:
		look_wait = 0.25
		seen_halls[city.hall_at(player.place + Vector3.UP)] = true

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
		if body == player or body is Helper or body is Eel or not body.alive or not body.look:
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
	var goal := maxf(clock.water_goal() + build.of("water_extra") * minf(1, clock.stage()), arena.flood())
	water = move_toward(water, goal, delta * (0.25 if goal < water or arena.flood() < goal else 0.6))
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
	if player.puppet and is_instance_valid(player.puppet):
		return player.puppet.position + Vector3.UP * player.puppet.tall * 0.92 + player.aim_way() * player.puppet.radius
	return player.eyes()

## Which way the eye looks, and how far to the side of that you still see something.
var eye_way := Vector3.FORWARD
var eye_edge := -1.0

## For how many seconds the limbs of someone may rest, because you would not see them move.
func rest_of(body: Body) -> float:
	var gap := body.position - eye.position
	var far := gap.length()
	if far < 7 or body == player:
		return 0.0
	if not body.visible:
		return 0.4
	if gap.dot(eye_way) < far * eye_edge:
		return 0.25
	return 0.0 if far < 28 else (0.03 if far < 45 else 0.06)

func _move_eye(delta: float) -> void:
	shake = maxf(0, shake - delta * 2.5)
	var jolt: float = shake * shake * 0.12 * save.data.settings.shake
	eye.position = view_from() + Vector3(0, sin(player.stride * 2.4) * 0.035, 0)
	eye.fov = save.data.settings.view * (1 - player.gun().data.get("zoom", 0.24) * smoothstep(0, 1, player.aiming)) + 7 * player.lean
	eye.rotation = Vector3(player.pitch + rng.randf_range(-jolt, jolt), player.yaw + rng.randf_range(-jolt, jolt), 0)
	if not player.puppet:
		eye.rotation.z = -player.controls.move.x * 0.022 - 0.06 * player.lean
	eye_way = -eye.basis.z
	var shape := Vector2.ONE if not is_inside_tree() else get_viewport().get_visible_rect().size
	# From the middle of the screen to its corner, and room for a whole body more.
	eye_edge = cos(minf(PI, atan(tan(deg_to_rad(eye.fov) / 2) * sqrt(1 + pow(shape.x / maxf(shape.y, 1), 2))) + 0.27))

func steps_to(node: int, _who: Body) -> PackedInt32Array:
	if thinking >= 0 and WorkerThreadPool.is_task_completed(thinking):
		_think_done()
	if paths.has(node):
		return paths[node]
	if thinking >= 0 or path_budget <= 0:
		return PackedInt32Array()
	path_budget -= 1
	if manual:
		thought_of = node
		_think()
		_think_done()
		return paths[node]
	# It takes a few milliseconds, and nobody should see the game wait for it.
	thought_of = node
	thinking = WorkerThreadPool.add_task(_think)
	return PackedInt32Array()

## The way to one place is worked out beside the game: which place, what came out, and the task that does it.
var thought_of := -1
var thought := PackedInt32Array()
var thinking := -1

func _think() -> void:
	thought = city.reach_from(thought_of)

func _think_done() -> void:
	if thinking >= 0:
		WorkerThreadPool.wait_for_task_completion(thinking)
		thinking = -1
	if paths.size() > 200:
		paths.erase(paths.keys()[0])
	paths[thought_of] = thought

func _exit_tree() -> void:
	if thinking >= 0:
		_think_done()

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
	if body is Boss:
		bosses.erase(body)
		boss = bosses[0] if bosses else null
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
	# The city leaves a hunter with a name alone, and the hunter leaves the city alone.
	if (a is Hunter and two in ["city", "gang"]) or (b is Hunter and one in ["city", "gang"]):
		return false
	return not ((one == "rival" and two == "diver") or (one == "diver" and two == "rival"))

func enemies_near(place: Vector3, reach: float) -> Array:
	var near := bodies.filter(func(b): return b.alive and not b.down and hostile(player, b) and b.position.distance_to(place) < reach)
	near.sort_custom(func(a, b): return a.position.distance_squared_to(place) < b.position.distance_squared_to(place))
	return near

## Whether someone nearby is after you.
func fighting() -> bool:
	return bosses.any(func(b): return b.alive) or enemies_near(player.place, 22).any(func(e): return e is not Enemy or e.awake)

func spawn(kind: String, place: Vector3) -> Enemy:
	var enemy := Enemy.make(kind)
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
	_place_eels()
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
	return mini(most_levels, 5 * (depth - 1) + int((clock.elapsed() - arrived) / 62.0 * Bargain.catch_up(arrived)))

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
	if danger > 1.6 and roll < minf(0.03 + 0.025 * danger, 0.2):
		return "enforcer"
	if roll < 0.5:
		return "scrapper"
	if roll > 1 - WELDERS:
		return "welder"
	if roll > 1 - WELDERS - CRABS:
		return "mine_crab"
	return "gunner" if roll < 0.74 else "skimmer"

## How many of a hundred are these.
const WELDERS := 0.07
const CRABS := 0.09

## In every canal lives at least one, and more the deeper you are.
func _place_eels() -> void:
	for pool in city.pools:
		for i in rng.randi_range(1, 1 + mini(int(clock.danger()), 4)):
			var spot := _in_the_water(Vector3(pool[0].x, 0, pool[0].y), pool[1])
			if spot != Vector3.ZERO:
				spawn("eel", spot)

func _in_the_water(middle: Vector3, size: float) -> Vector3:
	for i in 30:
		var way := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU) * size * sqrt(rng.randf())
		var spot := middle + way
		spot.y = city.top_under(Vector3(spot.x, 0.5, spot.z))
		if spot.y > City.CANAL - 1 and water - spot.y > Eel.NEEDS + 0.3 and city.depth(spot + Vector3.UP * 0.5) > 0.4:
			return spot
	return Vector3.ZERO

## No group is larger than this, however dangerous it gets.
const MOST_CALLED := 11

func _tick_spawns(delta: float) -> void:
	quiet_left -= delta
	spawn_wait -= delta * (0.35 if quiet_left > 0 else 1.0)
	if spawn_wait <= 0:
		var danger := clock.danger() * build.of("danger")
		spawn_wait = rng.randf_range(18, 25) / (0.6 + 0.4 * minf(danger, 6)) * (0.55 if clock.broken() or done else 1.0)
		# From halfway on they know where you are. Further down they know it from the start.
		call_group_in(mini(int(3 + 1.8 * danger), MOST_CALLED), clock.stage() >= 2 or done or depth > 1)
	rival_wait -= delta
	if rival_wait <= 0:
		rival_wait = INF
		var count := rng.randi_range(1, 3)
		for i in count:
			add_rival(Data.INVADERS.keys()[rng.randi() % Data.INVADERS.size()], clock.elapsed())
		say(Lang.t("INVASION: %s") % (Lang.t("a diver docked in your Breach") if count == 1 else Lang.t("%d divers docked in your Breach") % count), Data.INVADER_GLOW)
		Sfx.play("alarm")

## The first time that you see one of a new kind, you read what it does.
func meet(kind: String) -> void:
	if kind in save.data.met or not Data.ENEMIES.get(kind, {}).has("tip"):
		return
	save.data.met.append(kind)
	say(Data.ENEMIES[kind].tip, Data.ENEMIES[kind].glow)

## A place near here that you do not see, or zero.
func _hidden_spot(middle: Vector3) -> Vector3:
	for i in 60:
		var node := rng.randi() % city.count()
		var place := city.node_position(node)
		var gap := place.distance_to(middle)
		if gap > 14 and gap < 40 and city.home[node] > 6 and place.y > -0.1 and place.distance_to(player.place) > 14 and not _in_sight(place):
			return place
	return Vector3.ZERO

func _in_sight(place: Vector3) -> bool:
	return city.sees(place + Vector3.UP * 1.5, player.eyes()) or city.sees(place + Vector3.UP * 0.6, player.eyes())

func call_group_in(size: int, hunting: bool, around := Vector3.ZERO) -> void:
	var alive := bodies.filter(func(b): return b is Enemy).size()
	var spot := _hidden_spot(around if around != Vector3.ZERO else player.place)
	if spot == Vector3.ZERO:
		return
	for i in mini(_crowd(size), MOST_BODIES - alive):
		var place := _near(spot, 5)
		if place.distance_to(player.place) < 12 or _in_sight(place):
			place = _near(spot, 1)
			if _in_sight(place):
				place = spot
		var enemy := spawn("eel" if water - place.y > 1.2 and rng.randf() < 0.3 else _pick_kind(), place)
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
	if gun.data.get("lobs", false):
		shells.throw(who, from, way, damage, gun)
		return
	var through: int = 99 if gun.quirk() in ["pierce", "skewer"] else 1 + int(with.of("pierce"))
	var smart := false
	while true:
		var wall := city.ray(from, way, left)
		if who is Player and cameras.hit(from, way, wall.distance) >= 0:
			fx.hit = 0.13
		var struck := []
		for body in bodies:
			if body == who or not body.alive or body.down or body.side() == who.side() or (who is not Player and not hostile(who, body)):
				continue
			var hit := _through(body, from, way, wall.distance)
			if hit.x >= 0:
				struck.append([hit.x, body, hit.y > 0])
		struck.sort_custom(func(a, b): return a[0] < b[0])
		struck = struck.slice(0, through)
		var end: Vector3 = from + way * wall.distance
		for hit in struck:
			var body: Body = hit[1]
			var at: Vector3 = from + way * hit[0]
			if struck.size() == through:
				end = at
			_bullet_hit(who, body, at, damage, hit[2], gun, with, way)
		var trail := fx.own_tracer if who is Player else fx.tracer
		trail.call(from + way * 0.6 - Vector3.UP * 0.12, end, Color(1, 0.35, 0.85) if smart else (FIRES[fire()] if who is Player else who.glow), 0.22 if smart else (0.06 if who is not Player or fire() == 0 else 0.11), 0.05 if smart else (0.035 if gun.data.pellets == 1 else 0.012) * (1.0 if who is not Player else 1.0 + 0.4 * fire()))
		if struck or wall.normal == Vector3.ZERO:
			return
		fx.burst(end, Color(0.8, 0.75, 0.6), 2)
		if gun.quirk() in ["pin", "stitch", "skewer", "reel", "stickbomb", "nails"]:
			shells.in_the_wall(who, end, way)
			if gun.quirk() == "stickbomb":
				shells._burst(end, 3.6, damage * 0.6, who, false)
			return
		if gun.quirk() == "turretlet" and rng.randf() < 0.12:
			_add_turretlet(end - way * 0.4)
		if bounces <= 0:
			return
		bounces -= 1
		left -= wall.distance
		from = end + wall.normal * 0.05
		way = way.bounce(wall.normal)
		smart = false
		if with.of("smart_round") > 0:
			var goal := black.to_a_head(who, from, left)
			if goal != Vector3.ZERO:
				way = goal
				smart = true
				fx.ring(from, 0.5, Color(1, 0.35, 0.85), 0.2)
				Sfx.play("smart", from)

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

func _bullet_hit(who: Body, body: Body, at: Vector3, damage: float, head: bool, gun: Gun, with: Build, way := Vector3.ZERO) -> void:
	var amount: float = damage * (with.of("headshot") * gun.data.get("heads", 1.0) if head else 1.0) * (with.of("backdoor") if body.hacked > 0 else 1.0) * (1.25 if body.marked > 0 else 1.0)
	if who is Player:
		amount *= _edge(body)
	fx.burst(at, body.glow, 5 if head else 3)
	if who is Player:
		who.last_hit = body
	body.blow = "head" if head and gun.data.pellets < 4 else ("heavy" if gun.data.pellets > 3 or gun.data.damage > 40 else "")
	if with.of("chill") > 0:
		body.slowed = maxf(body.slowed, 0.7 + 0.8 * with.of("chill"))
		fx.burst(at, Color(0.7, 0.92, 1), 3)
	if who is Player and fire() > 0:
		body.burning = 2.2
		if fire() > 1 and _split_wait <= 0:
			# White-hot bullets splash onto whoever stands next to them.
			_split_wait = 0.10
			fx.burst(at, FIRES[2], 8)
			fx.ring(at - Vector3.UP * 0.4, 2.4, FIRES[2], 0.18)
			for other in enemies_near(body.place, 2.6):
				if other != body:
					other.burning = 2.2
					other.hurt(amount * 0.3, who)
	body.hurt(amount, who, head)
	match gun.quirk():
		"pin", "skewer": shells.pin(body, way)
		"stitch":
			if rng.randf() < 0.3:
				shells.pin(body, way, 1.4)
		"nails":
			if rng.randf() < 0.25:
				shells.pin(body, way, 1.6)
		"reel": shells.reel(body, who)
		"stickbomb":
			shells.pin(body, way)
			shells.bomb(body, damage * 0.6, who)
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
		shock(body, 4 * with.of("live_wire"), who, 0)

## How hot your bullets are: 0, 1 or 2.
func fire() -> int:
	return 0 if level < BURNS else (1 if level < HOTTER else 2)

func _tick_burning(delta: float) -> void:
	_split_wait -= delta
	for body in bodies.duplicate():
		if not is_instance_valid(body) or body.burning <= 0 or not body.alive:
			continue
		body.burning -= delta
		body.burn_wait -= delta
		if randf() < delta * 14:
			fx.puff(body.place + Vector3(randf_range(-0.3, 0.3), randf_range(0.3, body.tall), randf_range(-0.3, 0.3)), FIRES[maxi(1, fire())], 1.0)
		if body.burn_wait <= 0:
			body.burn_wait = 0.5
			body.hurt((2.5 + 0.5 * level) * (1.6 if fire() > 1 else 1.0), player)

## What the chips add that only count now and then.
func _edge(body: Body) -> float:
	var much := 1.0
	if player.health < player.max_health * 0.35:
		much += build.of("last_breath")
	if body is Enemy and not body.awake:
		much += build.of("ambush")
	if body is Boss and secret:
		much += Market.SECRET
	return much + build.of("wallet") * minf(12, pot / 50.0)

func bolt(who: Body, from: Vector3, toward: Vector3, damage: float, fast: float) -> void:
	bolts.append({at = from, way = (toward - from).normalized() * fast, damage = damage, who = who, side = who.side(), glow = who.glow, left = 4.0})

func _tick_bolts(delta: float) -> void:
	var still: Array[Dictionary] = []
	for shot in bolts:
		shot.left -= delta
		if shot.get("hold", 0.0) > 0:
			# It hangs in the air and points at you, until its turn comes.
			shot.hold -= delta
			var fly := player.chest() - Vector3(shot.at)
			shot.way = fly.normalized() * 0.01
			if shot.hold <= 0:
				shot.way = fly.normalized() * 30.0
				Sfx.play("whip", shot.at)
			still.append(shot)
			continue
		var to: Vector3 = shot.at + shot.way * delta
		if shot.left <= 0 or to.y > 60:
			continue
		if not city.sees(shot.at, to):
			fx.burst(shot.at, shot.glow, 3)
			continue
		var from: Body = shot.who if is_instance_valid(shot.who) else null
		var struck := false
		for body in bodies:
			# You can lean out of the way of a shot. The others are not that quick.
			var near: float = body.radius + (0.22 if body == player else 0.6)
			if not _brushes(shot.at, to, body.position, near):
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

## Whether a short flight comes this near to someone, seen from above.
static func _brushes(from: Vector3, to: Vector3, body: Vector3, near: float) -> bool:
	var middle := Vector2(body.x, body.z)
	return Geometry2D.get_closest_point_to_segment(middle, Vector2(from.x, from.z), Vector2(to.x, to.z)).distance_squared_to(middle) < near * near

## Whether a blast reaches you, or a wall holds it back. Something low is no cover.
func _reaches(place: Vector3) -> bool:
	for up: float in [0.6, 1.7]:
		if city.sees(place + Vector3.UP * up, player.eyes()) or city.sees(place + Vector3.UP * up, player.chest()):
			return true
	return false

## friends: how much more it hurts the people and machines of the city. through: also behind walls.
func blast(place: Vector3, size: float, damage: float, who: Body, small := false, friends := 1.0, through := false) -> void:
	fx.ring(arena.dry(place) if arena else place, size, Color(1, 0.6, 0.25), 0.35)
	fx.burst(place + Vector3.UP, Color(1, 0.6, 0.25), 12 if small else 26)
	Sfx.play("boom", place, 0.4 if small else 1.0)
	shake = maxf(shake, clampf(1.6 - place.distance_to(player.place) / 22, 0, 1.2) * (0.35 if small else 1.0))
	for body in bodies.duplicate():
		if not body.alive or body == who or (who and (body.side() == who.side() or not hostile(who, body))):
			continue
		var gap: float = body.place.distance_to(place)
		if gap < size + body.radius and absf(body.place.y - place.y) < 4 and (body != player or through or gap < 1.5 or _reaches(place)):
			body.push = ((body.place - place) * Vector3(1, 0, 1)).normalized() * 11
			body.blow = "blast"
			body.hurt(damage * (friends if body is Enemy else 1.0) * (1 - 0.5 * gap / (size + body.radius)), who)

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
			player.blow = "shock"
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
		if place.distance_to(puddle.at) < PUDDLE:
			return true
	return false

## A pool that carries electricity for a while, and that you can see.
func add_puddle(place: Vector3) -> void:
	var look := MeshInstance3D.new()
	look.mesh = CylinderMesh.new()
	look.mesh.height = 0.015
	look.mesh.top_radius = PUDDLE
	look.mesh.bottom_radius = PUDDLE
	look.mesh.radial_segments = 14
	look.mesh.rings = 1
	look.material_override = Paint.puddle()
	look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	look.position = Vector3(place.x, maxf(city.top_under(place + Vector3.UP * 0.3), place.y - 2) + 0.03, place.z)
	add_child(look)
	puddles.append({at = place, until = clock.elapsed() + 14, look = look})

func _tick_puddles() -> void:
	var now := clock.elapsed()
	for puddle in puddles:
		# They spread at once, and dry up from the edge.
		var much := minf(clampf((now - puddle.until + 14) * 4, 0.05, 1), clampf(puddle.until - now, 0.01, 1))
		puddle.look.scale = Vector3(much, 1, much)
		if puddle.until <= now:
			puddle.look.queue_free()
	puddles = puddles.filter(func(puddle): return puddle.until > now)

func on_hurt(body: Body, from: Body, amount: float, head: bool) -> void:
	if body == player and from and is_instance_valid(from) and build.of("thorns") > 0 and hostile(player, from) and from not in black.stung:
		black.stung.append(from)
	if body == player:
		if from and is_instance_valid(from) and from != player:
			killer = from.title
			fx.wound(from.position, amount / player.max_health)
		else:
			killer = {blast = "An explosion", shock = "Your own electricity"}.get(body.blow, "The city")
		Sfx.play("hurt")
		shake = maxf(shake, clampf(amount / 30, 0.15, 0.8))
	elif from and from == player:
		fx.number(body.position + Vector3.UP * body.tall, amount, head)
		fx.strike(body)
		moments.hit(amount, above_time())
		last_head = head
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
	say(Lang.t("%s is now hunting you") % Lang.t(rival.title), Color(1, 0.3, 0.3))

func on_fall(body: Body, from: Body) -> void:
	fx.burst(body.position + Vector3.UP * body.tall * 0.5, body.glow, 18)
	Sfx.play("fall", body.position, 0.6)
	if body == player:
		die()
		return
	var ours := from == null or from.side() == "diver"
	if body is Diver:
		if body is Hunter:
			_hunter_fell(body)
		elif body in allies or body in prisoners:
			say(Lang.t("%s is dead") % Lang.t(body.title), Color(1, 0.4, 0.4))
		else:
			if ours:
				gain_salvage(20 + 3 * body.level)
				gain_surge(30)
			for id in body.chips:
				drop("chip", id, _near(body.place, 1.5), body.chest())
			if body.ghost:
				say("You took back what was yours", Color(0.6, 0.9, 1))
	elif body is Enemy:
		_enemy_fell(body, ours)
	_leave_body(body, from)
	remove(body)
	if body is MineCrab:
		# A moment later, so that one can set off the next.
		charges.append({crab = [body.position, body.damage], left = 0.09})

## What is about to blow up: {crab: where and how hard, left}.
var charges: Array[Dictionary] = []
func _tick_charges(delta: float) -> void:
	for each in charges.duplicate():
		each.left -= delta
		if each.left <= 0:
			charges.erase(each)
			blast(each.crab[0], MineCrab.SIZE, each.crab[1], null, false, MineCrab.FRIENDS)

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
		moments.kill(enemy.position.distance_to(player.position), last_head and enemy == player.last_hit and enemy.blow == "head", above_time())
		Sfx.play("kill")
		gain_surge(enemy.worth)
		var before := pot
		gain_salvage(enemy.salvage)
		loot.spill(enemy.chest(), pot - before, 1 + int(enemy.salvage > 3))
		player.rush = 3
		# Staying close is dangerous, so it pays.
		player.heal(((7 if enemy.position.distance_to(player.position) < 9 else 2) + build.of("leech")) / Data.CROWD * mends)
		black.count_kill()
		for turret in turrets:
			turret.heal(build.of("scrap_feed"))
		if build.of("puddles") > 0:
			add_puddle(enemy.place)
			# A second Leaky Pipes leaves another one next to it.
			for i in int(build.of("puddles")) - 1:
				add_puddle(city.walk(enemy.place, Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU) * 2.6))
		if build.of("contagion") > 0 and enemy.hacked > 0:
			for other in enemies_near(enemy.position, 9).filter(func(b): return b != enemy and b.hacked <= 0).slice(0, int(build.of("contagion"))):
				if is_instance_valid(other) and other.alive:
					cast_hack(other, enemy.chest())
		if build.of("plague") > 0 and enemy.hacked > 0:
			black.burst(enemy)
		if build.of("kill_blast") > 0:
			blast(enemy.place, 2.8 + 0.7 * build.of("kill_blast"), (20 + 3 * level) * build.of("kill_blast"), player, true)
		if rng.randf() < 0.13 / Data.CROWD:
			drop("health", "", enemy.place, enemy.chest())
	if enemy is Boss:
		slow = 1.8
		_boss_fell(enemy)
	elif enemy.kind == "enforcer" and rng.randf() < 1 / Data.CROWD:
		drop("chip", _new_chip(), enemy.place, enemy.chest())

# --- Growing stronger.

func surge_needed() -> float:
	return 26.0 + 15.0 * level

func gain_surge(amount: float) -> void:
	if level >= most_levels:
		return
	surge += amount * build.of("surge") * Bargain.catch_up(joined_at)
	while surge >= surge_needed() and level < most_levels:
		surge -= surge_needed()
		level += 1
		refresh_build()
		player.heal(12)
		if level == BURNS or level == HOTTER:
			say(Lang.t("Surge %d. Your bullets burn" if level == BURNS else "Surge %d. Your bullets are white-hot") % level, FIRES[fire()])
			fx.ring(player.place, 7, FIRES[fire()], 0.6)
			Sfx.play("overclock")
		else:
			say(Lang.t("Surge %d. You hit harder") % level, Color(1, 0.9, 0.4))
		Sfx.play("level")

## Seconds since you left home, also over several depths.
func above_time() -> float:
	return time_above + clock.elapsed() - joined_at

var last_head := false

## The names of chips in one line, black ones first.
static func list_of(black_ones: Array, plain: Array) -> String:
	var names := black_ones.map(func(id): return Lang.t(Data.BLACK[id].name).to_upper())
	var seen := []
	for id in plain:
		if id not in seen:
			seen.append(id)
			var many := plain.count(id)
			names.append(Lang.t(Data.CHIPS[id].name) + (" x%d" % many if many > 1 else ""))
	return ", ".join(names)

func gain_salvage(amount: float) -> void:
	loose += pay * (amount * build.of("salvage") * (1.15 if crew.any(func(c): return c.crew_id == "magpie" and not c.down) else 1.0))
	pot += int(loose)
	loose -= int(loose)

func _new_chip() -> String:
	var free := Data.CHIPS.keys().filter(func(id): return id not in chips and not items.any(func(i): return i.kind == "chip" and i.id == id))
	if free.is_empty():
		free = Data.CHIPS.keys()
	# Now and then the other half of a pair that you have begun.
	var halves := free.filter(func(id): return Data.partner(id) in chips and Data.black_of(id) not in blacks)
	if halves and rng.randf() < 0.3:
		free = halves
	return free[rng.randi() % free.size()]

## There is room for as many as you find. A second one of the same kind works on top of the first.
func take_chip(id: String) -> void:
	chips.append(id)
	refresh_build()
	_remember()
	got.emit("chip", id)
	var pair := Data.black_of(id)
	if pair and pair not in blacks and Data.partner(id) in chips:
		wake_black(pair)

## The black chip that would wake up if you took this chip now, or nothing.
func wakes(id: String) -> String:
	var pair := Data.black_of(id)
	return pair if pair and pair not in blacks and Data.partner(id) in chips else ""

## Two halves came together, or someone lost theirs to you.
func wake_black(id: String) -> void:
	blacks.append(id)
	refresh_build()
	slow = 1.3
	shake = maxf(shake, 0.7)
	fx.ring(player.place, 5, Black.WHITE, 0.6)
	fx.ring(player.place, 9, Color(0.6, 0.3, 1), 0.8)
	Sfx.play("black")
	got.emit("black", id)

func _remember() -> void:
	save.begin_breach(chips, pot)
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

## from: where the hack jumps over from. Otherwise it is yours.
func cast_hack(other: Body, from := Vector3.INF) -> void:
	fx.tracer(player.eyes() + Vector3(0, -0.3, 0) if from == Vector3.INF else from, other.chest(), Color(0.4, 1, 0.7))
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

## The floor so far ahead of someone, or as far as there is no wall in between.
func in_front(from: Vector3, way: Vector3, far: float) -> Vector3:
	var eyes := from + Vector3.UP
	var left := clampf(city.ray(eyes, way, far + 0.5).distance - 0.5, 0, far)
	while left > 0:
		var at := eyes + way * left
		at.y = city.top_under(at)
		if at.y <= from.y + 1 and city.airy(at + Vector3.UP * 0.5, 0.2):
			return at
		left -= 0.4
	return from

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
		say(Lang.t("%s is back up") % Lang.t(friend.title), friend.glow)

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
	if possess_wait > 0 or player.puppet or not body.alive or body is not Enemy:
		return
	if body is Boss and body.health > body.max_health * 0.5:
		say("Too strong. Hurt it to half first", Color(1, 0.6, 0.4))
		return
	player.puppet = body
	body.puppet_of = player
	body.hacked = 20
	player.puppet_left = 4.0 if body is Boss else build.of("possess")
	Sfx.play("hack")
	say(Lang.t("You are %s") % Lang.t(body.title), Color(0.4, 1, 0.6))

func release() -> void:
	if player.puppet and is_instance_valid(player.puppet):
		player.puppet.puppet_of = null
		player.puppet.stun = 3
		player.puppet.think = 0
	player.puppet = null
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

## Puts something loose on the floor. from: where it jumps out of, if you should see that.
func drop(kind: String, id: String, place: Vector3, from := Vector3.INF, wait := 0.0) -> Item:
	var label := ""
	match kind:
		"chip": label = "%s: %s" % [Lang.t(Data.CHIPS[id].name), Lang.t(Data.CHIPS[id].about)]
		"gun": label = Lang.t("Take %s") % Lang.t(Data.GUNS[id].name)
		"core": label = "Take the core"
	var item := add_item(kind, id, label, _fair(place), 0.25)
	if from != Vector3.INF:
		item.leap(from, wait)
		Sfx.play("leap", from)
	_float(item, 0)
	return item

## Whether something loose is easy to see and to reach here, from a place next to it.
func _open_spot(spot: Vector3, from: Vector3) -> bool:
	if absf(spot.y - from.y) > 0.8 or city.depth(spot + Vector3.UP * 0.9) < 0.6 or city.squeezed(spot.x, spot.z, spot.y, 0.45, 1.4):
		return false
	for corner in [Vector2(0.4, 0.4), Vector2(-0.4, 0.4), Vector2(0.4, -0.4), Vector2(-0.4, -0.4)]:
		if city.blocks(spot.x + corner.x, spot.z + corner.y, spot.y, 1.4) or absf(city.top_under(spot + Vector3(corner.x, City.STEP, corner.y)) - spot.y) > 0.3:
			return false
	return city.sees(from + Vector3.UP * 1.1, spot + Vector3.UP * 0.9) and not items.any(func(other): return other.kind in Item.LOOSE and other.position.distance_to(spot) < 0.95)

func _on_floor(spot: Vector3) -> Vector3:
	return Vector3(spot.x, maxf(city.top_under(spot + Vector3.UP * City.STEP), spot.y - 6), spot.z)

## The nearest good place for something loose: on the floor, and not in a wall, a table or another thing.
func _fair(place: Vector3) -> Vector3:
	var here := _on_floor(place)
	for far: float in [0.0, 0.5, 1.0, 1.5, 2.0, 2.6]:
		for i in (1 if far == 0 else 10):
			var spot := _on_floor(here + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 10) * far)
			if _open_spot(spot, here):
				return spot
	return here

## Where something lands that jumps out of a chest: in front of it, if there is room.
func _landing(item: Item, side := 0.0) -> Vector3:
	var ahead := item.basis.z
	for far: float in [1.4, 1.75, 2.1]:
		for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]:
			var spot := _on_floor(item.position + ahead.rotated(Vector3.UP, side + turn) * far)
			if _open_spot(spot, item.position):
				return spot
	return _near(item.position, 1.4)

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
		"heist":
			var far: Array = spots.main.duplicate()
			far.sort_custom(func(a, b): return a.distance_squared_to(city.dock) > b.distance_squared_to(city.dock))
			# Whoever comes late has a shorter way.
			add_item("cradle", "", "Take the core", far[-1 if passed > 0.4 else 0], 4).goal = true
			add_item("hatch", "", "Put the core in the submarine", city.dock + Vector3(-2.2, 0, 0), 1.5).goal = true
	if passed > 0.4 and breach.objective != "heist":
		remove_item(items[1])
	# There is always an alarm post, and two of the others.
	var extras := Data.EXTRAS.keys()
	extras.erase("relay")
	for i in mini(3, spots.extra.size()):
		var id: String = "relay" if i == 0 else extras.pop_at(rng.randi() % extras.size())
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
		add_item("idol", deal, "%s: %s" % [Lang.t(Data.DEALS[deal].name), Lang.t(Data.DEALS[deal].about)], spot, 1.5)
	var missing := Data.PETS.keys().filter(func(id): return id not in save.data.pets)
	if missing and spots.creature:
		var pet: String = missing[rng.randi() % missing.size()]
		add_item("creature", pet, Lang.t("Catch the %s") % Lang.t(Data.PETS[pet].name), spots.creature[0], 2)
	for prop in city.props:
		if prop[0] == "vending":
			var turn: float = prop[2] * PI / 2
			var front := (prop[1] as Vector3) + Vector3(0, 0, 0.6).rotated(Vector3.UP, turn)
			# Some stand where nobody can get to them.
			if city.node_position(city.node_at(front)).distance_to(front) < 1.8:
				add_item("snack", "", "", front, 0.1).rotation.y = turn
	for spot in spots.camera:
		add_item("camera", "", "Take over the camera", spot, 1.5)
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
	if working == item:
		working = null
	item.queue_free()

func can_leave() -> bool:
	return done or clock.broken()

func usable(item: Item) -> bool:
	if item.done or item.flying():
		return false
	match item.kind:
		"camera": return not item.mine
		"market": return market.open
		"dock": return can_leave()
		"reactor": return goals_left() == 1
		"hatch": return carrying
		"cradle", "core": return not player.puppet
		"lift":
			var which := int(item.id.get_slice(" ", 0))
			return city.lift_waits(which) and (not " " in item.id or absf(city.lifts[which].at - item.position.y) > 1)
		"snack":
			# Only from the front, and not while you look at something else.
			var way: Vector3 = player.eyes() - item.position
			return way.dot(item.basis.z) > 0.2 and player.aim_way().dot((item.position + Vector3.UP * 1.1 - player.eyes()).normalized()) > 0.75
		"bench": return plain_guns().size() >= 2
	return true

func _tick_items(delta: float) -> void:
	focus = null
	var nearest := 2.9
	var first := INF
	var way := player.aim_way()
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
		if item.kind in ["dock", "hatch"]:
			# You reach these from further away, but what lies at your feet comes first.
			gap = maxf(gap - (1.6 if item.kind == "dock" else 1.7), 1.0 if item.kind == "dock" else 0.9)
		if item.kind != "health" and gap < 2.9 and usable(item):
			# What you look at comes before what is a little nearer.
			var turned := 1.0 if item.kind in ["dock", "hatch"] else 1 - way.dot((item.position + Vector3.UP * 0.6 - player.eyes()).normalized())
			if gap + turned * 5 < first:
				first = gap + turned * 5
				nearest = gap
				focus = item
	for body in bodies:
		if body is Diver and body.position.distance_to(player.position) < minf(nearest, 2.9) + 0.6:
			if body.down or (body.team == "rival"):
				focus = body
				nearest = body.position.distance_to(player.position)
	var pressed: bool = player.controls.use and not used_last
	used_last = player.controls.use
	if not player.controls.use:
		wait_for_release = false
	elif wait_for_release:
		pass
	elif player.puppet:
		pass
	elif focus is Item and focus.kind in Item.QUICK:
		if pressed:
			touched += 1
			_finish_item(focus, player)
	elif focus is Item:
		working = focus
		work(focus, player, delta)
	elif focus is Diver and focus.down:
		working = focus
		focus.tended = true
		var before: float = focus.bleed
		focus.bleed += delta
		_hear_work("revive", focus.position, before / REVIVE, focus.bleed / REVIVE)
		if focus.bleed > REVIVE:
			focus.bleed = 0
			working = null
			Sfx.play("done_revive")
			fx.ring(focus.position, 3, focus.glow, 0.6)
			revive(focus)
	elif focus is Diver and pressed:
		talk(focus)
	_let_go(delta)
	if guard_left > 0:
		_tick_guard(delta)

const REVIVE := 2.0
## How many small steps each bar has. You hear every one of them.
const NOTCHES := 16

## What nobody works at goes back to zero, twice as slowly as it came.
func _let_go(delta: float) -> void:
	for item in items:
		if not item.tended and item.worked > 0:
			var before := item.part()
			item.worked = maxf(0, item.worked - item.hold * 0.55 * delta)
			if item == working:
				_hear_work(item.kind, item.position, before, item.part())
		item.tended_last = item.tended
		item.tended = false
	for body in bodies:
		if body is Diver:
			if not body.tended and body.bleed > 0:
				var before: float = body.bleed / REVIVE
				body.bleed = maxf(0, body.bleed - REVIVE * 0.55 * delta)
				if body == working:
					_hear_work("revive", body.position, before, body.bleed / REVIVE)
			body.tended_last = body.tended
			body.tended = false
	if working and not is_instance_valid(working):
		working = null
	if working and work_done() <= 0:
		working = null

## How far you are with what you work at, from 0 to 1.
func work_done() -> float:
	if not is_instance_valid(working):
		return 0.0
	return working.part() if working is Item else working.bleed / REVIVE

func _hear_work(kind: String, at: Vector3, before: float, now: float) -> void:
	if int(before * NOTCHES) == int(now * NOTCHES):
		return
	if now > before:
		Sfx.play("notch", null, 1, 0.8 + 0.75 * now)
		# Every kind of work has its own noise, on every other step.
		if int(now * NOTCHES) % 2 == 1:
			Sfx.play("work_" + kind, at)
			fx.burst(at + Vector3(randf_range(-0.3, 0.3), 1.1, randf_range(-0.3, 0.3)), Looks.GLOWS.get(kind, Color(0.4, 1, 0.8)), 2)
	else:
		Sfx.play("notch_back", null, 1, 0.65 + 0.6 * now)

## Loose things float over the floor and turn, so that they catch the eye.
func _move_things(delta: float) -> void:
	loot.step(delta, player.chest(), city)
	for item in items:
		if item.kind in Item.LOOSE:
			_float(item, delta)
		elif item.kind in ["creature", "dock", "hatch"]:
			item.look.rotation.y += delta * 1.8
			item.look.position.y = 0.1 + 0.08 * sin(clock.left * 3 + item.position.x)
			item.look.visible = item.kind == "creature" or usable(item)
		elif item.kind == "valve":
			Looks.turn_wheel(item.look, item.part())
		elif item.kind == "relay":
			var beacon: Node3D = item.look.find_child("beacon", true, false)
			beacon.rotation.y += delta * (13.0 if alarm_left > 0 else 1.6)

func _float(item: Item, delta: float) -> void:
	var inner: Node3D = item.look.get_node("float")
	var mark: Node3D = item.look.get_node("mark")
	if item.flying():
		item.flight += delta
		inner.visible = item.flight > 0
		inner.position = item.on_the_way() + Vector3.UP * Looks.FLOAT * clampf(item.flight / Item.FLIGHT, 0, 1)
		inner.rotation = Vector3(0, item.flight * 13, 0)
		mark.visible = not item.flying()
		if not item.flying():
			fx.ring(item.position, 0.9, Looks.GLOWS.get(item.kind, Color.WHITE), 0.35)
			Sfx.play("settle_" + item.kind, item.position)
		return
	inner.rotation.y += delta * 2.2
	inner.position = Vector3.UP * (Looks.FLOAT + 0.07 * sin(clock.left * 3 + item.position.x))

## What is left of something after it was used.
func _leave_husk(item: Item) -> void:
	var look := item.look
	var stood := item.transform * look.transform
	item.remove_child(look)
	add_child(look)
	look.transform = stood
	if item.kind == "prisoner":
		look.get_child(1).queue_free()
	if item.kind == "cradle":
		look.get_node("core").free()
	if item.kind in ["chest", "crate"]:
		Looks.burst_open(look, Looks.GLOWS[item.kind])
	else:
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
	var before := item.part()
	item.tended = true
	item.worked += delta
	if who == player:
		_hear_work(item.kind, item.position, before, item.part())
	if item.worked >= item.hold:
		_finish_item(item, who)

## Whether the machine is empty now.
func _buy_can(item: Item, who: Body) -> bool:
	if pot < CAN or who != player:
		Sfx.play("dry")
		return false
	if player.health >= player.max_health:
		Sfx.play("dry")
		say("You are not hurt. Keep your money", Color(0.6, 1, 0.9))
		return false
	pot -= CAN
	Sfx.play("buy", item.position)
	if randf() < KEEPS:
		say("It keeps your money and hums", Color(1, 0.6, 0.7))
		return false
	player.heal(CAN_HEALS)
	fx.burst(item.position + Vector3.UP, Color(0.4, 1, 0.9), 10)
	item.clock += 1
	return item.clock >= CANS

func _finish_item(item: Item, who: Body) -> void:
	var mine := who.side() == "diver"
	var at: Vector3 = item.position
	if who == player:
		# A deal has a sound of its own, when it is made.
		if item.kind not in ["idol", "snack"]:
			Sfx.play("chip" if item.kind == "chip" else "done_" + item.kind)
	else:
		Sfx.play("pickup", at)
	match item.kind:
		"chip":
			take_chip(item.id)
			fx.burst(at + Vector3.UP * Looks.FLOAT, Looks.GLOWS.chip, 14)
			_clear_choice(item)
		"gun":
			if has_gun(item.id):
				# Two of the same are no use to anyone.
				var before := pot
				gain_salvage(SPARE)
				loot.spill(at + Vector3.UP * 0.5, pot - before, 8)
			else:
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
					var chip := drop("chip", _new_chip(), _landing(item, [0.0, 0.75, -0.75][i]), at + Vector3.UP * 0.9, 0.15 * i)
					chip.set_meta("choice", at)
				say("Take one", Color(0.5, 1, 0.9))
			ring_alarm(at, "The vault rang the alarm", [6 + 2 * clock.danger()])
		"bomb":
			if mine:
				var before := pot
				gain_salvage(40)
				loot.spill(at + Vector3.UP * 0.6, pot - before, 14)
				gain_surge(35)
		"relay":
			cut_alarm()
		"prisoner":
			_free_prisoner(at)
		"idol":
			if mine:
				accept_deal(item.id)
		"bench":
			var two := plain_guns().slice(0, 2)
			var ids := two.map(_gun_id)
			ids.sort()
			var pair := "+".join(ids)
			var fused := Bench.gun(save.data, pair)
			player.guns.erase(two[1])
			player.held = player.guns.find(two[0])
			player.guns[player.held] = Gun.new(fused)
			got.emit("fusion", pair)
		"creature":
			if mine:
				new_pets.append(item.id)
				got.emit("pet", item.id)
		"camera":
			item.worked = 0
			cameras.take(item)
			return
		"snack":
			if not _buy_can(item, who):
				return
		"market":
			wait_for_release = true
			trade.emit()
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
				if done and docked.get_connections():
					wait_for_release = true
					docked.emit()
				else:
					escape()
			elif who.team == "rival":
				say(Lang.t("%s left with part of the bounty") % Lang.t(who.title), Color(1, 0.7, 0.4))
				pot = maxi(0, pot - roundi(BOUNTY * pay / 2))
				remove(who)
			return
		"reactor":
			guard_spot = at
			guard_left = 40
			say("Charge planted. Hold this place for 40 seconds", Color(1, 0.8, 0.3))
			ring_alarm(at, "The charge rang the alarm", [4 + clock.danger()], false)
		"cradle", "core":
			_carry(at, item.kind == "cradle")
		"hatch":
			carrying = false
			# The way out is in the same place. Holding the key on must not take you home without the boss.
			wait_for_release = true
			gain_surge(30)
			fx.ring(at, 5, Looks.GLOWS.core, 0.6)
			fx.burst(at + Vector3.UP, Looks.GLOWS.core, 40)
		"terminal", "seal", "valve":
			gain_surge(30)
			ring_alarm(at, "They noticed what you did", [3 + 1.5 * clock.danger()], false)
	var goal := item.goal
	if item.kind in ["chest", "crate", "vault", "terminal", "valve", "reactor", "relay", "prisoner", "idol", "bench", "cradle"]:
		_leave_husk(item)
	remove_item(item)
	if goal and item.kind != "reactor" and goals_left() == 0:
		wake_boss()

## What to do now: {key, words, short, room, at, ready}. What is not ready yet comes after the rest.
func _carry(at: Vector3, first: bool) -> void:
	carrying = true
	player.pistol.reloading = 0
	player.hook = Vector3.INF
	wait_for_release = true
	fx.ring(at, 4, Looks.GLOWS.core, 0.5)
	if first:
		gain_surge(30)
		say("Everyone sees the core. Bring it to the submarine", Looks.GLOWS.core)
		ring_alarm(at, "They noticed that the core is gone", [4 + 1.5 * clock.danger()], false)

## Any key for a gun puts the core on the floor in front of you.
func put_down() -> void:
	if not carrying:
		return
	carrying = false
	var feet := Vector3(player.place.x, city.top_under(player.place + Vector3.UP * City.STEP), player.place.z)
	drop("core", "", city.walk(feet, player.facing() * 1.1), player.chest()).goal = true

func goals() -> Array:
	var one := func(key: String, words: String, short: String, at: Vector3) -> Array:
		return [{key = key, words = words, short = short, room = city.room_at(at), at = at, ready = true}]
	if can_leave():
		return one.call("dock", "Get back to the submarine", "SUBMARINE", city.dock + Vector3(-2.2, 1.6, 0))
	if guard_left > 0:
		return one.call("hold", "Hold this place", "HOLD", guard_spot + Vector3.UP * 2)
	var list := []
	for each in bosses:
		if each.alive:
			var name := Lang.t(Data.BOSSES[each.id].name)
			list += one.call("boss " + each.id, Lang.t("Beat %s" if each.awake else "Find %s. It waits for you") % name, name.to_upper(), each.position + Vector3.UP * (each.tall + 0.6))
	if list:
		return list
	for item in items:
		if item.goal and not item.done:
			list.append({key = "item %d" % item.get_instance_id(), words = item.label, short = {valve = "VALVE", reactor = "CHARGE", terminal = "DATA", seal = "SEAL", cradle = "CORE", core = "CORE", hatch = "SUBMARINE"}[item.kind],
				room = city.room_at(item.position), at = item.position + Vector3.UP * 1.6, ready = usable(item)})
	return list

func goals_left() -> int:
	return items.filter(func(i): return i.goal and not i.done).size()

func _clear_choice(taken: Item) -> void:
	if taken.has_meta("choice"):
		for other in items.duplicate():
			if other != taken and other.has_meta("choice") and other.get_meta("choice") == taken.get_meta("choice"):
				remove_item(other)

func _gun_id(gun: Gun) -> String:
	for id in Data.GUNS:
		if Data.GUNS[id].name == gun.data.name:
			return id
	for pair in Data.FUSIONS:
		if Data.FUSIONS[pair].name == gun.data.name:
			return pair
	return "glock"

func gun_slots() -> int:
	return int(build.of("gun_slots"))

## Those that have not been joined with another one.
func plain_guns() -> Array:
	return player.guns.filter(func(gun): return not gun.data.has("about"))

func has_gun(id: String) -> bool:
	return player.guns.any(func(gun): return gun.data.name == Data.GUNS[id].name)

## Which of your guns makes room for a new one: the one you hold. But two guns in one are not thrown away while you have another.
func gives_way() -> int:
	if player.guns[player.held].data.has("about"):
		for i in player.guns.size():
			if not player.guns[i].data.has("about"):
				return i
	return player.held

func _take_gun(id: String) -> void:
	var gun := Gun.new(Bench.gun(save.data, id))
	if player.guns.size() < gun_slots():
		player.guns.append(gun)
		player.held = player.guns.size() - 1
	else:
		var slot := gives_way()
		var old := player.guns[slot]
		player.guns[slot] = gun
		player.held = slot
		if not old.data.has("about"):
			drop("gun", _gun_id(old), player.place)
	got.emit("gun", id)

func _open_chest(item: Item) -> void:
	var worth: float = rng.randi_range(9, 15) * (1.4 if breach.get("district", "") == "blackwater" else 1.0)
	var before := pot
	gain_salvage(worth)
	gain_surge(12)
	player.heal(15 * mends)
	var inside := item.position + Vector3.UP * 0.6
	loot.spill(inside, pot - before, 11, item.basis.z, 0.12)
	fx.fountain(inside, Looks.GLOWS.chest, 26)
	fx.rays(inside, Looks.GLOWS.chest, 12, 1.1, 0.022, 0.15)
	for i in 1 + (1 if rng.randf() < 0.3 * build.of("loot") else 0):
		if rng.randf() < 0.7:
			drop("chip", _new_chip(), _landing(item, 0.6 * i), inside, 0.22 + 0.2 * i)

## Guns only come out of these.
func _open_crate(item: Item) -> void:
	var fresh := Data.CRATE_GUNS.filter(func(id): return not player.guns.any(func(g): return g.data.name == Data.GUNS[id].name))
	# Nor one that lies around already.
	var rare := fresh.filter(func(id): return not items.any(func(i): return i.kind == "gun" and i.id == id))
	if rare:
		fresh = rare
	if fresh.is_empty():
		fresh = Data.CRATE_GUNS
	var inside := item.position + Vector3.UP * 0.55
	fx.fountain(inside, Looks.GLOWS.crate, 26)
	fx.rays(inside, Looks.GLOWS.crate, 12, 1.1, 0.022, 0.15)
	drop("gun", fresh[rng.randi() % fresh.size()], _landing(item), inside, 0.25)

func _free_prisoner(at: Vector3) -> void:
	var friend := _add_diver("FREED DIVER", Color(1, 0.9, 0.4), ["glock", "shotgun"][rng.randi() % 2], at)
	friend.team = "diver"
	friend.joined_at = clock.elapsed()
	prisoners.append(friend)
	say(Lang.t("\"I thought nobody would come.\" Get them to the dock for %d salvage") % roundi(RESCUE * pay), friend.glow)

# --- The alarm.

const TIMES := 3
## How often you were caught, or loud on purpose. Work on your objective always rings, so that does not count.
var caught := 0
var hunter_wait := INF
var hunter: Hunter

func _tick_hunter(delta: float) -> void:
	hunter_wait -= delta
	if hunter_wait <= 0:
		hunter_wait = INF
		send_hunter(Data.HUNTERS.keys()[rng.randi() % Data.HUNTERS.size()])

func send_hunter(id: String) -> void:
	var from: Dictionary = Data.HUNTERS[id]
	var spot := _hidden_spot(player.place)
	hunter = Hunter.new()
	hunter.become(id)
	_dress(hunter, mini(most_levels, _level_since(0) + 2), from.gun, Looks.hero(from.look, from.glow))
	hunter.look.scale = Vector3.ONE * 1.1
	hunter.joined_at = clock.elapsed()
	_admit(hunter, spot if spot != Vector3.ZERO else city.spots.rival[0])
	say("%s: \"%s\"" % [Lang.t(from.name), Lang.t(from.line)], from.glow)
	Sfx.play("hunter")
	shake = maxf(shake, 0.4)

## Beating someone with a name gives a black chip, without its two halves.
func _hunter_fell(body: Hunter) -> void:
	say("%s: \"%s\"" % [Lang.t(body.title), Lang.t(Data.HUNTERS[body.id].last)], body.glow)
	hunter = null
	gain_salvage(60)
	gain_surge(60)
	loot.spill(body.chest(), 20, 12)
	var free := Data.BLACK.keys().filter(func(id): return id not in blacks)
	if free.is_empty():
		for i in 2:
			drop("chip", _new_chip(), _near(body.place, 1.5), body.chest())
		return
	# One of which you have half, if there is one.
	var begun := free.filter(func(id): return Data.BLACK[id].pair.any(func(half): return half in chips))
	if begun:
		free = begun
	wake_black(free[rng.randi() % free.size()])

## Rings everywhere, and brings a few groups, one after the other. Nobody hears it once the alarm post is cut.
## counts: whether you were caught, or rang it yourself.
func ring_alarm(at: Vector3, why: String, sizes: Array, counts := true) -> void:
	if alarm_cut:
		return
	if alarm_left <= 0:
		say(Lang.t("ALARM! %s. More of them are coming") % Lang.t(why), ALARM_RED.lightened(0.3))
		Sfx.play("alarm_start")
		shake = maxf(shake, 0.5)
		for item in items:
			if item.kind == "relay":
				item.marked = ALARM + 12
		if counts:
			caught += 1
			if caught == TIMES - 1:
				say("Caught twice. Once more, and someone comes for you", Color(1, 0.6, 0.3))
			elif caught == TIMES:
				hunter_wait = 9
				say("Someone out there knows your name now", Color(1, 0.3, 0.3))
	alarm_left = ALARM
	for i in sizes.size():
		alarm_waves.append({left = 2.5 + 8.5 * i, size = int(sizes[i]), at = at})

func _tick_alarm(delta: float) -> void:
	_tick_hunter(delta)
	for wave in alarm_waves.duplicate():
		wave.left -= delta
		if wave.left <= 0:
			alarm_waves.erase(wave)
			call_group_in(wave.size, true, wave.at)
	if alarm_left > 0:
		alarm_left -= delta
		if alarm_left <= 0:
			say("The alarm stops", Color(0.75, 0.85, 0.88))
			Sfx.play("alarm_stop")

func cut_alarm() -> void:
	alarm_cut = true
	alarm_left = 0
	alarm_waves.clear()
	quiet_left = 75
	for item in items:
		item.notice = 0
	say("Alarm cut. No camera and no lock can call for help any more", Color(0.6, 1, 0.6))
	gain_surge(30)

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
		say(Lang.t("\"%s\" Deal. You split everything") % Lang.t(line), rival.glow)
		Sfx.play("deal")
	else:
		rival.refused = 40
		say(Lang.t("INVADER: \"%s\"") % Lang.t(line), rival.glow)
		if temper == "hothead":
			provoke(rival)

## The next useful thing for a diver who works alone.
func errand_for(who: Body) -> Item:
	var best: Item = null
	var nearest := INF
	if guard_left > 0 and who == player:
		# Nobody walks off to a chest while the charge arms.
		return null
	for item in items:
		if item.done or item.kind in ["cradle", "core", "hatch"] and who != player:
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
		if done:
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
	var who: Array = [breach.boss] + breach.get("also", [])
	for i in who.size():
		var one := Boss.new()
		one.run = self
		one.home = city.spots.boss[0]
		one.woken = above_time()
		one.rise(who[i], clock.danger() * build.of("danger"), 1.0 if who.size() == 1 else TOGETHER)
		one.look = Looks.figure("boss_" + who[i], one.glow, one.glow, Data.BOSSES[who[i]].size)
		one.look.mark(one.glow)
		one.add_child(one.look)
		var there: Vector3 = city.spots.boss[0]
		_admit(one, there if i == 0 else city.walk(there, Vector3(0, 0, -5 if there.z > City.DEEP / 2.0 else 5)))
		bosses.append(one)
		fx.ring(one.place, 14, one.glow, 1.2)
		fx.burst(one.place + Vector3.UP * 2, one.glow, 60)
		say("%s: \"%s\"" % [Lang.t(one.title), Lang.t(Data.BOSSES[who[i]].line)], one.glow)
	boss = bosses[0]
	shake = 1
	Sfx.play("boss")

func _boss_fell(fallen: Boss) -> void:
	moments.boss(fallen.id, above_time() - fallen.woken, above_time())
	new_bosses.append(fallen.id)
	if Data.BOSSES[fallen.id].power not in new_powers:
		new_powers.append(Data.BOSSES[fallen.id].power)
	say(Lang.t("%s is down") % Lang.t(fallen.title), fallen.glow)
	got.emit("power", Data.BOSSES[fallen.id].power)
	for i in 2:
		drop("chip", _new_chip(), _near(fallen.place, 2), fallen.chest(), 0.3 * i)
	if not bosses.any(func(other): return other != fallen and other.alive):
		complete()

func complete() -> void:
	if done:
		return
	done = true
	var most := 0.0
	for each in _weights():
		most = maxf(most, each)
	pot += roundi(BOUNTY * most * pay)
	gain_surge(80)
	say("Done. Get back to the submarine", Color(0.5, 1, 0.7))
	Sfx.play("alarm")
	for ally in allies.duplicate():
		if ally.temper == "treacherous" and save.data.reputation < 3 and rng.randf() < 0.5:
			provoke(ally)
			say(Lang.t("%s: \"Nothing personal.\"") % Lang.t(ally.title), Color(1, 0.3, 0.3))
	if not quiet:
		call_group_in(int(5 + 2 * clock.danger()), true)

func _weights() -> Array:
	var weights := [Bargain.weight(joined_at, clock.elapsed())]
	for ally in allies:
		if ally.alive:
			weights.append(Bargain.weight(ally.joined_at, clock.elapsed()))
	return weights

## Everything that is yours for good from here on, whatever happens later. Gives back your part of the salvage.
func _settle() -> int:
	won = done
	var data := save.data
	data.hurt = crew.filter(func(c): return c.down).map(func(c): return c.crew_id)
	data.reputation = clampi(data.reputation + allies.size(), -10, 10)
	for friend in prisoners:
		if friend.alive and friend.place.distance_to(player.place) < 40:
			pot += roundi(RESCUE * pay)
			data.reputation = mini(10, data.reputation + 1)
	for pair in [[new_powers, data.powers], [new_bosses, data.bosses], [new_pets, data.pets]]:
		for id in pair[0]:
			if id not in pair[1]:
				pair[1].append(id)
	if new_powers and data.power == "" and "trophies" in data.rooms:
		data.power = new_powers[0]
	data.breach = {}
	return Bargain.split(pot, _weights())[0]

func escape() -> void:
	if over:
		return
	if carrying:
		# You did not beat the boss, but the core is worth something.
		pot += roundi(BOUNTY * 0.5 * pay)
	var share := _settle()
	if won:
		save.data.escapes += 1
	Dive.paint(save.data, won)
	_end(share)

## Deeper instead of home. What you carry waits in the submarine, on this day or another one.
func dive() -> void:
	if over or not done:
		return
	var share := _settle()
	Dive.paint(save.data, false)
	over = true
	save.data.dive = Dive.tidy({offer = Dive.below(breach, save.data.bosses), pot = share, chips = chips.duplicate(), blacks = blacks.duplicate(), deals = deals.duplicate(),
		level = level, surge = surge, health = player.health, guns = player.guns.map(_gun_id), held = player.held, kills = kills_above + kills,
		time = above_time(), best = moments.best, banked = banked + Dive.finished(depth, clock.left)})
	save.store()

func die() -> void:
	if over:
		return
	save.data.hurt = crew.filter(func(c): return c.down).map(func(c): return c.crew_id)
	_end(int(Bargain.split(pot, _weights())[0] * 0.5))
	save.die(chips)

func _end(salvage: int) -> void:
	over = true
	var score := Dive.score(pot, kills_above + kills, level, banked + (Dive.finished(depth, clock.left) if won else 0))
	result = {won = won, left = can_leave() and player.alive, salvage = salvage, pot = pot, shares = _weights().size(), kills = kills_above + kills, level = level,
		time = above_time(), score = score, powers = new_powers, pets = new_pets, depth = depth,
		chips = chips.duplicate(), blacks = blacks.duplicate(), best = moments.best, killer = killer if not player.alive else ""}
	save.data.salvage += salvage
	Dive.note_daily(save, breach.get("daily", ""), score, won, result.time, depth)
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
				say(Lang.t("The pipes in %s are bursting. Get out from under them") % Lang.t(city.room_at(Vector3(city.leak.get_center().x, 1, city.leak.get_center().y))), Color(0.6, 1, 0.3))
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
			blast(strike.at, 8, 55, null, false, 1.0, true)
			if over:
				return

var bolts_from_above: Array[Dictionary] = []
