extends SceneTree
## Prints the map: godot --headless --path game -s res://tests/map.gd -- <height> [number] [HALL_NAMES...]
func _init() -> void:
	var level := float(OS.get_cmdline_user_args()[0])
	var words := OS.get_cmdline_user_args()
	var city := City.new(int(words[1]) if words.size() > 1 else 1, Array(words.slice(2)).map(func(w): return w.replace("_", " ")))
	print(city.halls.map(func(h): return h.name), "\n", city.tunnels.map(func(t): return t.kind))
	for z in City.DEEP:
		var line := ""
		for x in City.WIDE:
			var tile := z * City.WIDE + x
			var mark := " " if city.near[tile].is_empty() else "#"
			for node in range(city.first[tile], city.first[tile] + city.many[tile]):
				var y := city.nodes[node].y
				if y > level - 0.1 and y < level + 4.6:
					mark = ("." if absf(y - level) < 0.1 else "/") if city.home[node] >= 0 else "x"
					break
			if city._lifted(tile):
				mark = "L"
			line += mark
		print(line)
	quit()
