extends "res://tests/suite.gd"

## From the market back to the tiles in which a hall was drawn.
func _local(there: Dictionary, at: Vector3) -> Vector3:
	return Vector3(at.x - there.plot.origin.x, at.y, at.z - there.plot.origin.y)

## Pillars once stood in the doorways of the bathhouse. This looks at every side where a tunnel may come in, on both floors.
func test_nothing_stands_in_a_doorway() -> void:
	const WAYS := {"N": Vector2i(0, -1), "E": Vector2i(1, 0), "S": Vector2i(0, 1), "W": Vector2i(-1, 0)}
	Furnish.bare = true
	for name: String in Halls.ALL:
		var city := City.new(1, [name])
		var there: Dictionary = city.hall(name)
		var which := city.halls.find(there)
		for level in 2:
			for side: String in Halls.ALL[name].get(["low", "high"][level], "").split(" ", false):
				var way: Vector2i = WAYS[side[0]]
				var inner: int = int(side.substr(1)) if side.length() > 1 else (there.cells.size.x - 1 if way.x > 0 else 0)
				var cell: Vector2i = there.cells.position + Vector2i(inner, 0)
				var wall: float = Tunnels._wall(city, which, cell, way, level)[0]
				var out := Vector3(way.x, 0, way.y)
				var middle := Vector3((cell.x + 0.5) * Layout.CELL, level * City.UP + 0.9, (cell.y + 0.5) * Layout.CELL)
				for aside in [-1.6, -0.8, 0.0, 0.8, 1.6]:
					var from: Vector3 = middle + out * (wall - 1.2) + out.cross(Vector3.UP) * aside
					var free: float = city.ray(from, -out, 9).distance + 1.2
					check(free > 3.4, "%s: something stands %.1f m behind doorway %s on floor %d, at %s" % [name, free, side, level, _local(there, from - out * (free - 1.2))])
					check(city.top_under(from) > level * City.UP - 0.7, "%s: no floor behind doorway %s on floor %d" % [name, side, level])
	Furnish.bare = false
