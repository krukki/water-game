extends SceneTree
## Prints the map: godot --headless --path game -s res://tests/map.gd -- <height>
func _init() -> void:
	var level := float(OS.get_cmdline_user_args()[0])
	var city := City.new(1)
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
			if City.LIFT.has_point(Vector2i(x, z)):
				mark = "L"
			line += mark
		print(line)
	quit()
