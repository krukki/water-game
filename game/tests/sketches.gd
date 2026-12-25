extends RefCounted
## Draws parts of the display into files without opening the game: sh game/sketch.sh
## Everything they draw is written down here, and tools/sketch.py paints it.

## Takes the same orders as something on the screen.
class Paper:
	var orders := []
	func _colour(c: Color) -> Array: return [c.r, c.g, c.b, c.a]
	func _points(all) -> Array: return Array(all).map(func(p): return [p.x, p.y])
	func draw_rect(box: Rect2, c: Color, _full := true, _wide := 1.0) -> void:
		orders.append({what = "shape", at = _points([box.position, box.position + Vector2(box.size.x, 0), box.end, box.position + Vector2(0, box.size.y)]), c = _colour(c)})
	func draw_colored_polygon(all: PackedVector2Array, c: Color) -> void:
		orders.append({what = "shape", at = _points(all), c = _colour(c)})
	func draw_polyline(all: PackedVector2Array, c: Color, wide := 1.0, _smooth := false) -> void:
		orders.append({what = "line", at = _points(all), c = _colour(c), wide = wide})
	func draw_circle(at: Vector2, far: float, c: Color) -> void:
		draw_colored_polygon(PackedVector2Array(range(48).map(func(i): return at + Vector2.from_angle(i * TAU / 48) * far)), c)
	func draw_arc(at: Vector2, far: float, from: float, to: float, count: int, c: Color, wide := 1.0, _smooth := false) -> void:
		draw_polyline(PackedVector2Array(range(count + 1).map(func(i): return at + Vector2.from_angle(lerpf(from, to, i / float(count))) * far)), c, wide)
	func draw_string(_font: Font, at: Vector2, words: String, _align := 0, _w := -1.0, tall := 16, c := Color.WHITE) -> void:
		orders.append({what = "words", at = [at.x, at.y], words = words, tall = tall, c = _colour(c), wide = 0})
	func draw_string_outline(_font: Font, at: Vector2, words: String, _align := 0, _w := -1.0, tall := 16, wide := 1, c := Color.WHITE) -> void:
		orders.append({what = "words", at = [at.x, at.y], words = words, tall = tall, c = _colour(c), wide = wide})

func draw(folder: String) -> void:
	var screen := Vector2(1280, 720)
	for language in ["en", "pt"]:
		Lang.now = language
		for each in [["new", 0, 0, 0, 0], ["some", 1240, 12, 5, 3], ["bad", 38, 2, 31, -8], ["rich", 28460, 148, 96, 10]]:
			var purse := Purse.new()
			purse.tell({salvage = each[1], escapes = each[2], deaths = each[3], reputation = each[4]})
			if each[0] == "some":
				purse.tell({salvage = each[1] - 60, escapes = each[2], deaths = each[3], reputation = each[4]})
				purse.live(0.2)
			_keep(folder, "purse_%s_%s" % [each[0], language], func(on): purse.paint(on, screen), screen)
			purse.free()
		var lesson := Lesson.new()
		for step in Lesson.STEPS.size():
			lesson.step = step
			lesson.age = 2.0
			_keep(folder, "lesson_%d_%s" % [step, language], func(on):
				lesson.paint(on, screen)
				on.draw_circle(lesson.place()[0], lesson.place()[1], Color(0.1, 0.6, 1, 0.8)), screen)
		lesson.free()

func _keep(folder: String, name: String, draws: Callable, screen: Vector2) -> void:
	var paper := Paper.new()
	draws.call(paper)
	var file := FileAccess.open("%s/%s.json" % [folder, name], FileAccess.WRITE)
	file.store_string(JSON.stringify({size = [screen.x, screen.y], orders = paper.orders}))
