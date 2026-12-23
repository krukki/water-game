class_name MineCrab
extends Enemy
## It runs at whoever it is after and blows up, whoever stands around it.

const FUSE := 0.6
const SIZE := 4.2
## Its blast hurts the others of the city this much more than it hurts divers.
const FRIENDS := 2.4

var fuse := -1.0
var beep := 0.0

func wake() -> void:
	if not awake:
		Sfx.play("mine", position)
	awake = true

func _fight(delta: float) -> void:
	look.raising = fuse >= 0
	var gap := target.position.distance_to(position)
	if gap < 14 or fuse >= 0:
		beep -= delta
		if beep <= 0:
			beep = clampf(gap / 26, 0.08, 0.5)
			Sfx.play("mine", position, 1, 1.3 if gap < 5 else 1.0)
			look.blink = 1
	if fuse >= 0:
		fuse -= delta
		if fuse <= 0:
			hurt(health + 1, self)
		return
	if gap < reach + target.radius and absf(target.position.y - position.y) < 2:
		fuse = FUSE
		beep = 0
		return
	go_to(target.place, delta, 0.6)
	_spread_out(delta)
