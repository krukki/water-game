class_name Helper
extends Body
## A turret or a drone. They shoot by themselves.

var drone := false
var life := 45.0
var wait := 0.0
var think := 0.0
var target: Body
var tiny := false
## A decoy does not shoot. It only draws enemies.
var decoy := false
var angle := 0.0

func tick(delta: float) -> void:
	super(delta)
	life -= delta
	wait -= delta
	think -= delta
	if life <= 0:
		run.remove(self)
		return
	if think <= 0:
		think = 0.3
		_notice()
	if drone:
		angle += delta * 1.4
		position = position.lerp(run.player.position + Vector3(cos(angle) * 1.6, 2.1 + sin(angle * 2) * 0.2, sin(angle) * 1.6), minf(1, 5 * delta))
		place = position
	else:
		position = Vector3(place.x, maxf(place.y, run.water - 0.5), place.z)
	if not decoy and target and is_instance_valid(target) and target.alive:
		turn_to(target.position)
		rotation.y = heading
		if wait <= 0:
			_shoot()
	show_pose(delta)

func aiming_at() -> Body:
	return target if not decoy and target and is_instance_valid(target) and target.alive else null

func _notice() -> void:
	target = null
	var best := 14.0 if tiny else 20.0
	var wanted := run.player.last_hit
	if wanted and is_instance_valid(wanted) and wanted.alive and run.hostile(self, wanted) and wanted.position.distance_to(position) < best + 6 and run.city.sees(chest(), wanted.chest()):
		target = wanted
		return
	for other in run.bodies:
		if other.alive and not other.down and run.hostile(self, other):
			var gap := other.position.distance_to(position)
			if gap < best and run.city.sees(chest(), other.chest()):
				best = gap
				target = other

func _shoot() -> void:
	var rate := 1.0 if drone else run.build.of("turret_rate") + (run.build.of("overwatch") if target == run.player.last_hit else 0.0)
	wait = (0.55 if drone else 0.28) / rate
	var power := (5.0 if tiny else 9.0) * (1 + 0.09 * run.level)
	look.recoil()
	run.fx.tracer(chest(), target.chest(), glow)
	target.hurt(power, self)
	Sfx.play("tick", position, 0.35)

func pull() -> float:
	return 6.0 if decoy else 0.8

func wet() -> bool:
	return false

func fall(from: Body) -> void:
	run.fx.burst(position, glow, 14)
	super(from)
