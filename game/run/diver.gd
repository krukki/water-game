class_name Diver
extends Body
## Another diver played by the game: a rival, an ally, a prisoner, a ghost or one of your crew.

## For the nameless ones: what they are like, a key of Data.INVADERS.
var temper := ""
var crew_id := ""
var level := 0
var joined_at := 0.0
var gun: Gun
var build: Build
var target: Body
var think := 0.0
var follow := true
var order_wait := 0.0
var refused := 0.0
var errand: Item
var chips: Array = []
var ghost := false
var greeted := false
var spite := 0.0
var bleed := 0.0
## Whether someone helps them up in this step.
var tended := false
var tended_last := false

func setup(level_now: int, gun_id: String) -> void:
	level = level_now
	build = Build.new([], [], [], [], level)
	max_health = build.of("max_health") + (20 if crew_id else 45)
	health = max_health
	speed = 7.4
	gun = Gun.new(Data.GUNS[gun_id])

func pull() -> float:
	return 1.8 if crew_id == "breacher" else 1.0

func tick(delta: float) -> void:
	super(delta)
	order_wait = maxf(0, order_wait - delta)
	refused = maxf(0, refused - delta)
	gun.tick(delta, build)
	gun.let_go = true
	think -= delta
	if think <= 0:
		think = 0.4
		_notice()
	if down:
		settle(delta)
		return
	if stun <= 0:
		var fighting := target != null and target.alive
		if fighting:
			_shoot()
		_move(delta, target != null and target.alive)
	if crew_id:
		_help(delta)
	settle(delta)

func _notice() -> void:
	target = null
	var best := 34.0
	for other in run.bodies:
		if not other.alive or other.down or not run.hostile(self, other):
			continue
		var gap := other.position.distance_to(position)
		if gap < best and run.city.sees(chest(), other.chest()):
			best = gap
			target = other

func _shoot() -> void:
	turn_to(target.position)
	if position.distance_to(target.position) > gun.data.range:
		return
	# Aim gets better with level, but is never perfect.
	var off := run.scatter(maxf(0.25, 1.1 - 0.06 * level) + moved_by(target))
	var before := gun.ammo
	gun.pull(run, self, chest(), (target.chest() + off - chest()).normalized(), build, 0.3)
	if gun.ammo != before:
		look.recoil()
		run.fx.burst(look.muzzle(), Color(1, 0.8, 0.35), 2)

func aiming_at() -> Body:
	return target if target and is_instance_valid(target) and target.alive else null

func moved_by(other: Body) -> float:
	return minf(other.moved, 8) * 0.07

func _move(delta: float, fighting: bool) -> void:
	if side() == "diver" or crew_id:
		if follow:
			go_to(run.player.place, delta, 5.0 if fighting else 3.5)
		return
	if fighting and position.distance_to(target.position) < 14 and target is not Player:
		return
	if team == "hunter" or ghost:
		if position.distance_to(run.player.position) > gun.data.range * 0.4 or target == null:
			go_to(run.player.place, delta, 6.0 if target else 1.5)
		return
	if fighting:
		return
	if errand == null or errand.done or not is_instance_valid(errand):
		errand = run.errand_for(self)
	if errand and go_to(errand.position, delta, 1.8):
		run.work(errand, self, delta)

func _help(delta: float) -> void:
	match crew_id:
		"stitcher":
			if position.distance_to(run.player.position) < 14:
				run.player.heal(1.3 * delta)
		"tinker":
			for helper in run.turrets:
				helper.heal(5 * delta)
				helper.life += delta * 0.4
		"siren":
			for other in run.bodies:
				if other is Enemy and other.place.distance_to(place) < 9:
					other.slowed = maxf(other.slowed, 0.3)
		"ghostwire":
			spite += delta
			if spite > 11 and target is Enemy:
				spite = 0
				run.shock(target, 24 + 4 * run.level, self, 1)

## What this crew member does when ordered.
func order() -> bool:
	if order_wait > 0 or down:
		return false
	order_wait = Data.CREW[crew_id].cooldown
	var near := run.enemies_near(run.player.place, 22)
	match crew_id:
		"ghostwire":
			for other in near.slice(0, 4):
				run.turn(other, 9)
		"breacher":
			var at: Vector3 = near[0].place if near else run.player.place + run.player.facing() * 9
			run.blast(at, 6, 90 + 14 * run.level, self)
		"stitcher":
			run.player.heal(55)
			for friend in run.crew:
				run.revive(friend)
				friend.heal(80)
			run.fx.ring(run.player.place, 6, Color(0.5, 1, 0.5), 0.6)
		"tinker":
			run.place_turret(run.in_front(place, facing(), 1.5), true)
		"siren":
			run.lure(run.in_front(run.player.place, run.player.facing(), 14), 7)
		"magpie":
			for item in run.items:
				if item.kind in ["chest", "crate", "creature", "idol", "bench", "chip"]:
					item.marked = 60
	run.say("%s: %s" % [Lang.t(title), Lang.t(["On it.", "Watch this.", "Consider it done."][run.rng.randi() % 3])], glow)
	return true

func soften(amount: float, from: Body, _head: bool) -> float:
	if crew_id == "breacher":
		amount *= 0.55
	if from and from.side() == "diver" and team == "rival":
		run.provoke(self)
	return amount * (0.5 if crew_id else 0.7)

func fall(from: Body) -> void:
	if crew_id:
		down = true
		health = 0
		run.say(Lang.t("%s is down") % Lang.t(title), Color(1, 0.4, 0.4))
		return
	super(from)
