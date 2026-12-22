extends RefCounted
var tree: SceneTree
var problems: Array[String] = []

func check(passed: bool, what: String) -> void:
	if not passed:
		problems.append(what)

func same(got, wanted, what: String) -> void:
	check(got == wanted, "%s: got %s, wanted %s" % [what, got, wanted])

func near(got: float, wanted: float, what: String, within := 0.001) -> void:
	check(absf(got - wanted) <= within, "%s: got %s, wanted %s" % [what, got, wanted])
