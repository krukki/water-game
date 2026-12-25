class_name Chart
extends Control
## The map you open with M: every hall you have been in, what lies next to it, and where you have to go.

const SEEN := Color(0.07, 0.2, 0.27)
const INK := Color(0.2, 0.95, 1)
const DARK := Color(0.3, 0.42, 0.5)
const SIGNS := {
	dock = ["....##....", "....#.....", "..######..", ".########.", "##.##.####", ".########.", "..######.."],
	lift = ["...##...", "..####..", ".######.", "........", ".######.", "..####..", "...##..."],
	market = [".######.", "########", "#.#..#.#", ".######.", ".#....#.", ".#.##.#.", ".######."],
	relay = ["...##...", "..####..", "..####..", ".######.", ".######.", "########", "...##..."],
	bench = ["##......", "#####...", "##.##...", "...##...", "...##...", "...##...", "...##..."],
	boss = [".######.", "########", "#..##..#", "#..##..#", "########", ".######.", ".#.##.#."],
}

var run: Run
var hud: Hud
## How far open it is, from 0 to 1.
var open := 0.0

func watch(which: Hud) -> void:
	hud = which
	run = which.run
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

func step(delta: float) -> void:
	var before := open
	open = move_toward(open, 1.0 if run.show_map and not run.over else 0.0, delta * 7)
	if open > 0 or before > 0:
		queue_redraw()

## The part of the screen that the city takes up.
func paper() -> Rect2:
	return Rect2(hud.spot(250, 150), hud.spot(780, 410))

## From a place in the city to the screen. All of the city fits, whatever its halls are.
func at(place: Vector3) -> Vector2:
	var box := _all()
	var there := paper()
	return there.get_center() + (Vector2(place.x, place.z) - box.get_center()) * unit()

func unit() -> float:
	var box := _all()
	var there := paper()
	return minf(there.size.x / box.size.x, there.size.y / box.size.y)

var _box := Rect2()
func _all() -> Rect2:
	if _box.size == Vector2.ZERO:
		for shell in run.city.shells:
			var r: Vector2 = Vector2(shell.half.x, shell.half.z) if shell.has("half") else Vector2.ONE * shell.r
			for end: Vector3 in [shell.a, shell.b]:
				var one := Rect2(Vector2(end.x, end.z) - r, r * 2)
				_box = one if _box.size == Vector2.ZERO else _box.merge(one)
	return _box

## 2 for a hall you have been in, 1 for one that you know is there, and 0 for the others.
func knows(hall: int) -> int:
	if run.seen_halls.has(hall):
		return 2
	for tunnel in run.city.tunnels:
		if (tunnel.a == hall and run.seen_halls.has(tunnel.b)) or (tunnel.b == hall and run.seen_halls.has(tunnel.a)):
			return 1
	return 0

func _shape(shell: Dictionary, more: float, ink: Color) -> void:
	var a := at(shell.a)
	var b := at(shell.b)
	if shell.has("half"):
		var half := Vector2(shell.half.x, shell.half.z) * unit() + Vector2.ONE * more
		draw_rect(Rect2(a - half, half * 2), ink)
		return
	var r: float = shell.r * unit() + more
	draw_circle(a, r, ink)
	if a.distance_to(b) > 0.5:
		draw_circle(b, r, ink)
		draw_line(a, b, ink, r * 2)

func _draw() -> void:
	if open <= 0 or run == null or run.player == null:
		return
	var unit_of := size.y / 720.0
	var whole := Rect2(hud.spot(226, 96), hud.spot(828, 508))
	whole = Rect2(whole.get_center() - whole.size / 2 * Vector2(1, open), whole.size * Vector2(1, open))
	draw_rect(whole, Color(0.01, 0.02, 0.05, 0.72 * open))
	Card.frame(self, whole, INK, open, unit_of)
	if open < 1:
		return
	hud.write(self, hud.spot(252, 128), Lang.t("MAP   DEPTH %d") % hud.run.depth if hud.run.depth > 1 else "MAP", hud.big(22), INK)
	hud.write(self, hud.spot(1028, 126), Lang.t("[M] close"), hud.big(13), Hud.SOFT, 2)
	var line := hud.big(2)
	# First the edges of everything, then what is inside them, so that shapes that touch become one.
	for round in 2:
		for tunnel in run.city.tunnels:
			var seen := int(run.seen_halls.has(tunnel.a)) + int(run.seen_halls.has(tunnel.b))
			if seen > 0:
				_shape(run.city.shells[tunnel.shell], line if round == 0 else 0, (INK.darkened(0.35) if seen == 2 else DARK.darkened(0.3)) if round == 0 else (SEEN.darkened(0.2) if seen == 2 else Color(0.03, 0.05, 0.09)))
		for shell in run.city.shells:
			if shell.kind == "hall" and knows(shell.hall) > 0:
				var known := knows(shell.hall) == 2
				_shape(shell, line if round == 0 else 0, (INK if known else DARK) if round == 0 else (SEEN if known else Color(0.03, 0.05, 0.09)))
	var taken := _signs()
	# Your own arrow lies on top of everything.
	taken.append(Rect2(at(run.player.place), Vector2.ZERO).grow(hud.big(15)))
	for i in run.city.halls.size():
		if knows(i) > 0:
			_name(i, taken)
	_you()

func _middle(hall: int) -> Vector2:
	var box := Rect2()
	for shell in run.city.shells:
		if shell.kind == "hall" and shell.hall == hall:
			for end: Vector3 in [shell.a, shell.b]:
				var one := Rect2(at(end), Vector2.ZERO).grow(shell.r * unit())
				box = one if box.size == Vector2.ZERO else box.merge(one)
	return box.get_center()

## Where the name of each hall stands, and how much of it something else covers.
var names := {}

func _name(hall: int, taken: Array[Rect2]) -> void:
	var middle := _middle(hall)
	var strange := knows(hall) == 1
	var words: Array = "?".split(" ") if strange else Lang.t(run.city.halls[hall].name).split(" ")
	var lines := [""]
	for word: String in words:
		if lines[-1] and lines[-1].length() + word.length() > 10:
			lines.append(word)
		else:
			lines[-1] = (lines[-1] + " " + word).strip_edges()
	var wide := 0.0
	for line in lines:
		wide = maxf(wide, hud.font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, hud.big(13)).x)
	var tall := lines.size() * hud.big(14)
	# Over or under the signs, not behind them. Where nothing is free, as little as possible is hidden.
	var least := INF
	var best := Rect2()
	for step: int in [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5]:
		var there := Rect2(middle + Vector2(0, step * hud.big(12)) - Vector2(wide, tall) / 2, Vector2(wide, tall))
		var hidden := 0.0
		for each in taken:
			hidden += each.intersection(there).get_area()
		if hidden < least:
			least = hidden
			best = there
	middle = best.get_center()
	taken.append(best)
	names[hall] = [best, least]
	if strange:
		hud.write(self, middle + Vector2(0, hud.big(8)), "?", hud.big(24), DARK, 1)
		return
	for i in lines.size():
		hud.write(self, middle + Vector2(0, hud.big(4) + (i - (lines.size() - 1) / 2.0) * hud.big(14)), lines[i], hud.big(13), Color(0.75, 0.93, 1, 0.8), 1)

## Everything with a sign: [sign, place, colour, words].
func signs() -> Array:
	var found := []
	for i in run.city.lifts.size():
		if run.seen_halls.has(run.city.hall_at(run.city.lift_middle(i) + Vector3.UP)):
			found.append(["lift", run.city.lift_middle(i), Color(1, 0.8, 0.2), "Lift"])
	for item in run.items:
		if item.kind in ["relay", "bench"] and run.seen_halls.has(run.city.hall_at(item.position + Vector3.UP)):
			found.append([item.kind, item.position, Looks.GLOWS[item.kind], "Alarm post" if item.kind == "relay" else "Workbench"])
	if run.market.item and (run.market.open or run.seen_halls.has(run.market.hall())):
		found.append(["market", run.market.item.position, Market.GREEN if run.market.open else DARK.lightened(0.2), "Black market"])
	if run.secret and not run.done:
		found.append(["boss", run.boss.position if run.boss and run.boss.alive else run.city.spots.boss[0], Color(1, 0.3, 0.45), "Boss"])
	found.append(["dock", run.city.dock, Color(0.4, 1, 0.7), "Submarine"])
	return found

func _signs() -> Array[Rect2]:
	var dot := maxf(1, roundf(size.y / 420.0))
	var named := []
	var taken: Array[Rect2] = []
	var arrows: Array[Rect2] = []
	for each in signs():
		var there := _clear(at(each[1]), taken)
		draw_circle(there, hud.big(12), Color(0.02, 0.025, 0.07, 0.92))
		draw_arc(there, hud.big(12), 0, TAU, 28, each[2], hud.big(1.5), true)
		hud.dots(self, SIGNS[each[0]], there, dot, each[2])
		if _level(there, each[1], each[2]):
			arrows.append(Rect2(there + hud.big(12) * Vector2(1, -1), hud.big(12) * Vector2(1, 2)))
		if not named.any(func(one): return one[0] == each[0]):
			named.append(each)
	for goal in run.goals():
		var there := _clear(at(goal.at), taken)
		hud.diamond(self, there, hud.big(9) + sin(run.clock.left * 4) * hud.big(1), Hud.GOLD if goal.ready else Color(Hud.GOLD, 0.6), goal.ready)
		if _level(there, goal.at - Vector3.UP * 1.6, Hud.GOLD):
			arrows.append(Rect2(there + hud.big(12) * Vector2(1, -1), hud.big(12) * Vector2(1, 2)))
	# What the signs mean, along the bottom.
	var x := 252.0
	var y := 588.0
	hud.diamond(self, hud.spot(x + 6, y - 5), hud.big(6), Hud.GOLD)
	x += 18 + hud.write(self, hud.spot(x + 17, y), Lang.t("Goal"), hud.big(13), Hud.SOFT) * 1280 / size.x + 16
	for each in named:
		hud.dots(self, SIGNS[each[0]], hud.spot(x + 7, y - 5), maxf(1, roundf(size.y / 540.0)), each[2])
		x += 18 + hud.write(self, hud.spot(x + 18, y), Lang.t(each[3]), hud.big(13), Hud.SOFT) * 1280 / size.x + 16
	return taken + arrows

## Signs that would cover each other move aside a little.
func _clear(there: Vector2, taken: Array[Rect2]) -> Vector2:
	var half := Vector2.ONE * hud.big(12)
	for i in 9:
		var spot := there + (Vector2.ZERO if i == 0 else Vector2.from_angle(i * TAU / 8) * hud.big(25))
		var box := Rect2(spot - half, half * 2)
		if not taken.any(func(other): return other.intersects(box)):
			taken.append(box)
			return spot
	return there

## A small arrow says that something is on another floor.
func _level(there: Vector2, place: Vector3, ink: Color) -> bool:
	var gap := place.y - run.player.place.y
	if absf(gap) < 2.5:
		return false
	var way := -1 if gap > 0 else 1
	var tip := there + Vector2(hud.big(17), way * hud.big(5))
	var points := PackedVector2Array([tip, tip + Vector2(-hud.big(5), -way * hud.big(8)), tip + Vector2(hud.big(5), -way * hud.big(8))])
	draw_colored_polygon(points, ink)
	return true

func _you() -> void:
	var there := at(run.player.place)
	var way := Vector2(run.player.facing().x, run.player.facing().z)
	var side := way.orthogonal()
	var beat := fmod(Time.get_ticks_msec() / 1000.0, 1.4) / 1.4
	draw_arc(there, hud.big(8) + beat * hud.big(20), 0, TAU, 28, Color(1, 0.3, 0.65, 1 - beat), hud.big(2), true)
	var shape := func(far: float) -> PackedVector2Array:
		return PackedVector2Array([there + way * far * 1.5, there - way * far + side * far, there - way * far * 0.45, there - way * far - side * far])
	draw_colored_polygon(shape.call(hud.big(11)), Color(0.03, 0.02, 0.08))
	draw_colored_polygon(shape.call(hud.big(8)), Color(1, 0.35, 0.68))
