class_name House
extends Node3D
## The ocean house: a big warm room on the edge of a trench, with side rooms you repair one by one.
## This is what you can do there. How it looks is in home_view.gd.

signal leave(offer: Dictionary)

const EYES := 1.62
const WALK := 5.6
## Floor you can stand on: x, z, width, depth.
const FLOORS: Array[Rect2] = [Rect2(-12, -8, 24, 16), Rect2(-17, -6.5, 5.4, 5), Rect2(-17, 1.5, 5.4, 5), Rect2(11.6, -6.5, 5.4, 5), Rect2(11.6, 1.5, 5.4, 5), Rect2(-9.5, 7.6, 6, 5.4), Rect2(3.5, 7.6, 6, 5.4)]
const POOL := Rect2(-3.4, -5.2, 6.8, 9.6)
## `half` is how much floor it takes. The camera goes to `eye` and looks at `look`, both measured from the place itself.
const STATIONS := {
	"board": {at = Vector3(0, 0, 7.45), half = Vector2(2.9, 0.85), name = "Breach board", eye = Vector3(0, 2.3, -2.6), look = Vector3(0, 2.4, 0.4)},
	"chair": {at = Vector3(-7.5, 0, -6), half = Vector2(1.25, 1.05), name = "Augmentation chair", eye = Vector3(2.0, 1.75, 2.9), look = Vector3(-0.15, 1.05, 0)},
	"mirror": {at = Vector3(7.5, 0, -6), half = Vector2(0.9, 0.9), name = "Your diver", eye = Vector3(0.5, 1.45, 2.9), look = Vector3(0, 1.1, 0)},
	"skins": {at = Vector3(5, 0, 0), half = Vector2(0.45, 0.75), name = "Submarine paint", eye = Vector3(1.9, 3.0, 5.6), look = Vector3(-4.8, 0.5, -0.6)},
	"den": {at = Vector3(-15.4, 0, -4), half = Vector2(1.0, 1.0), name = "Hacker den", eye = Vector3(2.4, 1.9, 0.7), look = Vector3(-0.6, 1.35, 0)},
	"workshop": {at = Vector3(-15.4, 0, 4), half = Vector2(1.1, 1.1), name = "Workshop", eye = Vector3(2.5, 1.9, 0.6), look = Vector3(-0.5, 1.2, -0.5)},
	"range": {at = Vector3(15.4, 0, -4), half = Vector2(0.75, 1.1), name = "Gun range", eye = Vector3(-1.8, 1.8, 0.6), look = Vector3(1.4, 1.6, 0)},
	"crew": {at = Vector3(15.4, 0, 4), half = Vector2(0.0, 0.0), name = "Crew quarters", eye = Vector3(-2.6, 1.9, -0.3), look = Vector3(0.4, 1.1, 0.1)},
	"aquarium": {at = Vector3(-6.5, 0, 11.9), half = Vector2(1.7, 0.6), name = "Aquarium", eye = Vector3(0.3, 1.5, -2.2), look = Vector3(0, 1.2, 0.5)},
	"trophies": {at = Vector3(6.5, 0, 12.0), half = Vector2(2.7, 0.4), name = "Trophy wall", eye = Vector3(0, 1.8, -2.8), look = Vector3(0, 1.7, 0.5)},
}
## Floor under the furniture.
const BLOCKED: Array[Rect2] = [Rect2(10.5, -1.6, 1.5, 3.2), Rect2(-11.4, 7.1, 1.2, 0.9), Rect2(9.7, 7.0, 2.3, 1.0), Rect2(-12, -1.2, 1.05, 2.7), Rect2(10.8, -7.7, 1, 1), Rect2(-11.7, -7.7, 1, 1), Rect2(-4.7, 6.8, 1, 1), Rect2(3.7, 6.8, 1, 1),
	Rect2(-17, -2.8, 1.1, 1.3), Rect2(-17, -6.5, 1.1, 1.1), Rect2(-15.3, 5.7, 2.2, 0.8), Rect2(-14, 1.9, 0.8, 0.8), Rect2(14.8, 5.3, 2.2, 1.2), Rect2(15.8, 1.5, 1.2, 3.6), Rect2(-9.5, 12, 1.1, 1), Rect2(-4.7, 12, 1.2, 1)]
## Seconds into the chair scene: at the seat, turned around, sitting, lying back, and the menu.
const SEATED := [0.7, 0.95, 1.4, 1.9, 2.7]

var save: Save
var layer: Control
var view: HomeView
var sea: Sea:
	get: return view.sea
var eye: Camera3D
var place := Vector3(0, 0, 5.6)
var yaw := 0.0
var pitch := 0.0
var near := ""
var menu: Menu
var prompt: Label
var purse: Label
## Moves only when step() is called, for tests.
var manual := false
## The station you are busy with, and how long you have been.
var scene := ""
var scene_time := 0.0
var leaving := -1.0
## How far the camera has gone from your eyes to the scene.
var lean := 0.0
var shot := Transform3D()
var shift := 0.0
var walked_in := Vector3.ZERO
var stepped := 0.0
var bubbles := 3.0

func start(from: Save, on: Control) -> void:
	save = from
	layer = on
	if Game.offers.is_empty():
		Game.refresh_offers()
	view = HomeView.new()
	add_child(view)
	view.build(save)
	eye = Camera3D.new()
	eye.fov = save.data.settings.view
	eye.add_child(Night.people_light())
	add_child(eye)
	prompt = Menu._label("", 20, Color.WHITE)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left = -400
	prompt.offset_right = 400
	prompt.offset_top = -130
	prompt.offset_bottom = -90
	Menu.outlined(prompt)
	layer.add_child(prompt)
	purse = Menu._label("", 20, Color(1, 0.85, 0.4))
	purse.position = Vector2(22, 16)
	purse.size = Vector2(700, 80)
	Menu.outlined(purse)
	layer.add_child(purse)
	_refresh()

## After a change of language.
func speak() -> void:
	view.speak()
	_refresh()

func _open(room: String) -> bool:
	return not Data.ROOMS.has(room) or room in save.data.rooms

func _refresh() -> void:
	view.refresh(_open)
	purse.text = Lang.t("Salvage %d\nEscapes %d     Deaths %d     Reputation %+d") % [save.data.salvage, save.data.escapes, save.data.deaths, save.data.reputation]

func _stands(at: Vector3) -> bool:
	const R := 0.35
	var spot := Vector2(at.x, at.z)
	if POOL.grow(R + 0.1).has_point(spot):
		return false
	for id in Data.ROOMS:
		if not _open(id):
			var middle: Vector3 = STATIONS[id].at
			if (absf(at.x) > 11.65 and absf(middle.x) > 12 and at.x * middle.x > 0 and absf(at.z - middle.z) < 3) or (at.z > 7.65 and middle.z > 8 and absf(at.x - middle.x) < 3.1):
				return false
	for block in BLOCKED:
		if block.grow(R).has_point(spot) and (absf(block.get_center().x) < 12 and block.end.y < 9 or _open(_room_at(block.get_center()))):
			return false
	for id in STATIONS:
		var station: Dictionary = STATIONS[id]
		if _open(id) and station.half and Rect2(Vector2(station.at.x, station.at.z) - station.half, station.half * 2).grow(R).has_point(spot):
			return false
	for corner in [Vector2(R, R), Vector2(-R, R), Vector2(R, -R), Vector2(-R, -R)]:
		if not FLOORS.any(func(f: Rect2): return f.has_point(spot + corner)):
			return false
	return true

func _room_at(spot: Vector2) -> String:
	for id in Data.ROOMS:
		if Vector2(STATIONS[id].at.x, STATIONS[id].at.z).distance_to(spot) < 4:
			return id
	return ""

## The station within reach of someone standing here, or nothing.
func _nearest(from: Vector3) -> String:
	var found := ""
	var closest := 2.9
	for id in STATIONS:
		var at: Vector3 = STATIONS[id].at if _open(id) else view.shutters[id].position
		var gap := at.distance_to(from)
		if gap < closest:
			closest = gap
			found = id
	return found

func _process(delta: float) -> void:
	if not manual:
		step(delta)

func step(delta: float) -> void:
	var free := menu == null and scene == ""
	if free and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var on := func(key: Key) -> float: return 1.0 if Input.is_physical_key_pressed(key) else 0.0
		var move := Vector3(on.call(KEY_D) - on.call(KEY_A), 0, on.call(KEY_S) - on.call(KEY_W)).limit_length(1).rotated(Vector3.UP, yaw) * WALK * delta
		for way in [move, Vector3(move.x, 0, 0), Vector3(0, 0, move.z)]:
			if _stands(place + way):
				place += way
				stepped += way.length()
				break
		if stepped > 2.2:
			stepped = 0
			Sfx.play("step")
	if scene:
		scene_time += delta
	if scene == "chair":
		_step_chair(delta)
	_step_camera(delta)
	near = _nearest(place)
	prompt.text = "" if near == "" or not free else ("[E] %s" % Lang.t(STATIONS[near].name) if _open(near) else Lang.t("[E] Repair the %s   %d salvage") % [Lang.t(Data.ROOMS[near].name).to_lower(), Data.ROOMS[near].cost])
	# Every menu says how much you have.
	purse.visible = menu == null
	view.tick(delta, scene, eye.position)
	bubbles -= delta
	if bubbles < 0:
		bubbles = randf_range(4, 11)
		Sfx.play("bubble")

## You walk to the chair, sit, lie back, and the arm bends over you. Then the same in reverse.
func _step_chair(delta: float) -> void:
	var me := view.me
	var seat: Vector3 = STATIONS.chair.at
	var front := seat + Vector3(0, 0, 1.65)
	var t := scene_time
	me.visible = true
	if leaving >= 0:
		leaving += delta
		view.recline = 0.0
		me.recline = maxf(0, me.recline - delta * 1.6)
		me.sitting = leaving < 0.45
		me.position = (seat + SIT).lerp(front, smoothstep(0.4, 0.95, leaving))
		me.speed = 1.2 if leaving > 0.45 and leaving < 0.95 else 0.0
		if leaving > 0.8:
			lean = minf(lean, 1 - smoothstep(0.8, 1.45, leaving))
		if leaving > 1.45:
			me.visible = false
			scene = ""
			leaving = -1.0
			lean = 0.0
		return
	var before := me.position
	if t < SEATED[0]:
		me.position = walked_in.lerp(front, t / SEATED[0])
		var way := front - walked_in
		if way.length() > 0.1:
			me.rotation.y = atan2(-way.x, -way.z)
	else:
		me.position = front.lerp(seat + SIT, smoothstep(SEATED[1], SEATED[2], t))
		me.rotation.y = lerp_angle(me.rotation.y, PI, minf(1, delta * 14)) if t < SEATED[2] else PI
	me.speed = before.distance_to(me.position) / maxf(delta, 0.001) if t < SEATED[1] else 0.0
	me.stride += before.distance_to(me.position)
	me.sitting = t > SEATED[1] + 0.1
	if t > SEATED[2]:
		if view.recline == 0:
			view.recline = 1.0
			Sfx.play("chair")
		me.recline = minf(0.4, me.recline + delta * 0.9) if t < 50 else 0.4
		me.position = seat + SIT + Vector3(0, 0, -0.15 * me.recline)
	if t > SEATED[3] and t - delta <= SEATED[3]:
		view.work(1.0)
	if t > SEATED[4] and menu == null:
		_open_menu("chair")

## Where the hips go, seen from the middle of the chair. They slide back a little as it leans.
const SIT := Vector3(0, 0, -0.10)

## Straight to the menu, or straight back to your feet.
func skip() -> void:
	if scene == "chair":
		if leaving >= 0:
			leaving = 9
		elif menu == null:
			scene_time = 60
			lean = 1

func _step_camera(delta: float) -> void:
	var goal := 1.0 if scene and leaving < 0 else 0.0
	if scene != "chair" or leaving < 0:
		lean = move_toward(lean, goal, delta * (1.5 if scene == "chair" else 2.6))
	if scene:
		var station: Dictionary = STATIONS[scene]
		var from: Vector3 = station.at + station.eye
		var to: Vector3 = station.at + station.look
		if scene == "board" and view.picked >= 0:
			var card := view.cards[view.picked].global_position
			from = Vector3(card.x, 2.36, card.z - 1.75)
			to = Vector3(card.x, 2.36, card.z)
		elif not _open(scene):
			to = view.shutters[scene].position + Vector3.UP * 1.7
			from = to + (Vector3(-signf(to.x) * 3.4, 0.1, 0) if absf(to.x) > 12 else Vector3(0, 0.1, -3.4))
		var wanted := Transform3D(Basis.IDENTITY, from).looking_at(to)
		shot = wanted if lean < 0.05 else shot.interpolate_with(wanted, minf(1, delta * 5))
		# The menu takes the left half, so what you look at moves to the right.
		shift = lerpf(shift, 1.0 if menu else 0.0, minf(1, delta * 6))
	var part := smoothstep(0.0, 1.0, lean)
	var own := Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0)), place + Vector3.UP * EYES)
	var now := own.interpolate_with(shot, part) if part > 0 else own
	eye.fov = lerpf(save.data.settings.view, minf(56, save.data.settings.view), part)
	var aside := atan(0.45 * 1.78 * tan(deg_to_rad(eye.fov) / 2)) * shift * part
	eye.transform = Transform3D(now.basis * Basis(Vector3.UP, aside), now.origin)

func _unhandled_input(event: InputEvent) -> void:
	if menu:
		return
	if scene:
		if (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_E, KEY_ESCAPE, KEY_SPACE]) or (event is InputEventMouseButton and event.pressed):
			get_viewport().set_input_as_handled()
			skip()
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.screen_relative.x * 0.0022 * save.data.settings.mouse
		pitch = clampf(pitch - event.screen_relative.y * 0.0022 * save.data.settings.mouse, -1.4, 1.4)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E and near:
		use(near)

func _show(title: String, about: String, rows: Array) -> void:
	if menu:
		menu.queue_free()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu = Menu.open(layer, title, about, rows)
	menu.to_the_left()
	menu.closed.connect(func():
		menu = null
		view.picked = -1
		view.lay_down("", save.data)
		if scene == "chair":
			leaving = 0.0
			scene_time = 0
		else:
			scene = ""
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)

func _pay(cost: int) -> bool:
	if save.data.salvage < cost:
		return false
	save.data.salvage -= cost
	Sfx.play("level")
	return true

func _changed(again: String) -> void:
	save.store()
	_refresh()
	var at := menu.row_in_focus() if menu else -1
	_open_menu(again)
	if menu:
		menu.keep(at)

func use(id: String) -> void:
	scene = id
	scene_time = 0
	leaving = -1.0
	if id == "chair":
		walked_in = place if place.distance_to(STATIONS.chair.at) < 4 else STATIONS.chair.at + Vector3(0.8, 0, 2.6)
		view.me.position = walked_in
		view.me.recline = 0
		view.recline = 0.0
		place = STATIONS.chair.at + Vector3(0, 0, 1.65)
		yaw = PI
		pitch = 0
		return
	if id == "board":
		Sfx.play("board")
	_open_menu(id)

func _open_menu(id: String) -> void:
	var data := save.data
	if not _open(id):
		var room: Dictionary = Data.ROOMS[id]
		_show(room.name, Lang.t("Sealed and broken. %s once repaired. You have %d salvage.") % [Lang.t(room.about), data.salvage], [{text = "Open it up and repair it", price = room.cost, off = data.salvage < room.cost, do = func():
			if _pay(room.cost):
				data.rooms.append(id)
				_changed(id)}])
		return
	if id.begins_with("bench"):
		_bench(id.get_slice(" ", 1) if " " in id else "")
		return
	match id:
		"board":
			var rows := []
			for i in Game.offers.size():
				var offer: Dictionary = Game.offers[i]
				var note := Board.details(offer)
				var best: Dictionary = data.daily.get(Game.today(), {})
				if offer.get("daily", "") and best:
					note += "\n" + (Lang.t("Your best today: %d, at depth %d") % [best.score, best.get("depth", 1)])
				rows.append({text = Board.title(offer), note = note, look = func(): view.picked = i, do = func():
					menu = null
					leave.emit(offer)})
			_show("Breach board", "Pick where the submarine takes you. A Hot Breach has already started: less time to grow stronger, and a smaller share.", rows)
		"chair":
			var rows := []
			for part in Data.PARTS:
				rows.append({text = Data.PARTS[part], colour = Color(1, 0.55, 0.65)})
				var before := true
				for aug in Data.AUGMENTATIONS:
					var from: Dictionary = Data.AUGMENTATIONS[aug]
					if from.part != part:
						continue
					var owned: bool = aug in data.augmentations
					rows.append({text = Lang.t(from.name) + ("  " + Lang.t("(installed)") if owned else "   [%d]" % from.cost), note = from.about, picked = owned, off = owned or not before or data.salvage < from.cost, do = func():
						if _pay(from.cost):
							data.augmentations.append(aug)
							view.work(1.6)
							_changed("chair")})
					before = owned
			_show("Augmentation chair", Lang.t("Yours forever. Each body part goes in order. You have %d salvage.") % data.salvage, rows)
		"mirror":
			var rows := []
			for part in [["helmet", "Helmet"], ["suit", "Suit"], ["back", "On your back"], ["colour", "Colour"], ["light", "Lights"]]:
				var turn := func(by: int):
					var all: Array = Data.LOOKS[part[0]].keys()
					data.look[part[0]] = all[posmod(all.find(data.look[part[0]]) + by, all.size())]
					_changed("mirror")
				var now: String = data.look[part[0]]
				rows.append({text = "%s:   < %s >" % [Lang.t(part[1]), Lang.t(Data.LOOKS[part[0]][now])], colour = Data.COLOURS[now].lightened(0.3) if Data.COLOURS.has(now) else Color.TRANSPARENT, turn = turn, do = turn.bind(1)})
			rows.append({text = "Surprise me", do = func():
				for part in Data.LOOKS:
					data.look[part] = Data.LOOKS[part].keys().pick_random()
				_changed("mirror")})
			rows.append({text = "Friends", note = Lang.t("%s taught you: %s") % [Data.PEOPLE[data.person].name, Lang.t(Data.PEOPLE[data.person].about)], do = func(): _open_menu("friends")})
			_show("Your diver", "This is you, in the mirror and in the water. Enter or the arrow keys change a row.", rows)
		"friends":
			var rows := [{text = "Back to the mirror", do = func(): _open_menu("mirror")}]
			for person in Data.PEOPLE:
				var from: Dictionary = Data.PEOPLE[person]
				if person in data.people:
					rows.append({text = from.name, note = from.about, picked = data.person == person, do = func():
						data.person = person
						if "range" not in data.rooms:
							data.gun = from.gun
						_changed("friends")})
				else:
					rows.append({text = Lang.t("Hire %s") % from.name, note = from.about, price = from.cost, off = data.salvage < from.cost, do = func():
						if _pay(from.cost):
							data.people.append(person)
							_changed("friends")})
			_show("Friends", Lang.t("They live here once you hire them. The one you pick teaches you what they know. You have %d salvage.") % data.salvage, rows)
		"skins":
			_choose("Submarine paint", "Only looks. Earned, never sold.", Data.SKINS, data.skins, "skin", id, func(s): return s.need, "")
		"range":
			view.lay_down("", data)
			_choose("Gun range", "Pick the gun you start with.", Data.GUNS, Data.GUNS.keys(), "gun", id, func(g): return Lang.t("Damage %d x%d   %.1f shots a second   %d in the magazine") % [g.damage, g.pellets, g.rate, g.magazine] + ("\n" + Lang.t(g.about_it) if g.has("about_it") else ""), "", [{text = "Gun bench", note = "Barrels, sights and colours, for each gun", colour = Color(1, 0.7, 0.3), do = func(): _open_menu("bench")}])
		"den":
			_choose("Hacker den", "Pick the hack that runs by itself.", Data.HACKS, Data.HACKS.keys(), "hack", id, func(h): return Lang.t("%s. Every %d seconds") % [Lang.t(h.about), h.cooldown], "")
		"workshop":
			_choose("Workshop", "Pick what fights beside you.", {turret = {name = "Turret", about = "Tough. Place it with F"}, drone = {name = "Drone", about = "Follows you and shoots what you shoot"}}, ["turret", "drone"], "helper", id, func(h): return h.about, "")
		"trophies":
			_choose("Trophy wall", "Install one boss power. Use it with G.", Data.POWERS, data.powers, "power", id, func(p): return Lang.t("%s. Every %d seconds") % [Lang.t(p.about), p.cooldown], "Beat its boss first")
		"aquarium":
			var rows := []
			for pet in Data.PETS:
				var owned: bool = pet in data.pets
				rows.append({text = "%s: %s" % [Lang.t(Data.PETS[pet].name), Lang.t(Data.PETS[pet].about)] if owned else "An empty tank", colour = Color(0.5, 1, 0.9) if owned else Color(0.5, 0.55, 0.6)})
			_show("Aquarium", "Creatures you catch in a Breach help you from here.", rows)
		"crew":
			var rows := []
			var room := 2 if "seventh_chip" in data.augmentations else 1
			for member in Data.CREW:
				var from: Dictionary = Data.CREW[member]
				if member not in data.crew:
					rows.append({text = Lang.t("Hire %s") % Lang.t(from.name), note = from.about, price = from.cost, off = data.salvage < from.cost, do = func():
						if _pay(from.cost):
							data.crew.append(member)
							if data.team.size() < room:
								data.team.append(member)
							_changed("crew")})
				else:
					var hurt: bool = member in data.hurt
					rows.append({text = Lang.t(from.name) + ("  " + Lang.t("(hurt, misses the next Breach)") if hurt else ("  " + Lang.t("(coming with you)") if member in data.team else "")), note = from.about, picked = member in data.team, do = func():
						if member in data.team:
							data.team.erase(member)
						else:
							while data.team.size() >= room:
								data.team.pop_front()
							data.team.append(member)
						_changed("crew")})
			_show("Crew quarters", Lang.t("Up to %d can come with you. They never die for good. You have %d salvage.") % [room, data.salvage], rows)

## First the guns, then everything for one of them.
func _bench(gun: String) -> void:
	var data := save.data
	view.lay_down(gun, data)
	if gun == "":
		var rows := [{text = "Back to the range", do = func(): _open_menu("range")}]
		for id in Data.GUNS:
			var names := []
			for slot in Bench.PARTS:
				var now: String = Bench.on(data, id)[slot]
				if now:
					names.append(Lang.t(Bench.PARTS[slot][now].name))
			rows.append({text = Data.GUNS[id].name, note = ", ".join(names) if names else Lang.t("Nothing on it yet"), look = func(): view.lay_down(id, data), do = func(): _open_menu("bench " + id)})
		_show("Gun bench", Lang.t("What you put on a gun stays on it, in every Breach. You have %d salvage.") % data.salvage, rows)
		return
	var rows := [{text = "Another gun", do = func(): _open_menu("bench")}]
	for slot in Bench.PARTS:
		rows.append({text = {barrel = "Barrel", sight = "Sight", paint = "Colour"}[slot], colour = Color(1, 0.7, 0.3)})
		for part in Bench.PARTS[slot]:
			var from: Dictionary = Bench.PARTS[slot][part]
			var row := {text = from.name, note = from.get("about", ""), picked = Bench.on(data, gun)[slot] == part}
			if Bench.owns(data, gun, part):
				row.do = func():
					Bench.put(data, gun, slot, part)
					Sfx.play("settle_gun")
					_changed("bench " + gun)
			else:
				row.price = from.cost
				row.off = data.salvage < from.cost
				row.do = func():
					if Bench.buy(data, gun, slot, part):
						Sfx.play("level")
						_changed("bench " + gun)
			rows.append(row)
	_show(Data.GUNS[gun].name, Lang.t("Pick a part again to take it off. You have %d salvage.") % data.salvage, rows)

func _choose(title: String, about: String, all: Dictionary, owned: Array, key: String, again: String, note: Callable, locked: String, more := []) -> void:
	var rows := more.duplicate()
	for id in all:
		var mine: bool = id in owned
		rows.append({text = all[id].name, note = note.call(all[id]) if mine or locked == "" else locked, picked = save.data[key] == id, off = not mine, do = func():
			save.data[key] = id
			_changed(again)})
	_show(title, about, rows)
