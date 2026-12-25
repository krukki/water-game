extends "res://tests/suite.gd"
## Flaws that came to light when an automatic player went through many whole Breaches.

func _run(more := {}) -> Run:
	var save := Save.new("user://test_soak.json")
	save.data = Save.DEFAULTS.duplicate(true)
	save.data.merge(more, true)
	Game.save = save
	var run := Run.new()
	run.manual = true
	run.setup(save, {number = 7, objective = "reactor", boss = "warden", event = "calm", rivals = [], halls = ["BAZAAR", "THE SINK"]})
	tree.root.add_child(run)
	run.quiet = true
	for body in run.bodies.duplicate():
		if body is Enemy:
			run.remove(body)
	return run

## Every place where you can stand with your face to a wall, and what you put down there.
func test_what_you_put_down_stays_on_your_side_of_the_wall() -> void:
	var run := _run()
	var luck := RandomNumberGenerator.new()
	luck.seed = 3
	var walls := 0
	for i in 400:
		var at := run.city.node_position(luck.randi() % run.city.count())
		var way := Vector3.FORWARD.rotated(Vector3.UP, luck.randf() * TAU)
		for far: float in [1.6, 14.0]:
			walls += int(run.city.ray(at + Vector3.UP, way, far).distance < far)
			var spot := run.in_front(at, way, far)
			check(spot.y < at.y + 1.01 and spot.y > -9 and run.city.airy(spot + Vector3.UP * 0.5, 0.15), "from %s, %.1f m ahead: %s" % [at, far, spot])
			check(run.city.sees(at + Vector3.UP, Vector3(spot.x, at.y + 1, spot.z)), "%s is behind a wall from %s" % [spot, at])
	check(walls > 50, "only %d walls" % walls)
	run.free()

func test_the_lure_and_the_turret_stay_inside() -> void:
	var run := _run({crew = ["siren"], team = ["siren"]})
	# Close to the hull, looking at it.
	var edge := run.city.spot_in("BAZAAR", Vector3(24.5, 0, 12.5))
	for i in 8:
		run.player.place = edge
		run.player.yaw = i * TAU / 8
		run.lure(run.in_front(edge, run.player.facing(), 14), 7)
		run.turret_wait = 0
		run.place_turret(run.in_front(edge, run.player.facing(), 1.6))
		run.player.yaw = i * TAU / 8
		for body in run.bodies:
			if body is Helper:
				check(body.place.y < edge.y + 4 and not run.city.inside(body.place + Vector3.UP * 0.3), "%s stands at %s" % [body, body.place])
	run.free()

## Its bite can end the fight at once: whoever it bit may be gone, or on its side, before it looks again.
func test_an_eel_that_loses_its_prey_as_it_bites() -> void:
	var run := _run()
	var eel := Eel.new()
	eel.run = run
	var prey := Prey.new()
	prey.run = run
	prey.eel = eel
	eel.look = Rig.new()
	eel.target = prey
	eel.reach = 3
	eel.wait = 0
	eel._fight(0.05)
	check(prey.bitten and eel.target == null, "the fight is over")
	eel.look.free()
	eel.free()
	prey.free()
	run.free()

class Prey extends Body:
	var eel: Eel
	var bitten := false
	func hurt(_much: float, _from: Body, _head := false) -> void:
		bitten = true
		eel.target = null
