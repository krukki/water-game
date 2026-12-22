class_name Hud
extends Control
## What you see on top of a Breach. Everything is drawn from the run's current state.

const DIM := Color(0.02, 0.05, 0.07, 0.62)
const EDGE := Color(0.25, 0.95, 0.9)
const SOFT := Color(0.75, 0.85, 0.88)

var run: Run
var messages: Array[Dictionary] = []
var show_build := false
var font: Font

func watch(which: Run) -> void:
	run = which
	font = Menu.the_font()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	run.said.connect(say)

func say(text: String, colour: Color) -> void:
	messages.append({text = text, colour = colour, left = 6.0})
	if messages.size() > 6:
		messages.pop_front()

## Breaks a message between words so that it never reaches the clock.
static func break_lines(text: String) -> PackedStringArray:
	var lines := PackedStringArray([""])
	for word in text.split(" "):
		if lines[-1].length() + word.length() > 50:
			lines.append(word)
		else:
			lines[-1] = (lines[-1] + " " + word) if lines[-1] else word
	return lines

func _process(delta: float) -> void:
	for each in messages:
		each.left -= delta
	messages = messages.filter(func(m): return m.left > 0)
	show_build = Input.is_physical_key_pressed(KEY_TAB)
	queue_redraw()

func _text(at: Vector2, words: String, size := 16, colour := Color.WHITE, align := 0) -> float:
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	at.x -= wide * align / 2.0
	draw_string(font, at + Vector2(1, 2), words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.75 * colour.a))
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
		var gap := 5 + run.player.kick.length() * 3 + clampf(run.player.moved, 0, 7)
		for way in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			draw_line(middle + way * gap, middle + way * (gap + 7), Color(0, 0, 0, 0.6), 4)
			draw_line(middle + way * gap, middle + way * (gap + 7), Color(0.9, 1, 0.95), 2)
	if show_build:
		_draw_build()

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
	spot = spot.clamp(edge, size - Vector2(50, 150))
	draw_colored_polygon([spot + Vector2(0, -9), spot + Vector2(8, 0), spot + Vector2(0, 9), spot + Vector2(-8, 0)], Color(0, 0, 0, 0.6))
	draw_colored_polygon([spot + Vector2(0, -6), spot + Vector2(5, 0), spot + Vector2(0, 6), spot + Vector2(-5, 0)], colour)
	_text(spot + Vector2(0, 26), "%s %dm" % [word, at.distance_to(run.player.position)] if word else "%dm" % at.distance_to(run.player.position), 13, colour, 1)

func _draw_damage() -> void:
	var player := run.player
	var fresh := clampf(1 - player.since_hurt * 2, 0, 1)
	var low := clampf(1 - player.health / player.max_health * 3, 0, 1) * (0.5 + 0.2 * sin(run.clock.elapsed() * 5))
	var red := maxf(fresh * 0.55, low * 0.6)
	if red > 0:
		for i in 6:
			draw_rect(Rect2(Vector2.ONE * i * 9, size - Vector2.ONE * i * 18), Color(0.9, 0.08, 0.1, red * (1 - i / 6.0)), false, 9)
	if player.blind > 0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.5, 0.25, 0.7, minf(0.45, player.blind)))
	if run.water - player.position.y > 1.55:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0.2, 0.25, 0.35))

func _draw_top() -> void:
	var clock := run.clock
	var hot := clock.left < 180
	draw_rect(Rect2(size.x / 2 - 84, 10, 168, 62), DIM)
	_text(Vector2(size.x / 2, 46), clock.text(), 34, Color(1, 0.35, 0.3) if hot else Color.WHITE, 1)
	var danger := clock.danger() * run.build.of("danger")
	for i in 5:
		_bar(Rect2(size.x / 2 - 60 + i * 24, 56, 22, 9), danger - i, Color(1, 0.75 - i * 0.14, 0.25))
	var goal := ""
	if run.can_leave():
		goal = "Get back to the submarine"
	elif run.guard_left > 0:
		goal = "Hold this place: %d s" % ceili(run.guard_left)
	elif run.boss and run.boss.alive:
		goal = "Beat %s" % run.boss.title
	else:
		goal = "%s   %d left" % [Data.OBJECTIVES[run.breach.objective].name, run.goals_left()]
	_text(Vector2(size.x / 2, 94), goal, 17, Color(1, 0.85, 0.45), 1)
	if clock.water_warning():
		_text(Vector2(size.x / 2, 116), "WATER RISING", 15, Color(0.4, 0.8, 1), 1)
	if run.boss and run.boss.alive:
		_bar(Rect2(size.x / 2 - 260, 126, 520, 16), run.boss.health / run.boss.max_health, run.boss.glow)
		_text(Vector2(size.x / 2, 160), run.boss.title, 17, run.boss.glow, 1)
	var y := 34.0
	for each in messages:
		for line in break_lines(each.text):
			_text(Vector2(20, y), line, 16, Color(each.colour, minf(1, each.left)))
			y += 22
	_text(Vector2(size.x - 20, 34), "Salvage %d" % run.pot, 19, Color(1, 0.85, 0.4), 2)
	if run.allies:
		_text(Vector2(size.x - 20, 56), "shared with %s" % ", ".join(run.allies.map(func(a): return a.title)), 14, SOFT, 2)
	if run.event != "calm":
		_text(Vector2(size.x - 20, 78), Data.EVENTS[run.event].name, 14, Color(0.6, 1, 0.35) if run.acid else Color(1, 0.7, 0.4), 2)

func _draw_bottom() -> void:
	var player := run.player
	var base := size.y - 26
	_bar(Rect2(20, base - 22, 270, 24), player.health / player.max_health, Color(0.3, 0.9, 0.55) if player.health > player.max_health * 0.35 else Color(1, 0.3, 0.25))
	_text(Vector2(30, base - 4), "%d / %d" % [ceili(player.health), player.max_health], 17)
	_bar(Rect2(20, base - 36, 270, 10), run.surge / run.surge_needed() if run.level < Run.MOST_LEVELS else 1.0, Color(1, 0.85, 0.35))
	_text(Vector2(20, base - 42), "SURGE %d" % run.level, 14, Color(1, 0.88, 0.45))
	_text(Vector2(290, base - 42), "CHIPS %d/%d  [Tab]" % [run.chips.size(), run.build.of("chip_slots")], 14, EDGE, 2)
	var gun := player.gun()
	_text(Vector2(size.x - 20, base - 2), "%s" % gun.data.name, 16, SOFT, 2)
	_text(Vector2(size.x - 20, base - 26), "RELOADING" if gun.reloading > 0 else "%d / %d" % [gun.ammo, gun.data.magazine], 32, Color(1, 0.6, 0.3) if gun.ammo * 4 <= gun.data.magazine else Color.WHITE, 2)
	var abilities := [["AUTO", Data.HACKS[run.save.data.hack].name, run.hack_wait]]
	abilities.append(["Q", "Possess", run.possess_wait])
	if run.save.data.helper == "turret":
		abilities.append(["F", "Turret", run.turret_wait])
	if run.save.data.power:
		abilities.append(["G", Data.POWERS[run.save.data.power].name, run.power_wait])
	for friend in run.crew:
		abilities.append(["C", friend.title, INF if friend.down else friend.order_wait])
	var x := size.x / 2 - abilities.size() * 52
	for each in abilities:
		var ready: bool = each[2] <= 0
		draw_rect(Rect2(x + 2, base - 34, 100, 38), DIM)
		if ready:
			draw_rect(Rect2(x + 2, base - 34, 100, 38), Color(EDGE, 0.6), false, 1)
		_text(Vector2(x + 52, base - 18), each[1].substr(0, 13), 12, Color.WHITE if ready else Color(0.55, 0.62, 0.65), 1)
		_text(Vector2(x + 52, base - 1), "[%s]" % each[0] if ready else ("DOWN" if each[2] == INF else "%d s" % ceili(each[2])), 13, EDGE if ready else Color(0.6, 0.65, 0.7), 1)
		x += 104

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
	draw_rect(box, Color(0.02, 0.05, 0.07, 0.9))
	draw_rect(box, EDGE, false, 2)
	_text(box.position + Vector2(18, 30), "YOUR CHIPS AND DEALS", 18, EDGE)
	for i in rows.size():
		_text(box.position + Vector2(18, 58 + i * 24), "%s: %s" % [rows[i][0], rows[i][1]], 15, rows[i][2])
