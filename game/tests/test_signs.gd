extends "res://tests/suite.gd"
## Every sign can be read: none hangs in front of another.

const SETS := [["DOCKS", "REACTOR", "BAZAAR", "FOOD COURT"], ["ARCADE", "CLINIC", "THE SINK", "BATHHOUSE"], ["CARGO LOCK", "THE PIT", "NIGHT MARKET", "PUMPS"], ["STORES", "COOLING", "GUARD POST", "AQUARIUM"],
	["THE BLOCK", "THE WELL", "SLAUGHTERHOUSE", "TRAM STOP"], ["THE STACK", "THE HOIST", "SALT CHURCH", "GREENHOUSE"], ["LOST CARGO", "LAUNDRY", "THEATRE"], ["CROSSING", "LUCKY LUNG", "SERVERS"], ["OVERPASS", "GARAGE", "TEA HOUSE"], ["ROOFTOPS", "CAPSULE INN", "CHOP SHOP"]]

func test_no_sign_hides_another() -> void:
	for i in SETS.size():
		var save := Save.new("user://test_signs.json")
		save.data = Save.DEFAULTS.duplicate(true)
		var run := Run.new()
		run.manual = true
		run.quiet = true
		run.setup(save, {number = 7 + i, objective = "reactor", boss = "warden", event = "calm", rivals = [], halls = SETS[i]})
		tree.root.add_child(run)
		var view := CityView.new()
		view.build(run)
		run.add_child(view)
		var signs := []
		for label: Label3D in view.find_children("*", "Label3D", true, false):
			var box := label.get_aabb()
			signs.append({at = label.global_transform, half = Vector2(box.size.x, box.size.y) / 2, words = label.text, kind = label.get_parent()})
		check(signs.size() > 12, "there are signs: %d" % signs.size())
		for each in view.street.screens:
			var stand: Node3D = each.stand
			for one in signs:
				if one.kind == stand:
					one.half = Vector2(each.wide, each.wide / 2) / 2
					one.at = stand.global_transform
		for a in signs.size():
			for b in range(a + 1, signs.size()):
				var one: Dictionary = signs[a]
				var other: Dictionary = signs[b]
				if one.at.basis.z.normalized().dot(other.at.basis.z.normalized()) < 0.7:
					continue
				var gap: Vector3 = one.at.affine_inverse() * other.at.origin
				if absf(gap.z) < 2.6 and absf(gap.x) < one.half.x + other.half.x and absf(gap.y) < one.half.y + other.half.y:
					check(false, "market %d %s: \"%s\" and \"%s\" %s" % [7 + i, run.city.halls[run.city.hall_at(one.at.origin)].name, one.words, other.words, gap.snappedf(0.1)])
		run.free()
