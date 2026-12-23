extends "res://tests/suite.gd"
## The gun bench, burning bullets, and what the last screen tells you.
const DT := 1.0 / 60.0

func _run(change := {}) -> Run:
	var save := Save.new("user://test_bench.json")
	save.data = Save.DEFAULTS.duplicate(true)
	save.data.merge(change, true)
	var run := Run.new()
	run.manual = true
	run.quiet = true
	run.setup(save, {number = 7, objective = "data", boss = "warden", event = "calm", rivals = [], halls = ["BAZAAR"]})
	tree.root.add_child(run)
	run.hack_wait = 9999
	for body in run.bodies.duplicate():
		if body is Enemy:
			run.remove(body)
	run.player.bot = Bot.new(run)
	run.player.bot.idle = true
	run.player.place = run.city.spot_in("BAZAAR", Vector3(16.5, 0, 12.5))
	run.player.position = run.player.place
	return run

func _enemy(run: Run, x: float, z := 12.5) -> Enemy:
	var one := run.spawn("enforcer", run.city.spot_in("BAZAAR", Vector3(x, 0, z)))
	one.stun = 99
	one.max_health = 9999
	one.health = 9999
	return one

func test_buying_and_putting_on() -> void:
	var data := Save.DEFAULTS.duplicate(true)
	data.salvage = 250
	check(Bench.buy(data, "ak47", "barrel", "long"), "bought")
	same(data.salvage, 130, "paid")
	check(not Bench.buy(data, "ak47", "barrel", "long"), "only once")
	check(not Bench.buy(data, "ak47", "paint", "gold"), "too expensive")
	same(Bench.on(data, "ak47").barrel, "long", "it is on")
	near(Bench.gun(data, "ak47").range, Data.GUNS.ak47.range * 1.3, "reaches further", 0.01)
	same(Bench.gun(data, "glock"), Data.gun("glock"), "only on the one gun")
	Bench.put(data, "ak47", "barrel", "long")
	same(Bench.on(data, "ak47").barrel, "", "off")
	check(Bench.owns(data, "ak47", "long"), "but still yours")
	same(Save.DEFAULTS.bench, {}, "the start stays as it was")
	same(Bench.NONE.owned, [], "and so does nothing")

func test_a_fusion_keeps_the_parts_of_both() -> void:
	var data := Save.DEFAULTS.duplicate(true)
	data.bench = {ak47 = {owned = ["heavy"], barrel = "heavy", sight = "", paint = ""}, glock = {owned = ["scope"], barrel = "", sight = "scope", paint = ""}}
	var made := Bench.gun(data, "ak47+glock")
	near(made.damage, Data.gun("ak47+glock").damage * 1.12, "hits harder", 0.01)
	same(made.zoom, 0.5, "and sees far")
	same(made.name, Data.FUSIONS["ak47+glock"].name, "the same name")

func test_a_strange_save_is_cleaned() -> void:
	var clean := Bench.tidy({glock = {owned = ["long", "nonsense", 4, "long"], barrel = "heavy", sight = 3, paint = "gold"}, banana = {}, ak47 = "x"})
	same(clean, {glock = {owned = ["long"], barrel = "", sight = "", paint = ""}}, "only what is real")
	same(Moments.tidy({kind = "boss", much = 3, worth = 2, at = 1, more = "nobody"}), {}, "no such boss")
	same(Moments.tidy(null), {}, "nothing")

func test_it_is_worth_saving_for() -> void:
	check(Bench.total() > 20000, "%d salvage" % Bench.total())

func test_every_part_fits_every_gun() -> void:
	for id in Data.GUNS:
		for slot in Bench.PARTS:
			for part in Bench.PARTS[slot]:
				var gun := Models.make(id)
				var before := gun.find_children("*", "MeshInstance3D", true, false).size()
				var end: float = gun.find_child("muzzle", true, false).position.z
				var has := Bench.NONE.duplicate(true)
				has[slot] = part
				Bench.fit(gun, has, 0.1)
				var now := gun.find_children("*", "MeshInstance3D", true, false).size()
				check(now > before if slot != "paint" else now == before, "%s %s" % [id, part])
				if slot == "barrel":
					check(gun.find_child("muzzle", true, false).position.z < end, "%s shoots from the end of its %s" % [id, part])
				gun.free()

func test_you_go_down_with_what_you_built() -> void:
	var run := _run({gun = "deagle", bench = {deagle = {owned = ["heavy", "hunter"], barrel = "heavy", sight = "hunter", paint = ""}}})
	near(run.player.gun().data.damage, Data.GUNS.deagle.damage * 1.12, "heavy", 0.01)
	near(run.player.gun().data.heads, 1.15, "hunter", 0.001)
	run._take_gun("ak47")
	same(run._gun_id(run.player.gun()), "ak47", "others work too")
	run.free()

func test_bullets_burn_from_surge_five() -> void:
	for level in [4, 5, 10]:
		var run := _run()
		run.level = level
		run.refresh_build()
		var one := _enemy(run, 21.5)
		var next := _enemy(run, 21.9, 14.0)
		run.player.look_at_point(one.chest())
		run.bullet(run.player, run.player.eyes(), run.player.aim_way(), run.player.gun(), run.build)
		var after := one.health
		check(after < 9999, "hit")
		same(one.burning > 0, level >= 5, "burning at %d" % level)
		same(next.health < 9999, level >= 10, "it splashes at %d" % level)
		for i in 90:
			run.step(DT)
		same(one.health < after, level >= 5, "and it goes on hurting at %d" % level)
		for i in 180:
			run.step(DT)
		check(one.burning <= 0, "until it goes out")
		run.free()

func test_the_last_screen_knows_what_happened() -> void:
	var run := _run()
	run.take_chip("live_wire")
	run.take_chip("live_wire")
	for i in 4:
		var one := _enemy(run, 20.0 + i)
		one.health = 1
		one.hurt(5, run.player)
	same(run.moments.best.kind, "many", "four at once")
	check("4" in Moments.say(run.moments.best), Moments.say(run.moments.best))
	var foe := _enemy(run, 22)
	run.player.hurt(9999, foe)
	same(run.result.killer, foe.title, "who did it")
	same(run.result.chips, ["live_wire", "live_wire"], "what you had")
	same(Run.list_of([], run.result.chips), "%s x2" % Data.CHIPS.live_wire.name, "in words")
	run.free()

func test_an_explosion_has_a_name() -> void:
	var run := _run()
	run.blast(run.player.place, 5, 9999, null)
	same(run.result.killer, "An explosion", "not nobody")
	run.free()

func test_the_best_moment_survives_the_dive() -> void:
	var moments := Moments.new()
	moments.boss("warden", 40, 200)
	var there: Dictionary = JSON.parse_string(JSON.stringify(moments.best))
	same(Moments.say(Moments.tidy(there)), Moments.say(moments.best), Moments.say(moments.best))
	moments.kill(16, true, 300)
	same(moments.best.kind, "boss", "a small thing does not replace it")
