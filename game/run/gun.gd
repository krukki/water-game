class_name Gun
## A gun in someone's hands.

var data: Dictionary
var ammo: int
var wait := 0.0
var reloading := 0.0
## Shots in a row. The recoil pattern depends on it, so that it can be learned.
var streak := 0
var calm := 0.0
var let_go := true
## How many rounds fit into a magazine now.
var most: int
## Shots since the last one that fired twice.
var since_echo := 0

func _init(from: Dictionary) -> void:
	data = from
	most = data.magazine
	ammo = most

func quirk() -> String:
	return data.get("quirk", "")

func tick(delta: float, build: Build) -> void:
	var fits := maxi(1, roundi(data.magazine * build.of("magazine")))
	if fits != most:
		# A larger magazine comes with its new rounds.
		ammo = clampi(ammo + maxi(0, fits - most), 0, fits)
		most = fits
	wait -= delta
	calm += delta
	if calm > 0.35:
		streak = 0
	if reloading > 0:
		reloading -= delta * maxf(0.3, build.of("reload"))
		if reloading <= 0:
			ammo = most

func reload() -> void:
	if reloading <= 0 and ammo < most:
		reloading = data.reload

## How far shots stray, in degrees. moving and aiming go from 0 to 1.
func width(_build: Build, moving: float, aiming: float) -> float:
	return data.spread * (1 + 0.9 * moving) * lerpf(1.0, 0.75 if data.pellets > 3 else 0.35, aiming)

## Returns the kick to apply to the view, or zero if it did not fire.
func pull(run: Run, who: Body, from: Vector3, way: Vector3, build: Build, moving: float, aiming := 0.0) -> Vector2:
	if wait > 0 or reloading > 0 or (not data.automatic and not let_go):
		return Vector2.ZERO
	if ammo <= 0:
		if who is Player:
			Sfx.play("dry")
		reload()
		return Vector2.ZERO
	let_go = false
	ammo -= 1
	wait = 1.0 / (data.rate * build.of("fire_rate"))
	calm = 0
	streak += 1
	var spread: float = width(build, moving, aiming) * (6.0 if who.blind > 0 else 1.0)
	since_echo += 1
	var twice := who is Player and build.of("echo") > 0 and since_echo >= maxi(2, 6 - int(build.of("echo")))
	if twice:
		since_echo = 0
		Sfx.play("echo")
	for pellet in data.pellets * (2 if twice else 1):
		var off := deg_to_rad(spread) * sqrt(run.rng.randf())
		var turn := run.rng.randf() * TAU
		var across := way.cross(Vector3.UP).normalized()
		var above := across.cross(way)
		run.bullet(who, from, (way + (across * cos(turn) + above * sin(turn)) * off).normalized(), self, build)
	# Two guns strapped together sound like both.
	for id in run._gun_id(self).split("+"):
		if who is Player:
			Sfx.play("shot_" + id)
		else:
			Sfx.play("shot_" + id, from, 0.6)
	if ammo == 0:
		reload()
	var climb := minf(streak, 9) / 9.0
	return Vector2(sin(streak * 0.55) * climb * 0.7, 0.55 + 0.45 * climb) * data.kick * maxf(0.2, build.of("recoil")) * (1 - 0.25 * aiming)
