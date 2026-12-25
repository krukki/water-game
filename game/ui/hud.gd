class_name Hud
extends Control
## What you see on top of a Breach. Everything is drawn from the run's current state.

const DIM := Color(0.02, 0.025, 0.08, 0.7)
const EDGE := Color(0.2, 0.95, 1)
const PINK := Color(1, 0.3, 0.65)
const SOFT := Color(0.75, 0.85, 0.88)
## Small pictures of the guns, one letter for each dot.
const SHAPES := {
	"glock": ["..............", "..##########..", "..##########..", "...####.#.....", "...###........", "..###.........", "..###........."],
	"deagle": ["..#..........#", "..############", "..############", "..#########...", "...####.#.....", "..####........", "..####........"],
	"shotgun": ["..................", "......############", "..##############..", "#######.######....", "####.###..........", "##................", ".................."],
	"ak47": ["...............#..", "...###########.#..", "##################", "#####.######......", "###..##.###.......", ".....#...###......", "..........##......"],
	"harpoon": ["#..................", "##.............#...", ".##################", "##.##############..", "#..#####..#........", "...##.#...#........", "...##.............."],
	"launcher": ["..................", "....#.............", "..##############..", "################..", "##..####...####...", "#...##.#..........", "....##............"],
}
const GOLD := Color(1, 0.82, 0.2)
## The middle of the bowl.
const BOWL := Vector2(134, 598)
const BOWL_SIZE := 62
const LOCK := [".###.", "#...#", "#####", "##.##", "#####"]

var run: Run
var messages: Array[Dictionary] = []
var show_build := false
var font: Font
var visor: Visor
var last_yaw := 0.0
## Your health, and nothing else says how much you have.
var bowl: Bowl
var goals := Goals.new()
## The first time, the bowl shows what it is. Nothing else happens until then.
var lesson: Lesson
var card: Card
var chart: Chart
## Numbers and lists lie on a sheet of their own, which is only drawn again when they change.
var still: Control
var still_wait := 0.0
var still_shows := []
## How clearly the rounds next to the crosshair can be seen, and how many there were.
var rounds_see := 0.0
var rounds_were := -1
## Whether you aim at somebody who may be shot, and seconds until the next look.
var on_target: Body
var look_wait := 0.0
## Salvage counts up instead of jumping.
var purse := 0.0
## For each ability: the longest wait so far, and how long ago it came back.
var waits := {}
## How much of its bar each boss had a moment ago.
var trails := {}
## What is drawn on right now: this, or the sheet.
var pen: CanvasItem = self

func watch(which: Run) -> void:
	run = which
	font = Menu.the_font()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	run.said.connect(say)
	# The glass lies under the words, which are projected on it.
	visor = Visor.new()
	visor.show_behind_parent = true
	add_child(visor)
	still = Control.new()
	still.mouse_filter = MOUSE_FILTER_IGNORE
	still.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	still.draw.connect(_draw_still)
	add_child(still)
	bowl = Bowl.new()
	add_child(bowl)
	card = Card.new()
	add_child(card)
	card.watch(run)
	chart = Chart.new()
	add_child(chart)
	chart.watch(self)

## From a screen of 1280 by 720 to the real one.
func spot(x: float, y: float) -> Vector2:
	return Vector2(x * size.x / 1280.0, y * size.y / 720.0)

func big(points: float) -> int:
	return roundi(points * size.y / 720.0)

func say(text: String, colour: Color) -> void:
	messages.append({text = Lang.t(text), colour = colour, left = 6.0})
	if messages.size() > 6:
		messages.pop_front()

## Breaks a message between words so that it never reaches the clock.
static func break_lines(text: String, most := 40) -> PackedStringArray:
	var lines := PackedStringArray([""])
	for word in text.split(" "):
		if lines[-1].length() + word.length() > most:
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
		_renew(delta)
	queue_redraw()

## Twenty times a second is enough for what only counts, unless something flies or was just used.
func _renew(delta: float) -> void:
	still_wait -= delta
	var gun := run.player.gun()
	var shows := [gun, gun.ammo, run.player.held, run.level, show_build, run.chips.size(), messages.size(), size]
	if still_wait <= 0 or goals.listing() or card.entry or shows != still_shows:
		still_wait = 0.05
		still_shows = shows
		still.queue_redraw()

func _animate(delta: float) -> void:
	var player := run.player
	var hurt := clampf(1 - player.since_hurt * 3, 0, 1)
	var turned := wrapf(player.yaw - last_yaw, -PI, PI) / maxf(delta, 0.001)
	last_yaw = player.yaw
	visor.live(delta, player.since_hurt, run.under_water())
	_follow(delta)
	# A little larger than the screen, so that a shake never shows its edge.
	visor.size = size
	visor.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * hurt * 5 * float(run.save.data.settings.shake)
	goals.step(delta, run.goals(), run.clock.broken() and not run.done)
	chart.step(delta)
	var place := [BOWL, BOWL_SIZE]
	var left := player.health / player.max_health
	if lesson:
		place = lesson.place()
		left = lesson.part()
	var wide := big(place[1]) * 2 * Bowl.ROOM
	bowl.zoom = place[1] / float(BOWL_SIZE)
	bowl.size = Vector2(wide, wide)
	bowl.position = spot(place[0].x, place[0].y) - bowl.size / 2
	bowl.live(delta, left, turned)

## Shows what the bowl is. Whoever starts it lets the world wait and calls lesson.live().
func teach() -> void:
	lesson = Lesson.new()
	add_child(lesson)
	# Behind the bowl, and in front of everything else.
	for each in [card, chart]:
		move_child(each, still.get_index())
	move_child(lesson, bowl.get_index())

func taught() -> void:
	if lesson:
		lesson.queue_free()
		lesson = null
		for each in [card, chart]:
			move_child(each, -1)

## What fades, counts up or comes back.
func _follow(delta: float) -> void:
	var gun := run.player.gun()
	rounds_see = maxf(0, rounds_see - delta * 0.9)
	if gun.ammo != rounds_were or gun.reloading > 0 or gun.ammo * 4 <= gun.most:
		rounds_see = 1.0
	rounds_were = gun.ammo
	var pot := float(maxi(0, run.pot - run.loot.in_the_air()))
	purse = pot if absf(pot - purse) < 1 else lerpf(purse, pot, minf(1, delta * 9))
	for each in abilities():
		var known: Dictionary = waits.get_or_add(each[0] + each[1], {most = 0.0, since = 9.0})
		if each[2] > 0:
			known.most = maxf(known.most, each[2]) if each[2] != INF else known.most
			known.since = 0.0
		else:
			known.since += delta
			known.most = 0.0
	for boss in _awake_bosses():
		var part: float = clampf(boss.health / boss.max_health, 0, 1)
		trails[boss] = maxf(part, trails.get(boss, part) - delta * 0.22)
	look_wait -= delta
	if look_wait <= 0:
		look_wait = 0.08
		on_target = _under_aim()

## Whoever a bullet would hit now, if it is an enemy.
func _under_aim() -> Body:
	var from := run.player.eyes()
	var way := run.player.aim_way()
	var most: float = run.city.ray(from, way, run.player.gun().data.range).distance
	var found: Body = null
	for body in run.bodies:
		if body == run.player or not body.alive or not run.hostile(run.player, body):
			continue
		var hit := run._through(body, from, way, most)
		if hit.x >= 0:
			most = hit.x
			found = body
	return found

## What you can do besides shooting: [key, name, seconds to wait].
func abilities() -> Array:
	var found := [["AUTO", Data.HACKS[run.save.data.hack].name, run.hack_wait], ["Q", "Possess", run.possess_wait]]
	if run.save.data.helper == "turret":
		found.append(["F", "Turret", run.turret_wait])
	if run.save.data.power:
		found.append(["G", Data.POWERS[run.save.data.power].name, run.power_wait])
	for friend in run.crew:
		found.append(["C", friend.title, INF if friend.down else friend.order_wait])
	return found

## The shape of everything on this display: dark glass with two corners cut off, and light on those corners.
func _plate(box: Rect2, ink: Color, much := 1.0, fill := Color(0.02, 0.025, 0.08, 0.62)) -> void:
	var cut := minf(big(8), box.size.y * 0.4)
	var a := box.position
	var b := box.end
	var shape := PackedVector2Array([Vector2(a.x + cut, a.y), Vector2(b.x, a.y), Vector2(b.x, b.y - cut), Vector2(b.x - cut, b.y), Vector2(a.x, b.y), Vector2(a.x, a.y + cut)])
	pen.draw_colored_polygon(shape, Color(fill, fill.a * much))
	shape.append(shape[0])
	pen.draw_polyline(shape, Color(ink, 0.38 * much), maxf(1, big(1)))
	var arm := minf(big(14), box.size.x * 0.3)
	var foot := minf(big(8), box.size.y * 0.35)
	pen.draw_polyline([Vector2(a.x, a.y + cut + foot), Vector2(a.x, a.y + cut), Vector2(a.x + cut, a.y), Vector2(a.x + cut + arm, a.y)], Color(ink, much), maxf(2, big(2)))
	pen.draw_polyline([Vector2(b.x, b.y - cut - foot), Vector2(b.x, b.y - cut), Vector2(b.x - cut, b.y), Vector2(b.x - cut - arm, b.y)], Color(ink, much), maxf(2, big(2)))

## A bar that leans to the right, filled up to a part of it.
func _lean(box: Rect2, part: float, colour: Color, under := Color(0.1, 0.12, 0.2, 0.85)) -> void:
	if not Rect2(Vector2.ZERO, size).intersects(box):
		return
	var over := box.size.y * 0.7
	var shape := func(from: float, to: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(from + over, box.position.y), Vector2(to + over, box.position.y), Vector2(to, box.end.y), Vector2(from, box.end.y)])
	var wide := box.size.x - over
	if under.a > 0:
		pen.draw_colored_polygon(shape.call(box.position.x, box.position.x + wide), under)
	if part * wide > 1:
		pen.draw_colored_polygon(shape.call(box.position.x, box.position.x + wide * minf(1, part)), colour)

func _text(at: Vector2, words: String, size := 16, colour := Color.WHITE, align := 0) -> float:
	return write(pen, at, words, size, colour, align)

## Words with a dark edge, on this or on something else. align: 0 starts here, 1 has its middle here, 2 ends here.
func write(on: CanvasItem, at: Vector2, words: String, size := 16, colour := Color.WHITE, align := 0) -> float:
	words = Lang.t(words)
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	at.x -= wide * align / 2.0
	on.draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(4, size / 3), Color(0.05, 0.02, 0.1, 0.9 * colour.a))
	on.draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)
	return wide

func _bar(box: Rect2, part: float, colour: Color) -> void:
	pen.draw_rect(box, DIM)
	pen.draw_rect(Rect2(box.position + Vector2(2, 2), Vector2((box.size.x - 4) * clampf(part, 0, 1), box.size.y - 4)), colour)

func _draw() -> void:
	if run == null or run.player == null:
		return
	var middle := size / 2
	_draw_world()
	_draw_struck()
	_draw_damage()
	_draw_wounds()
	_draw_focus(middle)
	if run.player.puppet:
		_text(spot(640, 630), Lang.t("POSSESSING   %.0f s   [Q] let go") % run.player.puppet_left, big(20), Color(0.4, 1, 0.6), 1)
		pen.draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.9, 0.5, 0.06))
	if run.carrying and not run.over and not run.player.puppet:
		_text(spot(1210, 536), Lang.t("[%d] PUT THE CORE DOWN") % (run.player.held + 1), big(14), Color(1, 0.8, 0.4), 2)
	if not run.over:
		_draw_aim(middle)

func _draw_still() -> void:
	if run == null or run.player == null:
		return
	pen = still
	_draw_top()
	_draw_bottom()
	if show_build:
		_draw_build()
	pen = self

## Every kind of gun has a sign of its own. It opens as far as the shots may stray.
func _draw_aim(middle: Vector2) -> void:
	var gun := run.player.gun()
	var id := run._gun_id(gun)
	var unit := size.y / 720.0
	var gap := (6.0 + run.player.kick.length() * 3 + clampf(run.player.moved, 0, 9) * 0.6 + minf(6, gun.data.spread * 2)) * unit
	var ink := Color(1, 0.32, 0.4) if on_target and is_instance_valid(on_target) else (Data.CROSSHAIRS[run.save.data.settings.sight][1] as Color)
	var line := func(from: Vector2, to: Vector2) -> void:
		pen.draw_line(middle + from, middle + to, Color(0, 0, 0, 0.55), 4.5 * unit)
		pen.draw_line(middle + from, middle + to, ink, 2.2 * unit)
	var bow := func(far: float, from: float, to: float) -> void:
		pen.draw_arc(middle, far, from, to, 12, Color(0, 0, 0, 0.55), 4.5 * unit, true)
		pen.draw_arc(middle, far, from, to, 12, ink, 2.2 * unit, true)
	if gun.data.pellets > 3:
		# As wide as the shot spreads.
		gap += 9 * unit
		for i in 4:
			bow.call(gap, i * PI / 2 + 0.35, (i + 1) * PI / 2 - 0.35)
	elif gun.data.get("lobs", false):
		bow.call(gap + 3 * unit, -PI * 0.85, -PI * 0.15)
		# It falls: the further away, the lower the line that counts.
		for i in 3:
			line.call(Vector2(-(8 - i * 2.2), 9 + i * 8) * unit, Vector2(8 - i * 2.2, 9 + i * 8) * unit)
	elif "harpoon" in id:
		for way in [-1, 1]:
			line.call(Vector2(way * (gap + 7 * unit), -5 * unit), Vector2(way * gap, 0))
			line.call(Vector2(way * (gap + 7 * unit), 5 * unit), Vector2(way * gap, 0))
		line.call(Vector2(0, gap), Vector2(0, gap + 9 * unit))
	else:
		var long := (9.0 if gun.data.automatic else 6.0) * unit
		for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN, Vector2.UP]:
			if way == Vector2.UP and gun.data.automatic:
				continue
			line.call(way * gap, way * (gap + long))
	pen.draw_circle(middle, 2.6 * unit, Color(0, 0, 0, 0.6))
	pen.draw_circle(middle, 1.7 * unit, Color(1, 0.95, 0.8))
	_draw_rounds(middle, gun, unit)
	if run.fx.hit > 0 or run.fx.kill > 0:
		var far := gap + (5 + (40 * run.fx.kill if run.fx.kill > 0 else 0.0)) * unit
		var mark := Color(1, 0.25, 0.15) if run.fx.kill > 0 else (Color(1, 0.8, 0.2) if run.fx.hit_head else Color.WHITE)
		var thick := (4.0 if run.fx.kill > 0 else (3.0 if run.fx.hit_head else 2.0)) * unit
		for way in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			pen.draw_line(middle + way * far * 0.7, middle + way * (far * 0.7 + 8 * unit), Color(0, 0, 0, 0.5), thick + 2.5 * unit)
			pen.draw_line(middle + way * far * 0.7, middle + way * (far * 0.7 + 8 * unit), mark, thick)

## Your rounds, where you are looking anyway. They fade when nothing happens to them. On the other side: when you can slide again.
func _draw_rounds(middle: Vector2, gun: Gun, unit: float) -> void:
	var far := 50 * unit
	const HALF := 0.62
	if rounds_see > 0:
		var see := minf(1, rounds_see * 1.6)
		if gun.reloading > 0:
			var done: float = clampf(1 - gun.reloading / gun.data.reload, 0, 1)
			pen.draw_arc(middle, far, -HALF, HALF, 20, Color(0.02, 0.025, 0.08, 0.6), 6 * unit)
			pen.draw_arc(middle, far, HALF - HALF * 2 * done, HALF, 20, EDGE, 3.5 * unit)
		else:
			var few: bool = gun.ammo * 4 <= gun.most
			var many := mini(gun.most, 20)
			var full := ceili(gun.ammo * many / float(gun.most))
			var ink := Color(1, 0.25, 0.42) if few else Color(0.85, 0.97, 1)
			for i in many:
				var from := HALF - HALF * 2 * (i + 0.12) / many
				var to := HALF - HALF * 2 * (i + 0.88) / many
				pen.draw_arc(middle, far, from, to, 3, Color(0, 0, 0, 0.4 * see), 6 * unit)
				pen.draw_arc(middle, far, from, to, 3, Color(ink, (0.9 if i < full else 0.16) * see), 3.5 * unit)
	if run.player.dash_wait > 0:
		var back := clampf(1 - run.player.dash_wait, 0, 1)
		pen.draw_arc(middle, far, PI - HALF * 0.6, PI + HALF * 0.6, 14, Color(0.02, 0.025, 0.08, 0.5), 5 * unit)
		pen.draw_arc(middle, far, PI + HALF * 0.6 - HALF * 1.2 * back, PI + HALF * 0.6, 14, Color(GOLD, 0.8), 2.5 * unit)

## Red bows around the middle, on the side that a hit came from. The harder it was, the wider they are.
func _draw_wounds() -> void:
	var middle := size / 2
	var turn := run.eye.global_transform.basis
	for each in run.fx.wounds:
		var gap: Vector3 = each.from - run.player.position
		var side := atan2(gap.dot(turn.x), -gap.dot(turn.z)) - PI / 2
		var much := clampf(each.much * 3.2, 0, 1)
		var half := lerpf(0.16, 0.5, much)
		var see := minf(1, each.left * 1.7)
		for i in 4:
			var part := half * (1 - i * 0.22)
			pen.draw_arc(middle, big(132 + i * lerpf(1.5, 4, much)), side - part, side + part, 20, Color(1, 0.1 + 0.08 * i, 0.22, see * 0.75), big(lerpf(5, 10, much)))

## How much is left of whom you shoot at. It hangs over their heads for a moment.
func _draw_struck() -> void:
	var shown := run.fx.struck.map(func(each): return [each.body, minf(1, each.left * 2)])
	if on_target and is_instance_valid(on_target) and on_target.alive and not shown.any(func(one): return one[0] == on_target):
		shown.append([on_target, 0.75])
	for each in shown:
		var body: Body = each[0]
		if body is Diver or body is Boss or body == run.hunter or not body.alive or not run.city.sees(run.player.eyes(), body.chest()):
			continue
		var at := _place(body.position + Vector3.UP * (body.tall + 0.35))
		if at.x < -999:
			continue
		var gap := body.position.distance_to(run.player.position)
		var wide := clampf(big(420) / maxf(gap, 1), big(30), big(74))
		var box := Rect2(at - Vector2(wide / 2, 0), Vector2(wide, big(5)))
		_lean(box.grow(big(1.5)), 0, Color.BLACK, Color(0.02, 0.02, 0.06, 0.7 * each[1]))
		_lean(box, body.health / body.max_health, Color(body.glow.lerp(Color(1, 0.3, 0.4), 0.45), each[1]), Color(0.3, 0.1, 0.18, 0.6 * each[1]))
		if gap < 22 and body == on_target:
			_text(at - Vector2(0, big(5)), body.title, big(12), Color(SOFT, each[1]), 1)

func _place(at: Vector3) -> Vector2:
	if run.eye.is_position_behind(at):
		return Vector2(-9999, 0)
	return run.eye.unproject_position(at)

func _draw_world() -> void:
	marks.clear()
	for each in run.fx.numbers:
		var at := _place(each.at)
		if at.x > -999:
			_text(at, each.text, big((23 if each.head else 16) * (1 + 2.2 * maxf(0, each.left - 0.55))), Color(1, 0.75, 0.2, each.left * 1.6) if each.head else Color(1, 1, 1, each.left * 1.6), 1)
	var sight := run.build.of("sight")
	for body in run.bodies:
		if body is Enemy and body.alive:
			var gap := body.position.distance_to(run.player.position)
			if body.marked > 0 or gap < sight:
				var at := _place(body.chest())
				if at.x > -999:
					var half := clampf(130 / maxf(gap, 1), 4, 22)
					pen.draw_polyline([at + Vector2(0, -half), at + Vector2(half, 0), at + Vector2(0, half), at + Vector2(-half, 0), at + Vector2(0, -half)], Color(body.glow, 0.8), 2)
		elif body is Diver and body.alive:
			var at := _place(body.position + Vector3.UP * 2.3)
			var gap := body.position.distance_to(run.player.position)
			if at.x > -999 and (gap < 40 or body.team == "diver"):
				at = _aside(at, big(50))
				var state: String = {"rival": "?", "hunter": "HOSTILE", "diver": ""}[body.team]
				_text(at, (Lang.t("%s DOWN") % Lang.t(body.title)) if body.down else ("%s %s" % [Lang.t(body.title), Lang.t(state)]).strip_edges(), big(14), Color(1, 0.35, 0.3) if body.team == "hunter" or body.down else body.glow, 1)
				_bar(Rect2(at + Vector2(big(-26), big(5)), Vector2(big(52), big(6))), body.health / body.max_health, body.glow)
	for item in run.items:
		if not item.goal and (item.marked > 0 or (item.kind == "bomb" and item.active)):
			_marker(item.position + Vector3.UP * 1.6, EDGE, "%d s" % ceili(item.clock) if item.kind == "bomb" and item.active else "")
	_draw_booth()
	for item in run.cameras.all():
		if item.notice > 0:
			_draw_eye(item)
	for each in goals.entries:
		if goals.flown(each) == 1 and not each.done and not run.over:
			_goal_mark(each)

## When the black market opens, or how long it still stays. You read it over the booth.
func _draw_booth() -> void:
	var market := run.market
	if market.item == null or run.over:
		return
	var top := market.item.position + Vector3.UP * 3.1
	var far := top.distance_to(run.player.eyes())
	var at := _place(top)
	if far > 16 or far < 4 or at.x < -999 or not run.city.sees(run.player.eyes(), market.item.position + Vector3.UP * 1.6):
		return
	var now := run.clock.elapsed()
	var words := Lang.t("CLOSED")
	if market.open:
		words = Lang.t("CLOSES IN %d s") % ceili(market.shuts - now)
	elif now < market.opens:
		words = Lang.t("OPENS IN %d s") % ceili(market.opens - now)
	_text(at, "BLACK MARKET", big(16), Market.GREEN, 1)
	_text(at + Vector2(0, big(17)), words, big(13), SOFT, 1)

## Signs at the edge of the screen that would cover each other stand in a row.
var marks: Array[Vector2] = []
func _apart(at: Vector2) -> Vector2:
	for i in 8:
		var near := marks.filter(func(other): return absf(other.x - at.x) < big(40) and absf(other.y - at.y) < big(46))
		if near.is_empty():
			break
		at.y = near[0].y - big(47)
	marks.append(at)
	return at

## Where something in the world is on the screen, or the edge of it that is nearest.
func _on_screen(at: Vector3) -> Vector2:
	var spot := run.eye.unproject_position(at)
	var behind := run.eye.is_position_behind(at)
	if behind:
		spot = Vector2(size.x - spot.x, size.y - 100)
	return _aside(spot.clamp(self.spot(60, 110), self.spot(1220, 505)))

## Makes room for the words at both sides. half: how far a sign reaches to each side of its middle.
func _aside(spot: Vector2, half := 0.0) -> Vector2:
	# At the right, the list of your goals and chips comes first.
	var list := self.spot(985, card.below + 16)
	if card.entry:
		list.y = maxf(list.y, card.box().end.y + big(16))
	list.x -= half
	if spot.x > list.x and spot.y < list.y:
		if spot.x - list.x < list.y - spot.y:
			spot.x = list.x
		else:
			spot.y = list.y
	# And at the left what people say.
	var said := 60.0
	for each in messages:
		said += 22 * break_lines(each.text, _wide()).size()
	if messages and spot.x < self.spot(430, 0).x + half and spot.y < self.spot(0, said + 16).y:
		spot.y = self.spot(0, said + 16).y
	return spot

## Points out of the screen to where something is, if its sign had to stay at the edge.
func _point_out(at: Vector3, shown: Vector2, ink: Color) -> void:
	var there := run.eye.unproject_position(at)
	if run.eye.is_position_behind(at):
		there = Vector2(size.x - there.x, size.y * 2)
	if there.distance_to(shown) < big(60) or Rect2(Vector2.ZERO, size).has_point(there):
		return
	var way := (there - shown).normalized()
	var tip := shown + way * big(24)
	var side := way.orthogonal() * big(6)
	pen.draw_colored_polygon([tip + way * big(2), tip - way * big(10) + side * 1.4, tip - way * big(10) - side * 1.4], Color(0.03, 0.02, 0.08, 0.8 * ink.a))
	pen.draw_colored_polygon([tip, tip - way * big(8) + side, tip - way * big(8) - side], ink)

## How sure a camera is that it sees you. When the ring is full, the alarm rings.
func _draw_eye(item: Item) -> void:
	var at := _on_screen(Cameras.eye(item) + Vector3.UP * 0.6)
	var ink := Cameras.YELLOW.lerp(Cameras.RED, item.notice)
	var half := float(big(17))
	pen.draw_circle(at, half + 3, Color(0.02, 0.02, 0.05, 0.75))
	pen.draw_arc(at, half, 0, TAU, 32, Color(ink, 0.25), big(4))
	pen.draw_arc(at, half, -PI / 2, -PI / 2 + TAU * item.notice, 32, ink, big(4))
	var lid := PackedVector2Array()
	for i in 13:
		lid.append(at + Vector2(lerpf(-1, 1, i / 12.0) * half * 0.62, -sin(i / 12.0 * PI) * half * 0.36))
	for i in range(12, -1, -1):
		lid.append(at + Vector2(lerpf(-1, 1, i / 12.0) * half * 0.62, sin(i / 12.0 * PI) * half * 0.36))
	pen.draw_polyline(lid, ink, big(2))
	pen.draw_circle(at, half * 0.2, ink)
	_text(at + Vector2(0, half + big(16)), "SEEN" if item.notice > 0.6 else "CAMERA", big(12), ink, 1)

func _diamond(middle: Vector2, half: float, colour: Color, full := true) -> void:
	diamond(pen, middle, half, colour, full)

func diamond(on: CanvasItem, middle: Vector2, half: float, colour: Color, full := true) -> void:
	var shape := func(far: float) -> PackedVector2Array:
		return PackedVector2Array([middle + Vector2(0, -far), middle + Vector2(far * 0.8, 0), middle + Vector2(0, far), middle + Vector2(-far * 0.8, 0)])
	on.draw_colored_polygon(shape.call(half * 1.45), Color(0.03, 0.02, 0.08, 0.8 * colour.a))
	on.draw_colored_polygon(shape.call(half), colour)
	if not full:
		on.draw_colored_polygon(shape.call(half * 0.55), Color(0.03, 0.02, 0.08, colour.a))

## The sign of a goal that has arrived. A hollow one has to wait for the others.
func _goal_mark(each: Dictionary) -> void:
	if _fought(each):
		return
	var at := _apart(_on_screen(each.at))
	var since: float = each.age - Goals.leaves(each) - Goals.FLIGHT
	if since < 0.5:
		pen.draw_arc(at, big(10 + since * 80), 0, TAU, 24, Color(GOLD, 1 - since * 2), 3)
	var ink := GOLD if each.ready else Color(GOLD, 0.55)
	_point_out(each.at, at, ink)
	_diamond(at, big(9 + 1.2 * sin(each.age * 4)) if each.ready else big(7), ink, each.ready)
	var far: float = each.at.distance_to(run.player.position)
	if each.ready:
		_text(at + Vector2(0, big(25)), each.short, big(13), ink, 1)
	_text(at + Vector2(0, big(39 if each.ready else 24)), "%dm" % far, big(12), ink, 1)

## A boss who is awake and in front of you needs no sign: it would hide the head that you aim at, and the name is on the bar.
func _fought(goal: Dictionary) -> bool:
	for boss in run.bosses:
		if goal.key == "boss " + boss.id and boss.awake:
			return not run.eye.is_position_behind(boss.chest()) and get_viewport_rect().has_point(run.eye.unproject_position(boss.chest())) and run.city.sees(run.player.eyes(), boss.chest())
	return false

func _boss_shows() -> bool:
	return _awake_bosses().size() > 0

## Whoever has a bar at the top: bosses, and the one who hunts you.
func _awake_bosses() -> Array:
	var all := []
	all.append_array(run.bosses.filter(func(boss): return boss.alive and boss.awake))
	if run.hunter and is_instance_valid(run.hunter) and run.hunter.alive:
		all.append(run.hunter)
	return all

func _draw_goals() -> void:
	# The list in the middle, one line after the other.
	# Lower while the name of a boss stands there.
	var head := 52 + _lower() if _boss_shows() else 0
	head += 42 * maxi(0, _awake_bosses().size() - 1)
	for each in goals.entries:
		if goals.flown(each) >= 1 or each.done:
			continue
		var y: float = 190 + head + each.row * 30
		# A card needs the same place, and comes first.
		var see := goals.seen(each)
		if each.row == 0:
			var title: String = "OBJECTIVES" if each.rows > 1 else "NEW OBJECTIVE"
			_text(spot(640, 158 + head), title, big(22), Color(EDGE, see), 1)
			pen.draw_rect(Rect2(spot(640 - 150 * see, 166 + head), spot(300 * see, 2)), Color(EDGE, see))
		var words := "%s   %s" % [Lang.t(each.words), Lang.t(each.room)]
		var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, big(18)).x
		var line := spot(640, y) - Vector2(wide / 2 - big(14), 0)
		var slip := Vector2(-big(30) * (1 - see), 0) if each.age < Goals.leaves(each) else Vector2.ZERO
		_text(line + slip, words, big(18), Color(1, 1, 1, see))
		if each.age < each.row * Goals.LINE:
			continue
		# Its sign grows, leaps up a little, and dives to its place.
		var part := goals.flown(each)
		var from := line - Vector2(big(18), big(6))
		var goal := _on_screen(each.at)
		for ghost in range(5 if part > 0 else 0, -1, -1):
			var p := smoothstep(0, 1, clampf(part - ghost * 0.05, 0, 1))
			var at := from.lerp(goal, p) - Vector2(0, big(70) * sin(p * PI))
			_diamond(at, big(9 + 9 * sin(p * PI)) * (1 - ghost * 0.12), Color(GOLD, (see if part == 0 else 1.0) * (1 - ghost * 0.17)), each.ready)
	# And afterwards a short one at the side, to look back at. The map shows the same.
	if chart.open > 0:
		return
	list_end = 122.0
	for each in _tasks():
		var y: float = list_end + 14
		var left := 1202.0
		for i in range(each.all.size() - 1, -1, -1):
			var one: Dictionary = each.all[i]
			var see: float = minf(1, one.left) if one.done else 1.0
			if one.done:
				pen.draw_polyline([spot(left - 10, y - 6), spot(left - 6, y - 2), spot(left + 1, y - 11)], Color(0.45, 1, 0.6, see), big(2))
			else:
				_diamond(spot(left - 5, y - 5), big(5), Color(GOLD, 1.0 if one.ready else 0.55), one.ready)
			left -= 14
		var over: bool = each.all.all(func(one): return one.done)
		var far := _text(spot(left - 4, y), each.words, big(15), Color(0.45, 1, 0.6, minf(1, each.all[0].left)) if over else Color.WHITE, 2)
		list_end += 20
		if each.near:
			_text(spot(1202, y + 15), "%s %dm" % [Lang.t(each.near.room), each.near.at.distance_to(run.player.position)], big(12), Color(EDGE, 0.85), 2)
			list_end += 16
		pen.draw_rect(Rect2(spot(1208, y - 11), spot(2, list_end - y + 8)), Color(GOLD, 0.7))
		list_end += 4

## Where the list of goals ends, on a screen of 720.
var list_end := 122.0

## The goals of the list at the side. Equal ones stand on one line: {words, all, near: the nearest that is ready}
func _tasks() -> Array:
	var found := []
	for each in goals.entries:
		if goals.flown(each) < 1 and not each.done:
			continue
		var same := found.filter(func(one): return one.words == each.words)
		if same.is_empty():
			same = [{words = each.words, all = [], near = {}}]
			found.append(same[0])
		same[0].all.append(each)
		if not each.done and each.ready and (same[0].near.is_empty() or each.at.distance_to(run.player.position) < same[0].near.at.distance_to(run.player.position)):
			same[0].near = each
	return found

func _marker(at: Vector3, colour: Color, word: String) -> void:
	var spot := _apart(_on_screen(at))
	_point_out(at, spot, colour)
	for each in [[big(9), Color(0, 0, 0, 0.6)], [big(6), colour]]:
		pen.draw_colored_polygon([spot + Vector2(0, -each[0]), spot + Vector2(each[0] * 0.87, 0), spot + Vector2(0, each[0]), spot + Vector2(-each[0] * 0.87, 0)], each[1])
	_text(spot + Vector2(0, big(26)), "%s %dm" % [Lang.t(word), at.distance_to(run.player.position)] if word else "%dm" % at.distance_to(run.player.position), big(13), colour, 1)

func _draw_damage() -> void:
	var player := run.player
	if not player.alive:
		# The light goes out from the edges of what you see.
		pen.draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.0, 0.03, 0.88 * clampf((run.gone - 1.1) / 1.6, 0, 1)))
	if player.blind > 0:
		pen.draw_rect(Rect2(Vector2.ZERO, size), Color(0.5, 0.25, 0.7, minf(0.45, player.blind)))
	if run.under_water():
		pen.draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0.35, 0.42, 0.16))
	if run.black.overclock > 0 and not run.over:
		# Everyone else is slow: warm light at the edges, that beats.
		var hot := minf(1, run.black.overclock) * (0.7 + 0.3 * sin(run.black.overclock * 9))
		for i in 6:
			var wide := big(12) * (6 - i)
			pen.draw_rect(Rect2(Vector2.ZERO, size).grow(-wide / 2.0), Color(1, 0.62, 0.1, 0.06 * hot), false, wide)
		_text(spot(640, 500), Lang.t("OVERCLOCK  %.1f") % run.black.overclock, big(20), Black.HOT, 1)
	if run.alarm_left > 0 and not run.over:
		# Red light that comes and goes at the edges.
		var much := (0.5 + 0.5 * sin(run.alarm_left * 7)) * minf(1, run.alarm_left)
		for i in 7:
			var far := big(9) * (7 - i)
			pen.draw_rect(Rect2(Vector2.ZERO, size).grow(-far / 2.0), Color(1, 0.08, 0.05, 0.055 * much), false, far)

## Bars of bosses move down when the alarm and a place to hold need two lines above them.
func _lower() -> int:
	return 16 if run.guard_left > 0 and run.alarm_left > 0 else 0

## How long a line of what people say may be. The bar of a boss begins right next to it.
func _wide() -> int:
	return 34 if _boss_shows() else 40

func _draw_top() -> void:
	var clock := run.clock
	var hot := clock.left < 180
	_plate(Rect2(spot(574, 21), spot(132, 36)), Color(1, 0.25, 0.35) if hot else EDGE)
	_text(spot(640, 50), clock.text(), big(32), Color(1, 0.25, 0.35) if hot else Color(0.85, 0.97, 1), 1)
	if run.depth > 1:
		_text(spot(562, 46), Lang.t("DEPTH %d") % run.depth, big(15), Color(0.45, 1, 0.65), 2)
	# One bar for each step of danger, like the depth scale of a diver.
	var danger := clock.danger() * run.build.of("danger")
	for i in 5:
		var full := clampf(danger - i, 0, 1)
		_lean(Rect2(spot(640 + (i - 2.5) * 28, 62), spot(27, 7)), full, EDGE.lerp(Color(1, 0.1, 0.4), i / 4.0))
	if run.guard_left > 0:
		# Under the sign of the alarm, if there is one.
		_text(spot(640, 122 if run.alarm_left > 0 else 92), Lang.t("Hold this place: %d s") % ceili(run.guard_left), big(20), GOLD, 1)
	if not run.over:
		_draw_goals()
	_draw_chips()
	if run.alarm_left > 0:
		_draw_alarm()
	elif clock.water_warning():
		_text(spot(640, 109), "WATER RISING", big(16), Color(0.4, 0.85, 1), 1)
	var awake := _awake_bosses()
	var low := _lower()
	for i in awake.size():
		var boss: Body = awake[i]
		var box := Rect2(spot(400, 120 + low + 42 * i), spot(480, 14))
		var full := clampf(boss.health / boss.max_health, 0, 1)
		_lean(box.grow(big(3)), 1, Color(boss.glow, 0.85), Color.TRANSPARENT)
		_lean(box.grow(big(1.5)), 1, Color(0.05, 0.02, 0.06), Color.TRANSPARENT)
		# What it has just lost stays white for a moment.
		_lean(box, trails.get(boss, full), Color(1, 0.95, 0.85, 0.9), Color.TRANSPARENT)
		_lean(box, full, boss.glow, Color.TRANSPARENT)
		_lean(Rect2(box.position + Vector2(box.size.y * 0.45, 0), Vector2(box.size.x - box.size.y * 0.45, box.size.y * 0.35)), full, Color(1, 1, 1, 0.3), Color.TRANSPARENT)
		if boss is Boss and not boss.second:
			# Here it changes.
			pen.draw_line(spot(645, 116 + low + 42 * i), spot(635, 138 + low + 42 * i), Color.WHITE, big(2))
		_text(spot(640, 154 + low + 42 * i), boss.title, big(18), boss.glow, 1)
	var y := 70.0
	for each in messages:
		var see := minf(1, each.left)
		# They come in from the side.
		var slip := 26 * pow(clampf((each.left - 5.7) / 0.3, 0, 1), 2)
		var lines := break_lines(each.text, _wide())
		pen.draw_rect(Rect2(spot(68 - slip, y - 14), spot(3, lines.size() * 22 - 4)), Color(each.colour, see))
		for line in lines:
			_text(spot(78 - slip, y), line, big(16), Color(each.colour, see))
			y += 22
	# The same cog as at home. It turns while salvage flies to you.
	var wide := _text(spot(1202, 67), "%d" % roundi(purse), big(24), Purse.GOLD, 2)
	Purse.cog(pen, spot(1202, 58) - Vector2(wide + big(20), 0), big(12), clock.elapsed() * (5.0 if run.loot.in_the_air() else 0.0))
	if run.allies:
		_text(spot(1202, 88), "shared with an ally" if run.allies.size() == 1 else Lang.t("shared with %d allies") % run.allies.size(), big(14), SOFT, 2)
	if run.event != "calm":
		_text(spot(1202, 106), Data.EVENTS[run.event].name, big(15), Color(0.6, 1, 0.35) if run.acid else Color(1, 0.7, 0.4), 2)

func _draw_alarm() -> void:
	var on := fmod(run.alarm_left, 0.7) > 0.25
	var box := Rect2(spot(640 - 92, 78), spot(184, 25))
	_plate(box, Run.ALARM_RED, 1, Color(0.75, 0.05, 0.05, 0.85 if on else 0.45))
	# Stripes that run towards the word.
	for way in [-1, 1]:
		for i in 4:
			var x: float = 640 + way * (104 + i * 13 - fmod(run.alarm_left * 26, 13))
			pen.draw_colored_polygon([spot(x - 3 * way, 80), spot(x + 3 * way, 80), spot(x - 2 * way, 101), spot(x - 8 * way, 101)], Color(Run.ALARM_RED, 0.85 - 0.2 * i))
	var next := 0.0
	if run.alarm_waves:
		next = run.alarm_waves.map(func(wave): return wave.left).min()
	# The bar of a boss, or how long you still have to hold a place, needs the place under the sign.
	var short := (_boss_shows() or run.guard_left > 0) and next > 0
	_text(spot(640, 97), "ALARM" if not short else Lang.t("ALARM  %d s") % ceili(next), big(20), Color.WHITE if on else Color(1, 0.6, 0.55), 1)
	if next > 0 and not short:
		_text(spot(640, 119), Lang.t("More enemies in %d s") % ceili(next), big(15), Color(1, 0.85, 0.75), 1)

const ROW := 9
## Every chip you own and every deal you made, as coins at the right side. Equal ones share a coin.
func _draw_chips() -> void:
	var own := owned()
	var top := list_end + 16
	card.below = top + 20
	if own.is_empty() or chart.open > 0:
		return
	_text(spot(1203, top), Lang.t("CHIPS %d") % run.chips.size(), big(13), EDGE, 2)
	for i in own.size():
		var each: Array = own[i]
		var at := spot(1203 - 12 - (i % ROW) * 28, top + 19 + (i / ROW) * 29)
		var what := Card.facts(each[0], each[1])
		var fresh: bool = card.entry.get("id", "") == each[1] and card.entry.get("kind", "") == each[0]
		var turn := card._turn() if fresh else 0.0
		if fresh:
			pen.draw_circle(at, big(15 + 2 * sin(card.age * 9)), Color(what.colour, 0.22))
		Card.coin(pen, at, big(13 if what.has("black") else 12), what.picture, what.colour, turn, 0.6 if fresh else 0.15, false, what.has("black"))
		if each[2] > 1:
			_text(at + Vector2(big(11), big(14)), "x%d" % each[2], big(11), Color.WHITE, 2)
	card.below = top + 19 + ((own.size() - 1) / ROW) * 29 + 18

## What you own: [kind, id, how many].
func owned() -> Array:
	var found := []
	for pair in [["black", run.blacks], ["chip", run.chips], ["deal", run.deals]]:
		for id in pair[1]:
			var same := found.filter(func(one): return one[0] == pair[0] and one[1] == id)
			if same:
				same[0][2] += 1
			else:
				found.append([pair[0], id, 1])
	return found

## Every place for a gun, in the order of the number keys. One more shows as locked until you own the Third Arm.
static func slots(run: Run) -> Array:
	var found := []
	for i in run.gun_slots():
		if i >= run.player.guns.size():
			found.append({state = "empty", name = "", shape = "", fused = false})
			continue
		var gun := run.player.guns[i]
		var shape := run._gun_id(gun).split("+")[-1]
		found.append({state = "held" if i == run.player.held and not run.carrying else "full", name = gun.data.name, shape = shape, fused = gun.data.has("about")})
	if "third_gun" not in run.save.data.augmentations:
		found.append({state = "locked", name = "Third Arm", shape = "", fused = false})
	return found

func _dots(rows: Array, middle: Vector2, dot: float, colour: Color) -> void:
	dots(pen, rows, middle, dot, colour)

func dots(on: CanvasItem, rows: Array, middle: Vector2, dot: float, colour: Color) -> void:
	var from := (middle - Vector2(rows[0].length(), rows.size()) * dot / 2).round()
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "#":
				on.draw_rect(Rect2(from + Vector2(x, y) * dot, Vector2(dot, dot)), colour)

func _draw_slots() -> void:
	var all := Hud.slots(run)
	var x := 1214.0 - all.size() * 52 + 4
	for i in all.size():
		var each: Dictionary = all[i]
		var box := Rect2(spot(x, 554), spot(48, 30))
		var ink := EDGE if each.state == "held" else Color(SOFT, 0.75)
		if each.fused:
			ink = PINK
		if each.state == "held":
			_plate(box, ink, 1, Color(ink.r * 0.25, ink.g * 0.25, ink.b * 0.3, 0.8))
		else:
			_plate(box, ink, 0.55)
		if each.shape:
			_dots(SHAPES[each.shape], box.get_center() + spot(2, 2), maxf(1, roundf(size.y / 360.0)), ink)
		elif each.state == "locked":
			_dots(LOCK, box.get_center(), maxf(1, roundf(size.y / 360.0)), Color(SOFT, 0.4))
		else:
			# On a narrow screen the word is smaller, so that it stays inside.
			var wide := font.get_string_size(Lang.t("EMPTY"), HORIZONTAL_ALIGNMENT_LEFT, -1, big(12)).x
			_text(box.get_center() + spot(0, 6), "EMPTY", mini(big(12), int(big(12) * (box.size.x - big(6)) / wide)), Color(SOFT, 0.6), 1)
		if each.state != "locked":
			_text(spot(x + 3, 551), str(i + 1), big(12), ink)
		x += 52

func _draw_bottom() -> void:
	var player := run.player
	# The bowl with your health is on the left, and your Surge runs around it. Rounds on the right.
	var part := clampf(run.surge / run.surge_needed(), 0, 1) if run.level < run.most_levels else 1.0
	var bowl_at := spot(BOWL.x, BOWL.y)
	const FROM := 0.95
	const TO := -0.75
	pen.draw_arc(bowl_at, big(77), TO, FROM, 32, Color(0.02, 0.025, 0.08, 0.7), big(8))
	pen.draw_arc(bowl_at, big(77), TO, FROM, 32, Color(PINK, 0.22), big(4))
	if part > 0.01:
		pen.draw_arc(bowl_at, big(77), FROM + (TO - FROM) * part, FROM, 32, PINK, big(4))
		pen.draw_circle(bowl_at + Vector2.from_angle(FROM + (TO - FROM) * part) * big(77), big(3.5), PINK.lightened(0.5))
	_text(spot(BOWL.x + 58, 676), Lang.t("SURGE %d") % run.level, big(16), PINK.lightened(0.45))
	var gun := player.gun()
	var few: bool = gun.ammo * 4 <= gun.most
	var ink := Color(1, 0.25, 0.42) if few else Color(0.85, 0.97, 1)
	_draw_slots()
	_plate(Rect2(spot(1034, 589), spot(180, 84)), ink if few else EDGE)
	_text(spot(1204, 607), gun.data.name, big(14), SOFT, 2)
	if gun.reloading > 0:
		_lean(Rect2(spot(1046, 659), spot(156, 7)), 1 - gun.reloading / gun.data.reload, EDGE)
		_text(spot(1202, 645), "RELOADING", big(20), EDGE, 2)
	else:
		var wide_max := _text(spot(1202, 648), "/%d" % gun.most, big(18), SOFT, 2)
		_text(spot(1202, 648) - Vector2(wide_max + big(6), 0), str(gun.ammo), big(38), ink, 2)
		# One stroke for each round, or for each few in a long magazine.
		var strokes := mini(gun.most, 30)
		for i in strokes:
			var on: bool = i < ceili(gun.ammo * strokes / float(gun.most))
			_lean(Rect2(spot(1202 - (i + 1) * 156.0 / strokes, 659), Vector2(maxf(3, spot(156.0 / strokes, 0).x), spot(0, 7).y)), 1, ink if on else Color(0.16, 0.18, 0.28, 0.85), Color.TRANSPARENT)
	var all := abilities()
	var wide := minf(120, 560.0 / all.size())
	var x := 640 - all.size() * wide / 2
	for each in all:
		var ready: bool = each[2] <= 0
		var known: Dictionary = waits.get(each[0] + each[1], {most = 0.0, since = 9.0})
		var box := Rect2(spot(x + 3, 648), spot(wide - 6, 36))
		# It flashes when it is back.
		var fresh := clampf(1 - known.since / 0.7, 0, 1) if ready else 0.0
		_plate(box, EDGE if ready else Color(0.45, 0.5, 0.6), 1.0 if ready else 0.6, Color(0.02, 0.025, 0.08, 0.62).lerp(Color(EDGE, 0.85), fresh))
		if not ready and each[2] != INF and known.most > 0:
			var done: float = clampf(1 - each[2] / known.most, 0, 1)
			pen.draw_rect(Rect2(box.position + spot(2, 0) + Vector2(0, box.size.y * (1 - done)), Vector2(box.size.x - spot(4, 0).x, box.size.y * done)), Color(EDGE, 0.13))
		var key: String = Lang.t(each[0])
		var key_wide := 20.0 if key.length() == 1 else 34.0
		var cap := Rect2(spot(x + 9, 656), spot(key_wide, 20))
		pen.draw_rect(cap, EDGE if ready else Color(0.2, 0.23, 0.32, 0.9))
		_plain(cap.get_center() + Vector2(-font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, big(15 if key.length() == 1 else 11)).x / 2, big(5 if key.length() == 1 else 4)), key, big(15 if key.length() == 1 else 11), Card.INK if ready else SOFT)
		var room := wide - key_wide - 22
		_text_in(spot(x + key_wide + 15, 671 if ready else 664), each[1], 13, Color.WHITE if ready else Color(0.55, 0.62, 0.68), room)
		if not ready:
			_text(spot(x + key_wide + 15, 679), Lang.t("DOWN") if each[2] == INF else "%d s" % ceili(each[2]), big(12), Color(1, 0.5, 0.5) if each[2] == INF else SOFT)
		x += wide

## What you can do here, and how far you are with it.
func _draw_focus(middle: Vector2) -> void:
	var words := ""
	var press := false
	var focus: Node3D = run.focus
	var part := run.work_done()
	# The bar goes back while you see it, also after you have walked away.
	if part > 0 and focus != run.working:
		focus = run.working
	if focus is Item:
		words = Lang.t(focus.label)
		if focus.kind == "creature":
			words = Lang.t("Catch the %s") % Lang.t(Data.PETS[focus.id].name)
		press = focus.kind in Item.QUICK
		if focus.kind == "idol":
			words = Lang.t("Make the deal")
		elif focus.kind == "snack":
			words = Lang.t("A can of brine: %d salvage") % Run.CAN
		elif focus.kind in ["chip", "gun"]:
			# The box over it says it all.
			return
	elif focus is Diver:
		if focus.down:
			words = Lang.t("Pick up %s") % Lang.t(focus.title)
		elif focus.refused > 0:
			_text(Vector2(middle.x, middle.y + big(98)), "This invader will not talk now", big(17), SOFT, 1)
			return
		else:
			press = true
			words = Lang.t("Offer a deal: finish together, split everything")
	if words == "":
		return
	var ink := STRIPE
	var tall := 34 if press else 58
	var wide := maxf(big(236), font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, big(17)).x + big(68))
	var box := Rect2(middle + Vector2(-wide / 2, big(78)), Vector2(wide, big(tall)))
	Card.frame(pen, box, EDGE, 1, size.y / 720.0)
	var key := Rect2(box.position + Vector2(big(14), big(7)), Vector2(big(21), big(20)))
	var held: bool = run.player.controls.use and not press
	pen.draw_rect(key, Color.WHITE if held else ink)
	_plain(key.position + Vector2(big(6), big(16)), "E", big(16), Card.INK)
	_plain(box.position + Vector2(big(45), big(23)), words, big(17), Color.WHITE)
	if press:
		return
	_draw_work(Rect2(box.position + Vector2(big(14), big(35)), Vector2(wide - big(66), big(14))), part, run.working != null and run.working.tended_last if part > 0 else true)
	_plain(Vector2(box.end.x - big(45), box.position.y + big(47)), "%d%%" % roundi(part * 100) if part > 0 else Lang.t("HOLD"), big(13), Color.WHITE if part > 0 else SOFT)

const STRIPE := Color(0.25, 1, 0.5)
const BACK := Color(1, 0.5, 0.16)

## Slanted pieces that light up one by one. When you let go they turn orange and go out again.
func _draw_work(box: Rect2, part: float, rising: bool) -> void:
	var many := Run.NOTCHES
	var step := box.size.x / many
	var lean := box.size.y * 0.45
	var full := part * many
	for i in many:
		var left := box.position.x + i * step
		var much := clampf(full - i, 0, 1)
		var shape := PackedVector2Array([Vector2(left + lean, box.position.y), Vector2(left + step - big(3) + lean, box.position.y), Vector2(left + step - big(3), box.end.y), Vector2(left, box.end.y)])
		pen.draw_colored_polygon(shape, Color(0.1, 0.16, 0.2, 0.9))
		if much < 0.03:
			continue
		var ink := EDGE.lerp(STRIPE, i / float(many - 1)) if rising else BACK
		var last := i == int(ceilf(full)) - 1
		if last:
			# The newest piece is the brightest, and glows.
			ink = ink.lightened(0.45)
			var glow := PackedVector2Array()
			for point in shape:
				glow.append(point + (point - Vector2(left + step / 2, box.get_center().y)) * 0.35)
			pen.draw_colored_polygon(glow, Color(ink, 0.25))
			shape[1] = shape[0].lerp(shape[1], much)
			shape[2] = shape[3].lerp(shape[2], much)
			if much < 0.15:
				continue
		pen.draw_colored_polygon(shape, ink)
		pen.draw_line(shape[0], shape[1], ink.lightened(0.5), big(2))

## Words without a dark edge, for on a dark box.
func _plain(at: Vector2, words: String, size: int, colour: Color) -> void:
	pen.draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)

func _draw_build() -> void:
	var own := owned()
	var many := clampi(ceili(own.size() / 11.0), 1, 3)
	var tall := maxi(1, ceili(own.size() / float(many)))
	var column := 560.0 if many < 3 else 392.0
	var wide := column * many + 30
	var box := Rect2(spot(640 - wide / 2, 112), spot(wide, 56 + tall * 40))
	Card.frame(pen, box, EDGE, 1, size.y / 720.0)
	_text(box.position + spot(22, 32), "YOUR CHIPS AND DEALS", big(18), EDGE)
	if own.is_empty():
		_text(box.position + spot(22, 66), "Nothing yet. Open chests, crack the vault, and take chips from elites", big(14), SOFT)
	for i in own.size():
		var each: Array = own[i]
		var what := Card.facts(each[0], each[1])
		var at := box.position + spot(22 + (i / tall) * column, 64 + (i % tall) * 40)
		Card.coin(pen, at + spot(12, 0), big(15), what.picture, what.colour, 0, 0, false, what.has("black"))
		var name: String = what.name + ("  x%d" % each[2] if each[2] > 1 else "")
		var far := _text(at + spot(36, -1), name, big(15), what.colour)
		_text_in(at + spot(36, 14), what.about, 13, Color.WHITE, column - 52)
		var hint := waits_for(each[0], each[1])
		if hint:
			_text_in(at + spot(36, -1) + Vector2(far + big(10), 0), hint, 12, Color(0.78, 0.55, 1), column - 62 - far * 720.0 / size.y)

## Words that get smaller when they would be wider than this.
func _text_in(at: Vector2, words: String, points: float, colour: Color, wide: float, align := 0) -> void:
	words = Lang.t(words)
	var room := wide * size.x / 1280.0
	_text(at, words, int(big(points) * minf(1, room / maxf(1, font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, big(points)).x))), colour, align)

## Which other chip this one waits for, so that both wake up a black one.
func waits_for(kind: String, id: String) -> String:
	if kind != "chip" or Data.black_of(id) == "":
		return ""
	var black := Data.black_of(id)
	if black in run.blacks:
		return Lang.t("Woke %s") % Lang.t(Data.BLACK[black].name)
	return Lang.t("Waits for %s") % Lang.t(Data.CHIPS[Data.partner(id)].name)
