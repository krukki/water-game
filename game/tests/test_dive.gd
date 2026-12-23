extends "res://tests/suite.gd"
## Going deeper instead of home.

const PATH := "user://test_dive.json"

func _save(changes := {}) -> Save:
	var save := Save.new(PATH)
	save.data = Save.DEFAULTS.duplicate(true)
	save.data.merge(changes, true)
	return save

func _run(save: Save, what := {}) -> Run:
	var run := Run.new()
	run.manual = true
	run.quiet = true
	run.setup(save, {number = 7, objective = "data", boss = "warden", event = "calm", rivals = []}.merged(what, true))
	run.hack_wait = 9999
	for body in run.bodies.duplicate():
		if body is Enemy:
			run.remove(body)
	return run

func _again() -> Save:
	return Save.new(PATH)

func test_a_build_goes_through_three_depths() -> void:
	var run := _run(_save({augmentations = ["third_gun"]}))
	run.chips = ["leaky_pipes", "echo"]
	run.take_chip("live_wire")
	run.accept_deal("golden_teeth")
	run._take_gun("ak47")
	run.player.guns.append(Gun.new(Data.gun("deagle+shotgun")))
	run.level = 9
	run.refresh_build()
	run.pot = 200
	run.kills = 40
	run.player.health = 61
	run.wake_boss()
	run.boss.hurt(999999, run.player)
	run.player.health = 61
	var carried := run.pot
	run.dive()
	check(run.over, "this market is over")
	check(run.save.data.breach.is_empty(), "closing the game now is not dying")
	run.free()
	for depth in [2, 3]:
		# As if the game had been closed in between.
		var save := _again()
		check(not save.settle_abandoned(), "stopping at the dock costs nothing")
		same(save.data.salvage, 0, "nothing is home yet")
		var offer := Dive.offer(save)
		same(offer.depth, depth, "how deep")
		run = _run(save, offer)
		check(save.data.dive.is_empty(), "nothing waits at the dock any more")
		check(not save.data.breach.is_empty(), "closing the game now is dying")
		same(run.pot, carried, "salvage at depth %d" % depth)
		same(run.chips, ["leaky_pipes", "echo", "live_wire"], "chips")
		same(run.blacks, ["power_line"], "black chips")
		same(run.deals, ["golden_teeth"], "deals")
		same(run.player.guns.map(run._gun_id), ["glock", "ak47", "deagle+shotgun"], "guns")
		check(run.level >= 9, "Surge")
		near(run.player.health, 61, "health", 0.1)
		near(run.build.of("power_line"), 1, "the black chip works", 0)
		check(run.clock.danger() > [0, 0, 1.5, 2.3][depth], "danger starts at %.1f" % run.clock.danger())
		var before := run.pot
		run.gain_salvage(100)
		near(run.pot - before, 100 * run.build.of("salvage") * [0, 0, 1.5, 2.0][depth], "salvage at depth %d" % depth, 1)
		run.wake_boss()
		same(run.bosses.size(), 1 if depth == 2 else 2, "bosses at depth %d" % depth)
		if depth == 3:
			check(run.bosses[0].id != run.bosses[1].id, "two different ones")
			var first := run.bosses[0]
			run.goals()
			same(run.goals().size(), 2, "both are goals")
			first.hurt(999999, run.player)
			check(not run.done, "one of them is not enough")
			check(run.boss and run.boss.alive and run.boss != first, "the other one is still here")
		run.boss.hurt(999999, run.player)
		check(run.done, "and then it is over")
		carried = run.pot
		if depth == 2:
			run.player.health = 61
			run.dive()
			run.free()
	run.escape()
	same(run.save.data.salvage, carried, "all of it comes home")
	same(run.save.data.escapes, 1, "one escape")
	same(run.result.depth, 3, "the result says how deep")
	check(run.result.kills >= 40, "kills of all depths")
	same(run.save.data.powers.size(), 4, "every boss power is kept")
	run.free()

func test_powers_and_creatures_are_safe_at_the_dock() -> void:
	var run := _run(_save())
	run.new_pets.append("coin_crab")
	run.wake_boss()
	run.boss.hurt(999999, run.player)
	run.dive()
	run.free()
	run = _run(_again(), Dive.offer(_again()))
	run.pot = 100
	run.die()
	var save := _again()
	check("coin_crab" in save.data.pets, "the creature")
	check("arc" in save.data.powers, "the power")
	same(save.data.salvage, 50, "half of what you carried")
	same(save.data.deaths, 1, "one death")
	run.free()

func test_going_home_from_the_dock_another_day() -> void:
	var run := _run(_save(), {daily = "2026-12-23"})
	run.pot = 120
	run.complete()
	run.dive()
	var pot: int = run.save.data.dive.pot
	run.free()
	var save := _again()
	same(Dive.leave(save), pot, "what you carried")
	same(save.data.salvage, pot, "is home")
	same(save.data.escapes, 1, "an escape")
	check("neon" in save.data.skins, "and its paint")
	check(save.data.dive.is_empty(), "the submarine is gone")
	same(int(save.data.daily["2026-12-23"].depth), 1, "the daily dive counts")
	same(Dive.leave(save), 0, "only once")

func test_closing_the_game_down_there_is_dying() -> void:
	var run := _run(_save())
	run.pot = 300
	run.complete()
	run.dive()
	var pot: int = run.save.data.dive.pot
	run.free()
	run = _run(_again(), Dive.offer(_again()))
	run.free()
	var save := _again()
	check(save.settle_abandoned(), "noticed")
	same(save.data.salvage, pot / 2, "half of it comes home")
	same(save.data.deaths, 1, "a death")

func test_you_cannot_dive_before_it_is_done() -> void:
	var run := _run(_save())
	run.dive()
	check(not run.over, "the boss first")
	run.clock.left = -5
	run.dive()
	check(not run.over, "not when you only fled either")
	run.free()

func test_the_dock_asks_when_someone_can_answer() -> void:
	var run := _run(_save())
	var asked := [0]
	run.docked.connect(func(): asked[0] += 1)
	run.complete()
	run.player.place = run.city.dock
	run.player.controls.use = true
	for i in 120:
		run.step(1.0 / 30)
	same(asked[0], 1, "asked once, although E is still down")
	check(not run.over, "nothing happens before you choose")
	run.free()

func test_the_daily_dive_is_the_same_for_everyone() -> void:
	var from := {number = 1234, boss = "warden", objective = "data", daily = "2026-12-23"}
	same(Dive.below(from, []), Dive.below(from, Data.BOSSES.keys()), "the same market below")
	var deeper := from
	for depth in range(2, 9):
		deeper = Dive.below(deeper, [])
		same(deeper.depth, depth, "one deeper")
		check(deeper.boss not in deeper.also, "never the same boss twice")
		check(Dive.score(100, 10, 5, Dive.finished(depth, 100)) > Dive.score(100, 10, 5, Dive.finished(depth - 1, 100)), "deeper is worth more")

func test_a_broken_dive_is_dropped() -> void:
	for odd in [{pot = 5}, {offer = 4}, {offer = {boss = "nobody", objective = "data"}}, {offer = {boss = "warden", objective = 7}}]:
		check(Dive.tidy(odd).is_empty(), "dropped: %s" % [odd])
	var fair := Dive.tidy({offer = {boss = "warden", objective = "data", event = 3, also = "x", daily = 4}, chips = ["echo", 4, "nothing"], guns = "glock", held = 9, pot = "much", best = 3})
	same(fair.chips, ["echo"], "only what exists")
	same(fair.guns, ["glock"], "always a gun")
	same(fair.held, 0, "in your hand")
	same(fair.offer.depth, 2, "a depth")

func test_surge_goes_further_down_there() -> void:
	var save := _save()
	var run := _run(save)
	run.gain_surge(99999)
	same(run.level, Run.MOST_LEVELS, "the most up here")
	run.complete()
	run.dive()
	run.free()
	run = _run(save, Dive.offer(save))
	run.gain_surge(99999)
	check(run.level > Run.MOST_LEVELS, "more down there")
	run.free()
