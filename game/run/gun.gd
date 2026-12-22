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

func _init(from: Dictionary) -> void:
	data = from
	ammo = data.magazine

func quirk() -> String:
	return data.get("quirk", "")

func tick(delta: float, build: Build) -> void:
	wait -= delta
	calm += delta
	if calm > 0.35:
		streak = 0
	if reloading > 0:
		reloading -= delta * maxf(0.3, build.of("reload"))
		if reloading <= 0:
			ammo = data.magazine

func reload() -> void:
	if reloading <= 0 and ammo < data.magazine:
		reloading = data.reload

## Returns the kick to apply to the view, or zero if it did not fire.
func pull(run: Run, who: Body, from: Vector3, way: Vector3, build: Build, moving: float) -> Vector2:
	if wait > 0 or reloading > 0 or (not data.automatic and not let_go):
		return Vector2.ZERO
	if ammo <= 0:
		reload()
		return Vector2.ZERO
	let_go = false
	ammo -= 1
	wait = 1.0 / (data.rate * build.of("fire_rate"))
	calm = 0
	streak += 1
	var spread: float = data.spread * (1 + 1.2 * moving) * (6.0 if who.blind > 0 else 1.0)
	for pellet in data.pellets:
		var off := deg_to_rad(spread) * sqrt(run.rng.randf())
		var turn := run.rng.randf() * TAU
		var across := way.cross(Vector3.UP).normalized()
		var above := across.cross(way)
		run.bullet(who, from, (way + (across * cos(turn) + above * sin(turn)) * off).normalized(), self, build)
	Sfx.play("shot_heavy" if data.pellets > 3 or data.damage > 60 else "shot", from, 0.8 if who is Player else 0.45)
	if ammo == 0:
		reload()
	var climb := minf(streak, 9) / 9.0
	return Vector2(sin(streak * 0.55) * climb * 0.7, 0.55 + 0.45 * climb) * data.kick * maxf(0.2, build.of("recoil"))
