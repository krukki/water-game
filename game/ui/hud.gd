class_name Hud
extends Control
## What you see on top of a Breach. Everything is drawn from the run's current state.

const DIM := Color(0.02, 0.025, 0.08, 0.7)
const EDGE := Color(0.2, 0.95, 1)
const PINK := Color(1, 0.3, 0.65)
const SOFT := Color(0.75, 0.85, 0.88)

var run: Run
var messages: Array[Dictionary] = []
var show_build := false
var font: Font
var visor: Visor
var last_yaw := 0.0
var shown_health := 0.0

func watch(which: Run) -> void:
	run = which
	shown_health = run.player.health
	font = Menu.the_font()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	run.said.connect(say)
	# The glass lies under the words, which are projected on it.
	visor = Visor.new()
	visor.show_behind_parent = true
	add_child(visor)

## From a screen of 1280 by 720 to the real one.
func spot(x: float, y: float) -> Vector2:
	return Vector2(x * size.x / 1280.0, y * size.y / 720.0)

func big(points: float) -> int:
	return roundi(points * size.y / 720.0)

func say(text: String, colour: Color) -> void:
	messages.append({text = text, colour = colour, left = 6.0})
	if messages.size() > 6:
		messages.pop_front()

## Breaks a message between words so that it never reaches the clock.
static func break_lines(text: String) -> PackedStringArray:
	var lines := PackedStringArray([""])
	for word in text.split(" "):
		if lines[-1].length() + word.length() > 40:
			lines.append(word)
		else:
			lines[-1] = (lines[-1] + " " + word) if lines[-1] else word
	return lines

func _process(delta: float) -> void:
	for each in messages:
		each.left -= delta
	messages = messages.filter(func(m): return m.left > 0)
	show_build = Input.is_physical_key_pressed(KEY_TAB)
	if run and run.player:
		_animate(delta)
	queue_redraw()

func _animate(delta: float) -> void:
	var player := run.player
	var hurt := clampf(1 - player.since_hurt * 3, 0, 1)
	var turned := wrapf(player.yaw - last_yaw, -PI, PI) / maxf(delta, 0.001)
	last_yaw = player.yaw
	visor.live(delta, player.health / player.max_health, player.since_hurt, turned * 0.2, run.under_water())
	# A little larger than the screen, so that a shake never shows its edge.
	visor.size = size
	visor.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * hurt * 5 * float(run.save.data.settings.shake)
	shown_health = lerpf(shown_health, player.health, minf(1, 12 * delta))

func _text(at: Vector2, words: String, size := 16, colour := Color.WHITE, align := 0) -> float:
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	at.x -= wide * align / 2.0
	draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(4, size / 3), Color(0.05, 0.02, 0.1, 0.9 * colour.a))
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)
	return wide

func _bar(box: Rect2, part: float, colour: Color) -> void:
	draw_rect(box, DIM)
	draw_rect(Rect2(box.position + Vector2(2, 2), Vector2((box.size.x - 4) * clampf(part, 0, 1), box.size.y - 4)), colour)

func _draw() -> void:
	if run == null or run.player == null:
		return
	var middle := size / 2
	_draw_world()
	_draw_damage()
	_draw_top()
	_draw_bottom()
	_draw_focus(middle)
	if run.player.puppet or run.player.camera_spot:
		_text(Vector2(middle.x, 120), "%s   %.0f s   [Q] let go" % ["CAMERA" if run.player.camera_spot else "POSSESSING", run.player.puppet_left], 20, Color(0.4, 1, 0.6), 1)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.9, 0.5, 0.06))
	if not run.over:
		_draw_aim(middle)
	if show_build:
		_draw_build()

func _draw_aim(middle: Vector2) -> void:
	var wide := 7.0 + run.player.kick.length() * 3 + clampf(run.player.moved, 0, 9) * 0.6
	if run.player.gun().data.pellets > 3:
		wide += 9
	var colour := EDGE
	draw_arc(middle, wide, 0, TAU, 28, Color(0, 0, 0, 0.55), 4.5, true)
	draw_arc(middle, wide, 0, TAU, 28, colour, 2.2, true)
	draw_circle(middle, 2.6, Color(0, 0, 0, 0.6))
	draw_circle(middle, 1.7, Color(1, 0.95, 0.8))
	if run.fx.hit > 0 or run.fx.kill > 0:
		var far := wide + 5 + (10 * run.fx.kill * 4 if run.fx.kill > 0 else 0.0)
		var mark := Color(1, 0.25, 0.15) if run.fx.kill > 0 else (Color(1, 0.8, 0.2) if run.fx.hit_head else Color.WHITE)
		for way in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(middle + way * far * 0.7, middle + way * (far * 0.7 + 7), mark, 3 if run.fx.kill > 0 else 2)

func _place(at: Vector3) -> Vector2:
	if run.eye.is_position_behind(at):
		return Vector2(-9999, 0)
	return run.eye.unproject_position(at)

func _draw_world() -> void:
	for each in run.fx.numbers:
		var at := _place(each.at)
		if at.x > -999:
			_text(at, each.text, 24 if each.head else 17, Color(1, 0.75, 0.2, each.left * 1.6) if each.head else Color(1, 1, 1, each.left * 1.6), 1)
	var sight := run.build.of("sight")
	for body in run.bodies:
		if body is Enemy and body.alive:
			var gap := body.position.distance_to(run.player.position)
			if body.marked > 0 or gap < sight:
				var at := _place(body.chest())
				if at.x > -999:
					var half := clampf(130 / maxf(gap, 1), 4, 22)
					draw_polyline([at + Vector2(0, -half), at + Vector2(half, 0), at + Vector2(0, half), at + Vector2(-half, 0), at + Vector2(0, -half)], Color(body.glow, 0.8), 2)
		elif body is Diver and body.alive:
			var at := _place(body.position + Vector3.UP * 2.3)
			var gap := body.position.distance_to(run.player.position)
			if at.x > -999 and (gap < 40 or body.team == "diver"):
				var state: String = {"rival": "?", "hunter": "HOSTILE", "diver": ""}[body.team]
				_text(at, ("%s DOWN" % body.title) if body.down else ("%s %s" % [body.title, state]).strip_edges(), 14, Color(1, 0.35, 0.3) if body.team == "hunter" or body.down else body.glow, 1)
				_bar(Rect2(at + Vector2(-26, 5), Vector2(52, 6)), body.health / body.max_health, body.glow)
	for item in run.items:
		var target := (item.goal and run.guard_left <= 0 and run.usable(item)) or (item.kind == "dock" and run.can_leave()) or item.marked > 0 or (item.kind == "bomb" and item.active)
		if target:
			_marker(item.position + Vector3.UP * 1.6, Color(1, 0.8, 0.3) if item.goal or item.kind == "dock" else EDGE, "%d s" % ceili(item.clock) if item.kind == "bomb" and item.active else "")
	if run.guard_left > 0:
		_marker(run.guard_spot + Vector3.UP * 2, Color(1, 0.4, 0.3), "HOLD")
	if run.boss and run.boss.alive:
		_marker(run.boss.position + Vector3.UP * (run.boss.tall + 0.6), run.boss.glow, "")

func _marker(at: Vector3, colour: Color, word: String) -> void:
	var spot := run.eye.unproject_position(at)
	var behind := run.eye.is_position_behind(at)
	var edge := Vector2(50, 90)
	if behind:
		spot = Vector2(size.x - spot.x, size.y - 100)
	spot = spot.clamp(edge, size - Vector2(50, 190))
	draw_colored_polygon([spot + Vector2(0, -9), spot + Vector2(8, 0), spot + Vector2(0, 9), spot + Vector2(-8, 0)], Color(0, 0, 0, 0.6))
	draw_colored_polygon([spot + Vector2(0, -6), spot + Vector2(5, 0), spot + Vector2(0, 6), spot + Vector2(-5, 0)], colour)
	_text(spot + Vector2(0, 26), "%s %dm" % [word, at.distance_to(run.player.position)] if word else "%dm" % at.distance_to(run.player.position), 13, colour, 1)

func _draw_damage() -> void:
	var player := run.player
	if player.blind > 0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.5, 0.25, 0.7, minf(0.45, player.blind)))
	if run.under_water():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0.35, 0.42, 0.16))

func _draw_top() -> void:
	var clock := run.clock
	var hot := clock.left < 180
	_text(spot(640, 50), clock.text(), big(34), Color(1, 0.25, 0.35) if hot else Color(0.85, 0.97, 1), 1)
	# One bar for each step of danger, like the depth scale of a diver.
	var danger := clock.danger() * run.build.of("danger")
	for i in 5:
		var full := clampf(danger - i, 0, 1)
		var bar := Rect2(spot(640 + (i - 2.5) * 34 + 3, 60), spot(28, 5))
		draw_rect(bar, Color(0.1, 0.12, 0.2, 0.85))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * full, bar.size.y)), EDGE.lerp(Color(1, 0.1, 0.4), i / 4.0))
	var goal := ""
	if run.can_leave():
		goal = "Get back to the submarine"
	elif run.guard_left > 0:
		goal = "Hold this place: %d s" % ceili(run.guard_left)
	elif run.boss and run.boss.alive:
		goal = "Beat %s" % run.boss.title
	else:
		goal = "%s   %d left" % [Data.OBJECTIVES[run.breach.objective].name, run.goals_left()]
	_text(spot(640, 88), goal, big(17), PINK, 1)
	if clock.water_warning():
		_text(spot(640, 109), "WATER RISING", big(16), Color(0.4, 0.85, 1), 1)
	if run.boss and run.boss.alive:
		var box := Rect2(spot(400, 120), spot(480, 14))
		draw_rect(box.grow(3), run.boss.glow, false, 2)
		draw_rect(box, Color(0.06, 0.03, 0.05))
		draw_rect(Rect2(box.position, Vector2(box.size.x * clampf(run.boss.health / run.boss.max_health, 0, 1), box.size.y)), run.boss.glow)
		draw_rect(Rect2(box.position, Vector2(box.size.x * clampf(run.boss.health / run.boss.max_health, 0, 1), box.size.y * 0.35)), Color(1, 1, 1, 0.35))
		_text(spot(640, 154), run.boss.title, big(18), run.boss.glow, 1)
	var y := 70.0
	for each in messages:
		for line in break_lines(each.text):
			_text(spot(78, y), line, big(16), Color(each.colour, minf(1, each.left)))
			y += 22
	_text(spot(1200, 66), "Salvage %d" % run.pot, big(20), Color(1, 0.8, 0.35), 2)
	if run.allies:
		_text(spot(1200, 88), "shared with %s" % ", ".join(run.allies.map(func(a): return a.title)), big(14), SOFT, 2)
	if run.event != "calm":
		_text(spot(1200, 108), Data.EVENTS[run.event].name, big(15), Color(0.6, 1, 0.35) if run.acid else Color(1, 0.7, 0.4), 2)

func _draw_bottom() -> void:
	var player := run.player
	# Health on the left, rounds on the right, projected on the glass.
	var left := maxi(0, ceili(shown_health / player.max_health * 100))
	_text(spot(68, 654), "HEALTH", big(13), visor.mood.lightened(0.35 if left < 40 else 0.0))
	_text(spot(120, 656), "%d%%" % left, big(40), visor.mood.lightened(0.35 if left < 40 else 0.0))
	_text(spot(100, 673), "%d of %d" % [maxi(0, ceili(shown_health)), roundi(player.max_health)], big(13), SOFT)
	var slot := Rect2(spot(66, 611), spot(190, 5))
	var part := clampf(run.surge / run.surge_needed(), 0, 1) if run.level < Run.MOST_LEVELS else 1.0
	draw_rect(slot, Color(0.1, 0.12, 0.2, 0.85))
	draw_rect(Rect2(slot.position, Vector2(slot.size.x * part, slot.size.y)), PINK)
	_text(spot(66, 604), "SURGE %d" % run.level, big(14), PINK)
	_text(spot(256, 604), "CHIPS %d/%d" % [run.chips.size(), run.build.of("chip_slots")], big(14), EDGE, 2)
	var gun := player.gun()
	var few: bool = gun.ammo * 4 <= gun.data.magazine
	var ink := Color(1, 0.2, 0.4) if few else Color(0.85, 0.97, 1)
	_text(spot(1214, 604), gun.data.name, big(16), SOFT, 2)
	if gun.reloading > 0:
		var done: float = 1 - gun.reloading / gun.data.reload
		draw_rect(Rect2(spot(1064, 611), spot(150, 5)), Color(0.1, 0.12, 0.2, 0.85))
		draw_rect(Rect2(spot(1064, 611), spot(150 * done, 5)), EDGE)
		_text(spot(1196, 652), "RELOADING", big(20), EDGE, 2)
	else:
		var wide_max := _text(spot(1196, 656), "/%d" % gun.data.magazine, big(18), SOFT, 2)
		_text(spot(1196, 656) - Vector2(wide_max + big(6), 0), str(gun.ammo), big(40), ink, 2)
		# One stroke for each round, or for each few in a long magazine.
		var strokes := mini(gun.data.magazine, 30)
		for i in strokes:
			var on: bool = i < ceili(gun.ammo * strokes / float(gun.data.magazine))
			draw_rect(Rect2(spot(1214 - (i + 1) * 150.0 / strokes, 611), Vector2(maxf(2, spot(150.0 / strokes, 0).x - 2), spot(0, 6).y)), ink if on else Color(0.1, 0.12, 0.2, 0.85))
	var abilities := [["AUTO", Data.HACKS[run.save.data.hack].name, run.hack_wait]]
	abilities.append(["Q", "Possess", run.possess_wait])
	if run.save.data.helper == "turret":
		abilities.append(["F", "Turret", run.turret_wait])
	if run.save.data.power:
		abilities.append(["G", Data.POWERS[run.save.data.power].name, run.power_wait])
	for friend in run.crew:
		abilities.append(["C", friend.title, INF if friend.down else friend.order_wait])
	var wide := minf(100, 500.0 / abilities.size())
	var x := 640 - abilities.size() * wide / 2
	for each in abilities:
		var ready: bool = each[2] <= 0
		draw_rect(Rect2(spot(x + 2, 655), spot(wide - 4, 32)), Color(0.02, 0.025, 0.07, 0.75))
		if ready:
			draw_rect(Rect2(spot(x + 2, 684), spot(wide - 4, 3)), EDGE)
		_text(spot(x + wide / 2, 668), each[1].substr(0, int(wide / 8)), big(12), Color.WHITE if ready else Color(0.55, 0.62, 0.65), 1)
		_text(spot(x + wide / 2, 682), "[%s]" % each[0] if ready else ("DOWN" if each[2] == INF else "%d s" % ceili(each[2])), big(12), EDGE if ready else Color(0.6, 0.65, 0.7), 1)
		x += wide

func _draw_focus(middle: Vector2) -> void:
	var words := ""
	var part := 0.0
	if run.offered_chip:
		var id: String = run.offered_chip.id
		draw_rect(Rect2(middle.x - 270, middle.y + 60, 540, 60 + run.chips.size() * 21), DIM)
		_text(Vector2(middle.x, middle.y + 84), "%s: %s" % [Data.CHIPS[id].name, Data.CHIPS[id].about], 16, EDGE, 1)
		_text(Vector2(middle.x, middle.y + 104), "Slots full. Press a number to swap", 14, SOFT, 1)
		for i in run.chips.size():
			_text(Vector2(middle.x - 250, middle.y + 126 + i * 21), "[%d] %s: %s" % [i + 1, Data.CHIPS[run.chips[i]].name, Data.CHIPS[run.chips[i]].about], 14)
		return
	if run.focus is Item:
		words = "[E] %s" % run.focus.label
		part = run.focus.worked / run.focus.hold
	elif run.focus is Diver:
		if run.focus.down:
			words = "[E] Pick up %s" % run.focus.title
			part = run.focus.bleed / 2
		elif run.focus.refused > 0:
			words = "%s will not talk now" % run.focus.title
		else:
			words = "[E] Offer %s a deal: finish together, split everything" % run.focus.title
	if words:
		_text(Vector2(middle.x, middle.y + 92), words, 18, Color.WHITE, 1)
		if part > 0:
			_bar(Rect2(middle.x - 90, middle.y + 104, 180, 12), part, EDGE)

func _draw_build() -> void:
	var rows := []
	for id in run.chips:
		rows.append([Data.CHIPS[id].name, Data.CHIPS[id].about, EDGE])
	for id in run.deals:
		rows.append([Data.DEALS[id].name, Data.DEALS[id].about, Color(1, 0.4, 0.7)])
	if rows.is_empty():
		rows.append(["No chips yet", "Open chests, crack the vault, and take them from elites", SOFT])
	var box := Rect2(size.x / 2 - 300, 180, 600, 50 + rows.size() * 24)
	draw_rect(box, Color(0.02, 0.025, 0.08, 0.92))
	draw_rect(box, EDGE, false, 2)
	_text(box.position + Vector2(18, 30), "YOUR CHIPS AND DEALS", 18, EDGE)
	for i in rows.size():
		_text(box.position + Vector2(18, 58 + i * 24), "%s: %s" % [rows[i][0], rows[i][1]], 15, rows[i][2])
