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
var frame: TextureRect
var heart: Organ
var bullet: Organ
var last_ammo := 0
var last_yaw := 0.0
var glance := Vector2.ZERO
var shown_health := 0.0

func watch(which: Run) -> void:
	run = which
	shown_health = run.player.health
	font = Menu.the_font()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	run.said.connect(say)
	# The frame lies under the words that this node draws.
	frame = TextureRect.new()
	frame.texture = Paint.picture("hud_frame")
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.show_behind_parent = true
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(frame)
	heart = Organ.new()
	bullet = Organ.new()
	for each in [heart, bullet]:
		each.show_behind_parent = true
		add_child(each)

## From the frame's own picture, which is 1280 by 720, to the screen.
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
	if run and run.player:
		_animate(delta)
	queue_redraw()

func _animate(delta: float) -> void:
	var player := run.player
	var part := clampf(player.health / player.max_health, 0, 1)
	var hurt := clampf(1 - player.since_hurt * 3, 0, 1)
	var shake: Vector2 = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * hurt * 9 * float(run.save.data.settings.shake)
	frame.position = shake
	frame.size = size
	frame.modulate = Color.WHITE.lerp(Color(1.5, 0.35, 0.35), maxf(hurt * 0.8, (1 - part * 3) * (0.5 + 0.3 * sin(run.clock.elapsed() * 6)) if part < 0.33 else 0.0))
	var turned := wrapf(player.yaw - last_yaw, -PI, PI)
	last_yaw = player.yaw
	glance = (glance + Vector2(-turned * 6, 0)).limit_length(1).lerp(Vector2(0, player.pitch * 0.8), minf(1, 4 * delta))
	heart.live(delta, part, player.since_hurt, glance)
	bullet.load_round(run._gun_id(player.gun()))
	bullet.turn(delta, player.gun().ammo < last_ammo, player.gun().reloading > 0)
	last_ammo = player.gun().ammo
	var wide := size.y / 720.0 * 176
	for pair in [[heart, 97.6], [bullet, 1182.4]]:
		pair[0].size = Vector2(wide, wide)
		pair[0].position = spot(pair[1], 621) - pair[0].size / 2 + shake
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
	var colour := Color(1, 0.22, 0.2)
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
	_text(spot(640, 42), clock.text(), big(34), Color(1, 0.35, 0.25) if hot else Color(1, 0.92, 0.7), 1)
	# One lamp for each step of danger. Each opens like an eye.
	var danger := clock.danger() * run.build.of("danger")
	for i in 5:
		var open := clampf(danger - i, 0, 1)
		if open > 0.03:
			var lamp := spot(640 + (i - 2) * 36.8, 72)
			var wide := size.y / 720.0 * 8.5
			draw_circle(lamp, wide * 1.5, Color(1, 0.15, 0.1, 0.22 * open))
			draw_set_transform(lamp, 0, Vector2(1, maxf(0.15, open)))
			draw_circle(Vector2.ZERO, wide, Color(1, 0.72 - i * 0.14, 0.12))
			draw_circle(Vector2.ZERO, wide * 0.45, Color(0.12, 0.02, 0.02))
			draw_set_transform(Vector2.ZERO)
	var goal := ""
	if run.can_leave():
		goal = "Get back to the submarine"
	elif run.guard_left > 0:
		goal = "Hold this place: %d s" % ceili(run.guard_left)
	elif run.boss and run.boss.alive:
		goal = "Beat %s" % run.boss.title
	else:
		goal = "%s   %d left" % [Data.OBJECTIVES[run.breach.objective].name, run.goals_left()]
	_text(spot(640, 106), goal, big(17), Color(1, 0.87, 0.4), 1)
	if clock.water_warning():
		_text(spot(640, 127), "WATER RISING", big(16), Color(0.4, 0.85, 1), 1)
	if run.boss and run.boss.alive:
		var box := Rect2(spot(400, 136), spot(480, 20))
		draw_rect(box.grow(4), Color(0.55, 0.35, 0.12))
		draw_rect(box, Color(0.06, 0.03, 0.05))
		draw_rect(Rect2(box.position, Vector2(box.size.x * clampf(run.boss.health / run.boss.max_health, 0, 1), box.size.y)), run.boss.glow)
		draw_rect(Rect2(box.position, Vector2(box.size.x * clampf(run.boss.health / run.boss.max_health, 0, 1), box.size.y * 0.35)), Color(1, 1, 1, 0.35))
		_text(spot(640, 176), run.boss.title, big(18), run.boss.glow, 1)
	var y := 70.0
	for each in messages:
		for line in break_lines(each.text):
			_text(spot(62, y), line, big(16), Color(each.colour, minf(1, each.left)))
			y += 22
	_text(spot(1218, 64), "Salvage %d" % run.pot, big(20), Color(1, 0.85, 0.3), 2)
	if run.allies:
		_text(spot(1218, 86), "shared with %s" % ", ".join(run.allies.map(func(a): return a.title)), big(14), SOFT, 2)
	if run.event != "calm":
		_text(spot(1218, 106), Data.EVENTS[run.event].name, big(15), Color(0.6, 1, 0.35) if run.acid else Color(1, 0.7, 0.4), 2)

func _draw_bottom() -> void:
	var player := run.player
	_text(spot(265, 686), str(maxi(0, ceili(shown_health))), big(44), heart.mood, 1)
	var slot := Rect2(spot(179, 616.5), spot(168, 8.5))
	var part := clampf(run.surge / run.surge_needed(), 0, 1) if run.level < Run.MOST_LEVELS else 1.0
	draw_rect(Rect2(slot.position, Vector2(slot.size.x * part, slot.size.y)), Color(1, 0.8, 0.15))
	_text(spot(190, 604), "SURGE %d" % run.level, big(15), Color(1, 0.88, 0.4))
	_text(spot(355, 604), "CHIPS %d/%d" % [run.chips.size(), run.build.of("chip_slots")], big(15), EDGE, 2)
	var gun := player.gun()
	var few: bool = gun.ammo * 4 <= gun.data.magazine
	if gun.reloading > 0:
		var done: float = 1 - gun.reloading / gun.data.reload
		draw_rect(Rect2(spot(936, 645), spot(156 * done, 50)), Color(1, 0.55, 0.1, 0.55))
		_text(spot(1014, 678), "RELOADING", big(20), Color(1, 0.9, 0.6), 1)
	else:
		_text(spot(1014, 686), str(gun.ammo), big(44), Color(1, 0.3, 0.15) if few else Color(1, 0.9, 0.55), 1)
	_text(spot(1086, 622), gun.data.name, big(16), SOFT, 2)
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
		draw_rect(Rect2(spot(x + 2, 668), spot(wide - 4, 32)), Color(0.02, 0.05, 0.07, 0.75))
		if ready:
			draw_rect(Rect2(spot(x + 2, 697), spot(wide - 4, 3)), EDGE)
		_text(spot(x + wide / 2, 681), each[1].substr(0, int(wide / 8)), big(12), Color.WHITE if ready else Color(0.55, 0.62, 0.65), 1)
		_text(spot(x + wide / 2, 695), "[%s]" % each[0] if ready else ("DOWN" if each[2] == INF else "%d s" % ceili(each[2])), big(12), EDGE if ready else Color(0.6, 0.65, 0.7), 1)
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
	draw_rect(box, Color(0.02, 0.05, 0.07, 0.9))
	draw_rect(box, EDGE, false, 2)
	_text(box.position + Vector2(18, 30), "YOUR CHIPS AND DEALS", 18, EDGE)
	for i in rows.size():
		_text(box.position + Vector2(18, 58 + i * 24), "%s: %s" % [rows[i][0], rows[i][1]], 15, rows[i][2])
