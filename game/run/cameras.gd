class_name Cameras
extends RefCounted
## The cameras on their posts. One that sees you long enough rings the alarm.
## You can shoot it, sneak past it, or take it over at its box, and then it watches the others for you.

const FAR := 13.0
## The cosine of how far from its middle it still sees something.
const WIDE := 0.9
const NEEDS := 1.5
const RED := Color(1, 0.16, 0.12)
const YELLOW := Color(1, 0.75, 0.1)
const GREEN := Color(0.25, 1, 0.55)
const HEAD := 3.62
const PRICE := 4

var run: Run

func _init(where: Run) -> void:
	run = where

func all() -> Array[Item]:
	return run.items.filter(func(item): return item.kind == "camera")

static func eye(item: Item) -> Vector3:
	return item.position + Vector3.UP * HEAD

## Whether it is looking for you now.
func hunts(item: Item) -> bool:
	return not item.mine and not run.alarm_cut and item.rest <= 0

## Where it looks: it turns slowly from side to side, and follows you once it has seen something.
func way(item: Item) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.RIGHT, item.look.get_meta("pitch", -0.45)).rotated(Vector3.UP, item.rotation.y + item.look.get_meta("yaw", PI))

func sees_you(item: Item) -> bool:
	var player := run.player
	var from := eye(item)
	var gap := player.chest() - from
	return player.alive and not player.puppet and not run.under_water() and gap.length() < FAR and gap.normalized().dot(way(item)) > WIDE and run.city.sees(from + gap.normalized() * 0.5, player.chest())

func tick(delta: float) -> void:
	for item in all():
		item.rest -= delta
		var found := hunts(item) and not run.quiet and sees_you(item)
		if found:
			# Low and slow is harder to see.
			item.notice += delta / NEEDS * (0.45 if run.player.low > 0.5 else 1.0)
			item.beep -= delta
			if item.beep <= 0:
				item.beep = lerpf(0.42, 0.1, item.notice)
				Sfx.play("spot", eye(item), 1, 0.9 + 0.5 * item.notice)
		else:
			item.notice = maxf(0, item.notice - delta / 2.5)
			item.beep = 0
		if item.notice >= 1:
			item.notice = 0
			item.rest = 30
			run.ring_alarm(run.player.place, "A camera saw you", [4 + 1.2 * run.clock.danger(), 3 + run.clock.danger()])
		if item.mine:
			for body in run.bodies:
				if body.side() != "diver" and body.alive and body.position.distance_to(item.position) < 24 and run.city.sees(eye(item) + Vector3.UP * 0.1, body.chest()):
					body.marked = 3
		_show(item, delta, found)

func _show(item: Item, delta: float, found: bool) -> void:
	var look := item.look
	var on := item.mine or hunts(item)
	var yaw: float = PI + 1.15 * sin(run.clock.left * 0.45 + item.position.x)
	var pitch := -0.45
	if found:
		var gap := run.player.chest() - eye(item)
		yaw = atan2(-gap.x, -gap.z) - item.rotation.y
		pitch = atan2(gap.y, Vector2(gap.x, gap.z).length())
	elif not on:
		yaw = look.get_meta("yaw", PI)
		pitch = -1.1
	look.set_meta("yaw", lerp_angle(look.get_meta("yaw", PI), yaw, minf(1, (5 if found else 1.6) * delta)))
	look.set_meta("pitch", lerpf(look.get_meta("pitch", -0.45), pitch, minf(1, 3 * delta)))
	var head: Node3D = look.find_child("head", true, false)
	head.rotation = Vector3(look.get_meta("pitch"), look.get_meta("yaw"), 0)
	var ink := GREEN if item.mine else (RED if found or run.alarm_left > 0 else YELLOW)
	var cone: MeshInstance3D = look.find_child("cone", true, false)
	cone.visible = on
	var paint: ShaderMaterial = cone.material_override
	paint.set_shader_parameter("ink", ink)
	paint.set_shader_parameter("much", 0.11 + 0.14 * item.notice)
	var lamp: SpotLight3D = look.find_child("lamp", true, false)
	lamp.visible = on
	lamp.light_color = ink

## A bullet that goes through its head. Returns how far away that was, or -1.
func hit(from: Vector3, along: Vector3, most: float) -> float:
	for item in all():
		if item.mine:
			continue
		var gap := eye(item) - from
		var far := gap.dot(along)
		if far > 0 and far < most and (gap - along * far).length() < 0.36:
			_break(item)
			return far
	return -1

## A blast breaks every camera that it reaches.
func hit_around(at: Vector3, size: float) -> void:
	for item in all():
		if not item.mine and eye(item).distance_to(at) < size and run.city.sees(at, eye(item)):
			_break(item)

func _break(item: Item) -> void:
	var at := eye(item)
	run.fx.burst(at, Color(1, 0.8, 0.4), 22)
	run.fx.rays(at, Color(1, 0.7, 0.3), 7, 1.2)
	Sfx.play("smash", at)
	var before := run.pot
	run.gain_salvage(PRICE)
	run.loot.spill(at, run.pot - before, 3)
	var look := item.look
	_dark(look)
	var head: Node3D = look.find_child("head", true, false)
	var yaw := head.rotation.y
	run._leave_husk(item)
	head.rotation = Vector3(-1.25, yaw, 0.35)
	run.remove_item(item)

func _dark(look: Node3D) -> void:
	for part in ["cone", "lamp"]:
		look.find_child(part, true, false).visible = false

func take(item: Item) -> void:
	item.mine = true
	item.notice = 0
	Models.dress(item.look, GREEN, GREEN)
	run.fx.ring(item.position, 6, GREEN, 0.7)
	run.say("This camera is yours. It marks enemies, and you hit marked ones 25% harder", GREEN)
