class_name Halls
## Every hall that a market can have. Each is drawn on a board of 28 by 28 tiles, with its middle at 14, 14
## (a wide one on 56 by 28), north up. low and high say on which sides a tunnel may come in, on the street
## and on the first floor; a wide hall has two places on its long sides. The layout turns and mirrors them.
##
## dock: the submarine lies here. arena: the boss waits here. square: the biggest hall. wet: has deep water. tower: goes up high.

const ALL := {
	"DOCKS": {dock = true, low = "N E S"}, "CARGO LOCK": {dock = true, low = "N E S"},
	"REACTOR": {arena = true, low = "N E S W", high = "E"}, "THE PIT": {arena = true, low = "N E S W", high = "N E S W"}, "SLAUGHTERHOUSE": {arena = true, wide = 2, low = "N0 N1 E S0 S1 W", high = "E W"},
	"BAZAAR": {square = true, wide = 2, low = "N0 N1 E S0 S1 W", high = "N0 N1 S0 S1"}, "NIGHT MARKET": {square = true, wide = 2, low = "N0 N1 E S0 S1 W", high = "N0 N1 S0 S1"}, "TRAM STOP": {square = true, wide = 2, low = "N0 N1 E S0 S1 W"},
	"FOOD COURT": {low = "E S W", high = "N"}, "ARCADE": {low = "E S W", high = "N"}, "CLINIC": {low = "N E W", high = "S"},
	"THE SINK": {wet = true, low = "N E S W"}, "BATHHOUSE": {wet = true, low = "N E S W"}, "THE WELL": {wet = true, low = "N E S W"}, "PUMPS": {wet = true, low = "N E S W"},
	"STORES": {low = "N E S W"}, "COOLING": {low = "N E S W"}, "GUARD POST": {low = "N E S W"},
	"AQUARIUM": {low = "N E S W", high = "N E S W"}, "THE BLOCK": {low = "N E S W", high = "N E S W"},
	"THE STACK": {tower = true, low = "E S W", high = "S W"}, "THE HOIST": {tower = true, low = "N E S", high = "N S"},
	"SALT CHURCH": {low = "S W", high = "S"}, "GREENHOUSE": {low = "N E S W", high = "N S"}, "LOST CARGO": {low = "N E S W", high = "N"},
	"LAUNDRY": {low = "N E S W"}, "THEATRE": {low = "E W", high = "S"}, "CROSSING": {low = "N E S W"}, "LUCKY LUNG": {low = "N E S W", high = "N E S W"}, "SERVERS": {low = "N E S W"},
	"OVERPASS": {square = true, wide = 2, low = "N0 N1 E S0 S1 W", high = "N0 N1 S0 S1"}, "GARAGE": {tower = true, low = "N S W", high = "N S W"}, "TEA HOUSE": {wet = true, low = "N E S W"},
	"ROOFTOPS": {low = "N E S W", high = "N S"}, "CAPSULE INN": {low = "N E S W"}, "CHOP SHOP": {low = "N E S W"},
}

const N := Vector2i(0, -1)
const E := Vector2i(1, 0)
const S := Vector2i(0, 1)
const W := Vector2i(-1, 0)
const UP := City.UP
const DOWN := City.CANAL

# --- Where the submarine lies.

## You arrive high up, and look down over the crates.
func docks(p: Plot) -> void:
	p.ball(11, "octagon")
	p.deck(2, 1, 9, 26, "marble")
	# A wide flight with a landing halfway.
	p.stairs(11, 11, 4, 6, W, 2.5, UP)
	p.block(15, 11, 2, 6, 0, 2.5, "marble")
	p.stairs(17, 11, 4, 6, W, 0, 2.5)
	p.pillars([[10, 7], [10, 20]])
	p.many("crate", [[21, 9], [20, 9], [20, 19], [5, 11], [5, 17], [6, 17], [17, 22], [8, 7, UP], [8, 21, UP]])
	p.many("planter", [[16, 6], [16, 21]])
	p.lamps([[19, 3.6, 8], [19, 6.5, 20], [7, 3.6, 14], [14, 9, 14]])
	p.glow(Vector3(11.03, UP - 0.15, 5), Vector3(11.03, UP - 0.15, 23))
	p.chest([[21, 0, 20], [15, 0, 20], [14, 0, 6], [5, 0, 13], [7, 0, 20]])
	p.bench.append(p.at(Vector3(8.5, UP, 9.5)))
	p.city.dock = p.at(Vector3(7.5, UP, 14.5))

## A square hangar. A crane has left its freight all over the floor.
func cargo_lock(p: Plot) -> void:
	p.room(3, 3, 22, 22, 11, "shutter", "grate")
	p.deck(4, 4, 6, 20, "octagon")
	p.deck(10, 20, 14, 4, "octagon")
	p.stairs(10, 12, 4, 4, W, 2.5, UP)
	p.block(14, 12, 2, 4, 0, 2.5, "octagon")
	p.stairs(16, 12, 4, 4, W, 0, 2.5)
	p.pillars([[9, 9], [9, 18], [17, 20], [23, 20]])
	p.container(18, 5, 5, 3, 0, "orange")
	p.container(18, 5, 3, 3, 2.7, "lime")
	p.block(11, 5, 1, 1, 0, 2.7, "scales")
	p.container(5, 5, 3, 4, 0, "brick")
	p.block(20, 17, 3, 2, 0, 1.3, "lime")
	p.many("crate", [[5, 17], [6, 17], [22, 9], [12, 22, UP], [8, 6, UP]])
	p.lamps([[7, 3.6, 14], [19, 8, 10], [8, 9, 18], [18, 3.6, 22], [20, 9, 19]])
	p.glow(Vector3(10.03, UP - 0.15, 4), Vector3(10.03, UP - 0.15, 20), 1)
	p.glow(Vector3(10, UP - 0.15, 19.97), Vector3(24, UP - 0.15, 19.97), 1)
	p.words("LOCK 7", Vector3(23.9, 7.5, 14), W, true)
	p.chest([[23, 0, 21], [12, 0, 22], [5, 0, 22], [22, UP, 22], [15, UP, 22]])
	p.bench.append(p.at(Vector3(6.5, UP, 7.5)))
	p.city.dock = p.at(Vector3(7.5, UP, 14.5))

# --- Where the boss waits.

func reactor(p: Plot) -> void:
	p.ball(12.5, "octagon_hot")
	p.deck(14, 1, 14, 26, "octagon_hot")
	p.stairs(6, 7, 8, 3, E)
	p.stairs(6, 18, 8, 3, E)
	p.pillars([[14, 9], [14, 18]])
	p.put("reactor_core", 20, 0, 13, S, Vector2i(2, 2), 3.4)
	p.many("crate", [[7, 11], [8, 16], [18, 6, UP], [22, 10, UP], [18, 22, UP], [23, 18, UP]])
	p.glow(Vector3(13.97, UP - 0.15, 3), Vector3(13.97, UP - 0.15, 25), 1)
	p.lamps([[8, 5, 14], [19, 3.6, 8], [19, 3.6, 21], [19, 8.8, 8], [19, 8.8, 21]])
	p.chest([[21, 0, 6], [21, 0, 22], [24, 0, 17], [20, UP, 5], [20, UP, 22]])
	p.goal(21.5, UP, 14.5)
	p.goal(19.5, UP, 21.5)
	p.goal(19.5, UP, 7.5)
	p.boss = p.at(Vector3(9.5, 0, 14.5))

## A square floor between four walls of iron, with a ring for whoever watches.
func the_pit(p: Plot) -> void:
	p.room(2, 2, 24, 24, 12, "scales", "octagon_hot")
	p.deck(3, 3, 22, 4, "grate")
	p.deck(3, 21, 22, 4, "grate")
	p.deck(3, 7, 4, 14, "grate")
	p.deck(21, 7, 4, 14, "grate")
	for side in [[7, 7, E, 15], [13, 19, W, 10]]:
		p.stairs(side[0], side[1], 8, 2, side[2])
		p.deck(side[3], side[1], 3, 2, "grate")
	p.pillars([[6, 6], [21, 6], [6, 21], [21, 21]], 0, 12)
	p.block(10, 11, 3, 1, 0, 1.2, "shutter")
	p.block(15, 16, 3, 1, 0, 1.2, "shutter")
	p.block(10, 15, 1, 2, 0, 1.2, "shutter")
	p.block(17, 11, 1, 2, 0, 1.2, "shutter")
	p.rim(7.03, 7.03, 13.94, 13.94, UP - 0.15, 1)
	p.rim(3.1, 3.1, 21.8, 21.8, 9.5, 0)
	p.lamps([[14, 9, 14], [5, 3.6, 14], [23, 3.6, 14], [14, 3.6, 5], [14, 3.6, 23], [5, 8.5, 5], [23, 8.5, 23], [23, 8.5, 5], [5, 8.5, 23]])
	p.words("NO TEETH, NO ENTRY", Vector3(14, 9, 3.1), S, true)
	p.words("NO BLOOD, NO PAY", Vector3(14, 9, 24.9), N, true)
	p.many("crate", [[4, 4], [23, 23], [4, 22, UP], [23, 4, UP]])
	p.chest([[4, 0, 23], [23, 0, 4], [4, UP, 4], [23, UP, 23], [5, 0, 5]])
	p.goal(23.5, UP, 14.5)
	p.goal(14.5, UP, 4.5)
	p.goal(4.5, UP, 14.5)
	p.boss = p.at(Vector3(14.5, 0, 14.5))

## Two long belts that never stop, and hooks over them.
func slaughterhouse(p: Plot) -> void:
	p.room(3, 3, 50, 22, 11, "flesh", "marble")
	p.deck(4, 4, 7, 20, "grate")
	p.deck(45, 4, 7, 20, "grate")
	p.stairs(11, 5, 9, 3, W)
	p.stairs(36, 20, 9, 3, E)
	p.deck(11, 12, 34, 4, "grate")
	p.pillars([[10, 9], [10, 18], [45, 9], [45, 18], [22, 12], [33, 15]])
	for z in [8, 19]:
		p.block(23, z, 11, 1, 0, 1.0, "metal")
		for x in [24, 27, 31]:
			p.block(x, z, 1, 1, 1.0, 1.7, "flesh")
	for x in [18, 24, 30, 36]:
		p.cable(Vector3(x, 8.6, 4), Vector3(x, 8.6, 24), x % 4 == 0)
	p.block(17, 18, 2, 2, 0, 1.3, "shutter")
	p.block(37, 8, 2, 2, 0, 1.3, "shutter")
	p.many("fridge", [[5, 4], [6, 4], [49, 4], [50, 4]])
	p.many("fridge", [[5, 23], [50, 23]], N)
	p.lamps([[7, 3.6, 14], [49, 3.6, 14], [16, 7, 8], [28, 8.5, 8], [28, 8.5, 20], [40, 7, 20], [28, 3.6, 14], [49, 8.5, 7], [7, 8.5, 20]])
	p.glow(Vector3(11.03, UP - 0.15, 4), Vector3(11.03, UP - 0.15, 24), 1)
	p.glow(Vector3(44.97, UP - 0.15, 4), Vector3(44.97, UP - 0.15, 24), 1)
	p.glow(Vector3(11, UP - 0.15, 11.97), Vector3(45, UP - 0.15, 11.97), 0)
	p.glow(Vector3(11, UP - 0.15, 16.03), Vector3(45, UP - 0.15, 16.03), 0)
	p.words("FRESH SINCE TUESDAY", Vector3(28, 8, 3.9 + 0.2), S, true)
	p.chest([[6, 0, 21], [21, 0, 5], [35, 0, 22], [50, 0, 7], [28, 0, 22]])
	p.chest([[6, UP, 6], [6, UP, 21], [49, UP, 6], [49, UP, 21], [28, UP, 14]])
	p.goal(49.5, UP, 9.5)
	p.goal(6.5, UP, 9.5)
	p.goal(28.5, UP, 13.5)
	p.boss = p.at(Vector3(28.5, 0, 10.5))

# --- The squares.

func bazaar(p: Plot) -> void:
	p.capsule(Vector2(21, 14), Vector2(35, 14), 14, "street", {glass = true})
	for x in [19, 29]:
		p.shop(x, 2, 8, 5, S)
		p.shop(x, 21, 8, 5, N)
	# A gallery on both sides, open to the hall, a bridge, and one across the end where the lift stops.
	p.deck(7, 0, 42, 9, "octagon")
	p.deck(7, 19, 42, 9, "octagon_hot")
	p.deck(44, 9, 6, 10, "grate")
	p.deck(27, 9, 3, 10, "grate")
	# The flights hug the galleries, and turn onto them.
	p.stairs(17, 9, 9, 2, W)
	p.deck(14, 9, 3, 2, "grate")
	p.stairs(31, 17, 9, 2, E)
	p.deck(40, 17, 4, 2, "grate")
	p.pillars([[10, 8], [18, 8], [28, 8], [37, 8], [45, 8], [10, 19], [18, 19], [28, 19], [37, 19], [45, 19]])
	p.pillars([[39, 11], [39, 16]], 0, UP + 4.4)
	p.lift(40, 12, [0.0, UP], [Vector3(38.5, 0, 14.5), Vector3(45.5, UP, 14.5)])
	p.stall(12, 13)
	p.stall(20, 14)
	p.stall(32, 13)
	p.many("vending", [[27, 3]])
	p.many("vending", [[28, 24]], N)
	p.many("crate", [[11, 11], [12, 17], [36, 11], [25, 17], [17, 4, UP], [32, 2, UP], [23, 25, UP], [38, 23, UP], [47, 11, UP]])
	p.many("planter", [[23, 17], [34, 10]])
	p.many("fish_tank", [[23, 6, UP], [33, 21, UP]])
	p.glow(Vector3(9, UP - 0.15, 9.03), Vector3(44, UP - 0.15, 9.03), 0)
	p.glow(Vector3(9, UP - 0.15, 18.97), Vector3(44, UP - 0.15, 18.97), 1)
	p.lamps([[13, 3.6, 5], [13, 3.6, 23], [43, 3.6, 6], [43, 3.6, 22], [28, 3.6, 14], [15, 8.5, 14], [25, 8.5, 6], [33, 8.5, 22], [41, 8.5, 14]])
	for x in [13.5, 20, 24, 31.5, 35, 39.5]:
		p.cable(Vector3(x, 9.2, 3.4), Vector3(x + 0.6, 9.2, 24.6), int(x) % 3 == 0)
	p.words("BREATHE NOW, PAY LATER", Vector3(15, 10.4, 14), E, true)
	p.words("SLEEP IS DEBT", Vector3(26, 11.4, 14), E, true)
	p.ornament("angler", Vector3(36, 11.2, 14), 1.3, W)
	p.city.leak = Rect2(p.box(14, 7, 28, 14))
	p.chest([[15, 0, 4], [38, 0, 5], [17, 0, 24], [40, 0, 24], [10, 0, 9]])
	p.chest([[14, UP, 6], [37, UP, 5], [18, UP, 22], [45, UP, 7], [30, UP, 23]])
	p.goal(14.5, UP, 6.5)
	p.goal(30.5, UP, 5.5)
	p.goal(41.5, UP, 21.5)
	p.goal(26.5, UP, 23.5)

## The same trade without a sky: brick, low roofs, and too many lamps.
func night_market(p: Plot) -> void:
	p.room(2, 2, 52, 24, 10, "brick", "street")
	p.deck(3, 3, 50, 5, "wood")
	p.deck(3, 20, 50, 5, "wood")
	p.deck(26, 8, 4, 12, "wood")
	for x in [18, 28]:
		p.shop(x, 3, 9, 5, S)
		p.shop(x + 1, 20, 9, 5, N)
	p.shop(3, 3, 7, 5, S)
	p.shop(46, 20, 7, 5, N)
	# A flight at each end, a few steps in from the tunnel there.
	p.stairs(8, 12, 3, 8, S)
	p.stairs(45, 12, 3, 8, S)
	p.stairs(17, 18, 8, 2, W)
	p.deck(14, 18, 3, 2, "wood")
	p.stairs(31, 8, 8, 2, E)
	p.deck(39, 8, 3, 2, "wood")
	p.pillars([[10, 7], [17, 7], [38, 7], [46, 7], [10, 20], [18, 20], [39, 20], [45, 20]])
	p.block(27, 3, 1, 5, 0, UP, "brick")
	p.block(28, 20, 1, 5, 0, UP, "brick")
	for x in [13, 20, 33, 40]:
		p.stall(x, 11)
		p.stall(x - 1, 16)
	p.many("vending", [[11, 3], [38, 3]])
	p.many("jukebox", [[38, 24]], N)
	p.many("crate", [[11, 22], [39, 6], [10, 4, UP], [39, 4, UP], [17, 23, UP], [37, 22, UP]])
	p.many("sofa", [[6, 4, UP], [47, 4, UP]])
	for x in [9, 16, 23, 32, 39, 46]:
		p.cable(Vector3(x, 8.8, 3), Vector3(x, 8.8, 25), x == 23)
	p.glow(Vector3(3, UP - 0.15, 8.03), Vector3(53, UP - 0.15, 8.03), 1)
	p.glow(Vector3(3, UP - 0.15, 19.97), Vector3(53, UP - 0.15, 19.97), 0)
	p.lamps([[14, 3.4, 5], [42, 3.4, 5], [14, 3.4, 23], [42, 3.4, 23], [8, 3.6, 12], [48, 3.6, 12], [28, 3.6, 14], [16, 8.6, 10], [28, 8.6, 5], [40, 8.6, 18], [10, 8.6, 22], [48, 8.6, 6]])
	p.words("EVERYTHING FELL OFF A BOAT", Vector3(28, 8.6, 3.1), S, true)
	p.words("NO QUESTIONS", Vector3(28, 8.6, 24.9), N, true)
	p.city.leak = Rect2(p.box(12, 8, 32, 12))
	p.chest([[15, 0, 4], [40, 0, 3], [12, 0, 24], [43, 0, 23], [51, 0, 10]])
	p.chest([[14, UP, 4], [36, UP, 4], [20, UP, 23], [44, UP, 23], [51, UP, 5]])
	p.goal(20.5, UP, 5.5)
	p.goal(44.5, UP, 5.5)
	p.goal(12.5, UP, 22.5)
	p.goal(33.5, UP, 22.5)

## The last tram never left. You walk through it to the other side.
func tram_stop(p: Plot) -> void:
	p.room(2, 4, 52, 20, 9, "marble", "octagon")
	# The tram: a floor, walls with windows, doors on both sides, and a roof.
	for z in [12, 15]:
		p.block(8, z, 40, 1, 0, 3.2, "orange")
		for x in [12, 19, 26, 33, 40]:
			p.cut(x, z, 3, 1, 0, 2.6)
		for x in [9, 16, 23, 30, 37, 44]:
			p.cut(x, z, 2, 1, 1.2, 2.4)
	p.block(8, 13, 1, 2, 0, 3.2, "orange")
	p.block(47, 13, 1, 2, 0, 3.2, "orange")
	p.cut(47, 13, 1, 2, 0, 2.6)
	p.cut(8, 13, 1, 2, 0, 2.6)
	p.block(8, 12, 40, 4, 3.2, 3.5, "orange")
	p.paint(9, 13, 38, 2, "carpet")
	for x in [10, 17, 24, 31, 38]:
		p.lamp(x + 2.0, 2.9, 14, 1, 5, 1.6)
		p.glow(Vector3(x, 3.14, 14), Vector3(x + 4, 3.14, 14), 1)
	# A bridge over it.
	p.deck(26, 5, 4, 18, "grate")
	p.stairs(18, 6, 8, 3, E)
	p.stairs(30, 19, 8, 3, W)
	p.deck(42, 5, 10, 5, "grate")
	p.stairs(33, 8, 9, 2, E)
	p.pillars([[26, 9], [29, 9], [26, 18], [29, 18], [42, 9], [51, 9]])
	p.many("sofa", [[7, 5], [9, 5], [45, 5]])
	p.many("sofa", [[8, 22], [20, 22], [45, 22]], N)
	p.many("vending", [[5, 5], [31, 5]])
	p.many("planter", [[7, 9], [20, 18], [36, 18], [48, 18], [40, 10]])
	p.many("crate", [[4, 21], [50, 21], [23, 10], [46, 7, UP], [28, 6, UP]])
	p.many("fridge", [[24, 22]], N)
	p.lamps([[6, 6, 8], [6, 6, 20], [20, 6.5, 9], [28, 7.5, 14], [38, 6.5, 19], [50, 6, 14], [48, 8, 7], [15, 5, 20]])
	p.glow(Vector3(3, 8.6, 9), Vector3(53, 8.6, 9), 0)
	p.glow(Vector3(3, 8.6, 19), Vector3(53, 8.6, 19), 1)
	p.words("LINE 0   DELAY: 41 YEARS", Vector3(28, 7.4, 4.95 + 0.15), S, true)
	p.words("MIND THE FISH", Vector3(15, 6.5, 22.9), N, true)
	p.city.leak = Rect2(p.box(6, 17, 40, 3))
	p.chest([[14, 0, 14], [35, 0, 13], [22, 0, 13], [28, 0, 14], [42, 0, 14]])
	p.chest([[5, 0, 7], [50, 0, 7], [28, 0, 6], [15, 0, 22], [40, 0, 21]])
	p.goal(48.5, UP, 7.5)
	p.goal(27.5, UP, 14.5)

# --- Round halls.

func food_court(p: Plot) -> void:
	p.ball(10.7, "marble", true)
	p.shop(9, 4, 8, 5, S)
	p.deck(3, 3, 23, 9, "wood")
	p.stairs(18, 12, 3, 8, N)
	p.stall(7, 17)
	p.many("table", [[8, 14], [13, 19], [16, 15]])
	p.many("sofa", [[8, 13], [13, 20]])
	p.many("vending", [[7, 6], [18, 6]])
	p.many("planter", [[5, 15], [21, 20], [10, 22]])
	p.put("noodle_bar", 16, UP, 6, W, Vector2i(2, 4), 1.15)
	p.many("crate", [[8, 9, UP], [19, 6, UP]])
	p.glow(Vector3(5, UP - 0.15, 12.03), Vector3(23, UP - 0.15, 12.03), 1)
	p.lamps([[14, 3.4, 18], [14, 8.5, 8], [7, 3.6, 10], [21, 3.6, 10]])
	p.chest([[20, 0, 9], [6, 0, 10], [17, 0, 21], [8, UP, 7], [20, UP, 9]])
	p.goal(13.5, UP, 9.5)
	p.goal(8.5, UP, 7.5)

func arcade(p: Plot) -> void:
	p.ball(10.7, "octagon_hot")
	p.shop(11, 4, 8, 5, S)
	p.deck(3, 3, 23, 9, "carpet")
	p.stairs(7, 12, 3, 8, N)
	p.many("arcade", [[10, 6, UP], [11, 5, UP], [16, 5, UP], [17, 5, UP]])
	p.many("arcade", [[13, 17], [15, 17], [17, 17]])
	p.many("arcade", [[13, 18], [15, 18], [17, 18]], N)
	p.many("jukebox", [[20, 17]], W)
	p.many("vending", [[9, 6], [20, 7]])
	p.many("planter", [[21, 20], [11, 22]])
	p.many("crate", [[8, 9, UP], [21, 8, UP]])
	p.glow(Vector3(5, UP - 0.15, 12.03), Vector3(23, UP - 0.15, 12.03), 0)
	p.lamps([[15, 3.6, 15], [14, 8.5, 8], [7, 3.6, 9], [21, 3.6, 10]])
	p.chest([[21, 0, 10], [6, 0, 9], [12, 0, 21], [19, UP, 8], [8, UP, 7]])
	p.goal(13.5, UP, 8.5)
	p.goal(19.5, UP, 9.5)

func clinic(p: Plot) -> void:
	p.ball(10.7, "octagon")
	p.shop(10, 19, 8, 5, N)
	p.deck(3, 16, 23, 9, "marble")
	p.stairs(18, 8, 3, 8, S)
	p.many("tank_tall", [[10, 21, UP], [11, 22, UP], [16, 22, UP], [17, 22, UP]], N)
	p.many("bed", [[8, 8], [11, 6], [14, 6]])
	p.many("tank_tall", [[6, 10], [6, 17]], E)
	p.many("vending", [[8, 20], [19, 20]], N)
	p.many("planter", [[21, 9], [9, 5]])
	p.many("crate", [[8, 18, UP], [20, 20, UP]])
	p.glow(Vector3(5, UP - 0.15, 15.97), Vector3(23, UP - 0.15, 15.97), 2)
	p.lamps([[12, 3.6, 10], [14, 8.5, 20], [7, 3.6, 18], [21, 3.6, 18]])
	p.chest([[7, 0, 18], [21, 0, 18], [16, 0, 5], [9, UP, 20], [20, UP, 18]])
	p.goal(8.5, UP, 20.5)
	p.goal(19.5, UP, 18.5)

## A round pool with a god in it. This is where you need your helmet.
func the_sink(p: Plot) -> void:
	p.ball(11.2, "octagon", true, {deep = true})
	p.round_pit(Vector2(14, 14), 8.2)
	p.stairs(12, 6, 4, 5, N, DOWN, 0)
	p.stairs(12, 17, 4, 5, S, DOWN, 0)
	p.put("statue", 13, DOWN, 13, S, Vector2i(2, 2), 6.5)
	p.pool(Vector2(14, 14), 8)
	p.many("planter", [[5, 8], [22, 8], [5, 19], [22, 19]])
	p.many("sofa", [[4, 9]], E)
	p.many("sofa", [[23, 17]], W)
	p.lamps([[7, 3.6, 7], [21, 3.6, 20], [14, -1.8, 9], [14, -1.8, 19], [14, 8, 14]])
	p.chest([[9, DOWN, 17], [18, DOWN, 17], [9, DOWN, 10], [18, DOWN, 10], [20, DOWN, 13]])
	p.creatures.append(p.at(Vector3(9.5, DOWN, 14.5)))
	p.creatures.append(p.at(Vector3(18.5, DOWN, 12.5)))

func stores(p: Plot) -> void:
	p.ball(7.5, "octagon")
	p.many("shelf", [[9, 9], [17, 9]])
	p.many("shelf", [[9, 18], [17, 18]], N)
	p.block(13, 13, 2, 2, 0, 1.2, "lime")
	p.many("crate", [[10, 16], [18, 11], [13, 13, 1.2]])
	p.many("vending", [[8, 11]], E)
	p.lamps([[14, 4.5, 14]], 12)
	p.chest([[18, 0, 16], [10, 0, 11], [13, 0, 18], [15, 0, 10], [19, 0, 12]])

func cooling(p: Plot) -> void:
	p.ball(7.5, "octagon")
	p.many("fridge", [[10, 9], [11, 9], [16, 9], [17, 9]])
	p.many("tank_tall", [[10, 18], [17, 18]], N)
	p.block(13, 12, 2, 4, 0, 4, "scales")
	p.glow(Vector3(12.95, 1.2, 12), Vector3(12.95, 1.2, 16), 1)
	p.glow(Vector3(15.05, 1.2, 12), Vector3(15.05, 1.2, 16), 1)
	p.lamps([[11, 4.2, 14], [17, 4.2, 14]], 11, 2.6)

func pumps(p: Plot) -> void:
	p.ball(8.5, "grate", false, {deep = true})
	p.round_pit(Vector2(14, 14), 4.6)
	p.stairs(16, 13, 3, 3, E, DOWN + 1.5, 0, DOWN)
	p.stairs(13, 13, 3, 3, E, DOWN, DOWN + 1.5, DOWN)
	p.pool(Vector2(14, 14), 4)
	p.many("tank_tall", [[8, 10], [19, 18]])
	p.many("crate", [[9, 18], [18, 8]])
	p.lamps([[14, 5, 14], [12, -1.4, 12]], 12, 3)
	for spot in [[11.5, 13.5], [15.5, 17.5], [16.5, 11.5]]:
		p.creatures.append(p.at(Vector3(spot[0], DOWN, spot[1])))
	p.chest([[11, DOWN, 12], [12, DOWN, 16], [20, 0, 11], [8, 0, 16], [13, DOWN, 11]])

## You walk around the tank on two floors. What swims in it looks back.
func aquarium(p: Plot) -> void:
	p.ball(12.4, "wood", true)
	p.city.columns.append([p.at(Vector3(14, 0, 14)), 4.6, 9.5])
	p.ornament("*tank", Vector3(14, 0, 14), 4.5)
	p.ring(8.2, 14, "wood")
	p.stairs(9, 19, 8, 2, E)
	p.deck(17, 19, 3, 2, "wood")
	p.stairs(11, 7, 8, 2, W)
	p.deck(8, 7, 3, 2, "wood")
	p.pillars([[7, 8], [21, 8], [6, 19], [20, 19]])
	p.many("sofa", [[9, 4], [17, 22, UP]], S)
	p.many("planter", [[4, 9], [23, 18], [23, 9, UP], [4, 18, UP]])
	p.many("fish_tank", [[5, 6]], S)
	p.many("vending", [[21, 21]], N)
	p.lamps([[5, 3.6, 14], [23, 3.6, 14], [14, 3.6, 24], [14, 3.6, 4], [5, 8.4, 9], [23, 8.4, 19]])
	p.words("DO NOT KNOCK. IT KNOCKS BACK", Vector3(14, 8.6, 5), S, true)
	p.chest([[21, 0, 7], [6, 0, 20], [8, UP, 5], [20, UP, 21], [24, UP, 12]])
	p.goal(5.5, UP, 14.5)
	p.goal(21.5, UP, 8.5)

func greenhouse(p: Plot) -> void:
	p.ball(11.5, "wood", true)
	for spot in [[6, 7, 5, 4], [18, 7, 4, 3], [6, 17, 5, 4], [18, 19, 4, 2]]:
		p.block(spot[0], spot[1], spot[2], spot[3], 0, 0.8, "brick")
		for x in range(spot[0], spot[0] + spot[2], 2):
			for z in range(spot[1], spot[1] + spot[3], 2):
				p.ornament("fern", Vector3(x + 0.8, 0.78, z + 0.8), 0.75 + 0.12 * ((x * 3 + z) % 4))
	p.deck(12, 1, 4, 26, "grate")
	p.stairs(16, 9, 2, 8, S)
	p.deck(16, 17, 2, 2, "grate")
	p.pillars([[12, 8], [12, 19], [15, 8], [15, 19]])
	p.many("planter", [[4, 12], [9, 12], [23, 13], [13, 6, UP], [13, 21, UP]])
	p.lamps([[8, 4, 9], [21, 4, 9], [8, 4, 19], [20, 4, 20], [14, 9, 14]])
	p.glow(Vector3(11.97, UP - 0.15, 4), Vector3(11.97, UP - 0.15, 24), 2)
	p.chest([[10, 0, 14], [20, 0, 11], [21, 0, 17], [11, 0, 23], [17, 0, 5]])
	p.goal(13.5, UP, 14.5)

## Rows of seats climb up to the doors. The show goes on without players.
func theatre(p: Plot) -> void:
	p.ball(11.8, "carpet")
	p.block(7, 3, 14, 5, 0, 1.0, "wood")
	p.stairs(8, 8, 3, 2, N, 0, 1.0)
	p.stairs(17, 8, 3, 2, N, 0, 1.0)
	p.stairs(12, 13, 4, 8, S)
	# Low enough to walk up over the seats.
	for i in 8:
		for x in [7, 16]:
			p.block(x, 13 + i, 5, 1, 0, City.UP / 9 * (i + 1), "flesh")
	p.deck(2, 21, 24, 6, "carpet")
	p.block(7, 3, 1, 5, 1.0, 6, "brick")
	p.block(20, 3, 1, 5, 1.0, 6, "brick")
	p.block(8, 7, 12, 1, 4.8, 6, "brick")
	p.many("jukebox", [[13, 4, 1.0]])
	p.many("arcade", [[9, 4, 1.0], [18, 4, 1.0]])
	p.glow(Vector3(7, 0.9, 8.03), Vector3(21, 0.9, 8.03), 1)
	p.glow(Vector3(8, 4.75, 8.03), Vector3(20, 4.75, 8.03), 0)
	p.lamps([[14, 4.2, 5], [6, 4, 13], [22, 4, 13], [14, 8.4, 20], [10, 4, 11]])
	p.words("TONIGHT: YOU", Vector3(14, 5.4, 8.1), S, true)
	p.chest([[11, 1.0, 4], [16, 1.0, 5], [8, UP, 21], [19, UP, 21], [14, UP, 23]])
	p.goal(9.5, UP, 22.5)
	p.goal(18.5, UP, 22.5)

## Nine lives a night, and a bar in the middle.
func lucky_lung(p: Plot) -> void:
	p.ball(12.2, "carpet")
	p.ring(7.6, 14, "carpet")
	p.stairs(9, 18, 8, 2, E)
	p.deck(17, 18, 3, 3, "carpet")
	p.stairs(11, 8, 8, 2, W)
	p.deck(8, 7, 3, 3, "carpet")
	p.put("noodle_bar", 13, 0, 12, E, Vector2i(2, 4), 1.15)
	p.pillars([[7, 9], [20, 18]])
	p.many("arcade", [[5, 8], [5, 19]], E)
	p.many("arcade", [[22, 8], [22, 19]], W)
	p.many("arcade", [[8, 5, UP], [19, 5, UP]])
	p.many("table", [[9, 12], [9, 16], [18, 12], [18, 15]])
	p.many("sofa", [[13, 24, UP]], N)
	p.lamps([[14, 4, 14], [5, 3.6, 14], [23, 3.6, 14], [14, 9, 14], [14, 3.6, 4], [14, 3.6, 24]])
	for i in 24:
		var turn := func(k: int) -> Vector3: return Vector3(14 + cos(TAU * k / 24) * 7.3, UP + 3.6, 14 + sin(TAU * k / 24) * 7.3)
		p.glow(turn.call(i), turn.call(i + 1), i % 3)
	p.words("THE HOUSE ALWAYS BREATHES", Vector3(14, 9.6, 6), S, true)
	p.chest([[20, 0, 6], [6, 0, 21], [19, UP, 22], [7, UP, 21], [23, UP, 11]])
	p.goal(21.5, UP, 7.5)
	p.goal(5.5, UP, 14.5)

# --- Long and crossed ones.

func salt_church(p: Plot) -> void:
	p.capsule(Vector2(14, 10), Vector2(14, 18), 8.5, "marble", {glass = true})
	for z in [8, 10]:
		for x in [8, 13]:
			p.block(x, z, 4, 1, 0, 0.9, "counter")
	p.block(11, 2, 6, 4, 0, 0.5, "scales")
	p.put("statue", 13, 0.5, 4, S, Vector2i(2, 2), 6.5)
	p.deck(5, 19, 18, 8, "wood")
	p.stairs(18, 11, 2, 8, S)
	p.pillars([[8, 19], [19, 19]])
	p.many("planter", [[9, 5], [18, 5]])
	p.many("jukebox", [[13, 24, UP]], N)
	p.glow(Vector3(7, UP - 0.15, 18.97), Vector3(21, UP - 0.15, 18.97), 1)
	p.lamps([[14, 4, 5], [14, 6, 13], [14, 3.6, 22], [14, 8, 21]])
	p.words("SALT IS THY DAILY BREAD", Vector3(14, 6.4, 18.9), N, true)
	p.chest([[8, 0, 14], [16, 0, 15], [10, 0, 22], [17, UP, 22], [10, UP, 22]])
	p.goal(14.5, UP, 22.5)

## Four ways, and someone who sells directions.
func crossing(p: Plot) -> void:
	p.capsule(Vector2(6, 14), Vector2(22, 14), 4.6, "street")
	p.capsule(Vector2(14, 6), Vector2(14, 22), 4.6, "street")
	p.capsule(Vector2(14, 14), Vector2(14, 14), 7.6, "street", {glass = true})
	p.block(13, 13, 2, 2, 0, 3.4, "scales")
	p.many("vending", [[13, 12]], N)
	p.many("vending", [[14, 15]], S)
	p.many("planter", [[9, 9], [18, 9], [9, 18], [18, 18]])
	p.many("crate", [[5, 11], [22, 16]])
	p.words("SURFACE: 4 KM UP", Vector3(14, 2.9, 15.1), S)
	p.words("LOST? 5 CREDITS", Vector3(14, 2.9, 12.9), N)
	p.lamps([[14, 5.5, 14], [5, 4, 14], [23, 4, 14], [14, 4, 5], [14, 4, 23]], 12, 2.6)
	p.chest([[10, 0, 10], [17, 0, 18], [4, 0, 15], [23, 0, 12], [12, 0, 23]])

# --- Blocks without a window.

## Two pools under a low roof, and columns that sweat.
func bathhouse(p: Plot) -> void:
	p.room(3, 3, 22, 22, 7, "marble", "marble")
	p.pit(4, 5, 7, 7)
	p.pit(17, 16, 7, 7)
	p.stairs(9, 6, 2, 4, E, DOWN + 1.8, 0, DOWN)
	p.stairs(6, 6, 3, 4, E, DOWN, DOWN + 1.8, DOWN)
	p.stairs(17, 18, 2, 4, W, DOWN + 1.8, 0, DOWN)
	p.stairs(19, 18, 3, 4, W, DOWN, DOWN + 1.8, DOWN)
	p.pool(Vector2(7.5, 8.5), 4)
	p.pool(Vector2(20.5, 19.5), 4)
	p.pillars([[11, 5], [12, 12], [15, 15], [16, 22], [17, 9], [10, 18], [17, 4], [10, 23]], 0, 7, "lilac")
	p.block(4, 17, 6, 1, 0, 2.4, "lilac")
	p.block(18, 10, 6, 1, 0, 2.4, "lilac")
	p.many("sofa", [[20, 11]], S)
	p.many("washer", [[5, 16], [6, 16], [7, 16]], N)
	p.many("planter", [[4, 13], [23, 14]])
	p.lamps([[7, 4.5, 8], [21, 4.5, 20], [7, -1.5, 8], [21, -1.5, 20], [21, 4.5, 6], [7, 4.5, 21], [14, 5.5, 14]], 11, 2.8)
	p.words("NAKED OR ARMED, NOT BOTH", Vector3(14, 5.6, 4.1), S)
	p.chest([[22, 0, 5], [5, 0, 21], [21, 0, 8], [5, DOWN, 11], [22, DOWN, 17]])
	p.creatures.append(p.at(Vector3(5.5, DOWN, 5.5)))
	p.creatures.append(p.at(Vector3(22.5, DOWN, 22.5)))

## A square shaft with stairs around it, down to where the light ends.
func the_well(p: Plot) -> void:
	p.room(4, 4, 20, 20, 8, "concrete", "grate")
	p.pit(8, 8, 12, 12, -6.4)
	p.stairs(8, 8, 8, 3, W, -3.2, 0)
	p.block(16, 8, 4, 4, -6.4, -3.2, "canal")
	p.stairs(17, 12, 3, 6, N, -6.4, -3.2)
	p.pool(Vector2(14, 14), 7)
	p.pillars([[7, 7], [20, 7], [7, 20], [20, 20]], 0, 8)
	p.rim(8.03, 8.03, 11.94, 11.94, -0.12, 2)
	p.rim(8.03, 8.03, 11.94, 11.94, -3.3, 1)
	p.cable(Vector3(5, 7.6, 14), Vector3(23, 7.6, 14))
	p.many("crate", [[5, 5], [22, 22], [6, 22]])
	p.many("vending", [[5, 11]], E)
	p.lamps([[6, 4.5, 6], [22, 4.5, 22], [14, 6.5, 14], [13, -4.6, 16], [18, -1.5, 10]], 13)
	p.words("DEPTH IS A STATE OF MIND", Vector3(14, 6.2, 5.1), S)
	p.chest([[9, -6.4, 18], [12, -6.4, 13], [9, -6.4, 13], [15, -6.4, 18], [18, -3.2, 9]])
	for spot in [[11.5, 17.5], [10.5, 14.5], [14.5, 14.5]]:
		p.creatures.append(p.at(Vector3(spot[0], -6.4, spot[1])))

## Flats that nobody rents: a corridor in a cross on two floors, a room in each corner, and stairs in one.
func the_block(p: Plot) -> void:
	p.room(3, 3, 22, 22, 9.7, "concrete", "carpet")
	p.block(4, 4, 20, 20, 4.7, UP, "carpet")
	# Out of the corner with the stairs.
	p.cut(18, 18, 6, 6, 4.7, UP)
	for x in [10, 17]:
		for z in [4, 17]:
			p.block(x, z, 1, 7, 0, 9.7, "lilac" if x == 10 else "brick")
	for z in [10, 17]:
		for x in [4, 18]:
			p.block(x, z, 6, 1, 0, 9.7, "lilac" if x == 4 else "brick")
	for y in [0.0, UP]:
		p.cut(10, 7, 1, 2, y, y + 2.8)
		p.cut(6, 17, 2, 1, y, y + 2.8)
		p.cut(20, 10, 2, 1, y, y + 2.8)
		p.many("bed", [[4, 4, y], [22, 4, y], [8, 22, y]])
		p.many("fridge", [[8, 4, y], [18, 4, y]])
		p.many("shelf", [[4, 22, y]], N)
		p.lamps([[7, y + 3.6, 7], [21, y + 3.6, 7], [7, y + 3.6, 21], [14, y + 3.4, 14], [14, y + 3.4, 6], [14, y + 3.4, 21], [21, y + 3.4, 14]], 10, 2.8)
		# The doors have numbers, and somebody painted them once.
		var floor_number := 1 if y == 0 else 2
		p.doorway(11, 7, 2, y, E, "%d01" % floor_number, floor_number)
		p.doorway(6, 17, 2, y, N, "%d02" % floor_number, floor_number + 1)
		p.doorway(20, 11, 2, y, S, "%d03" % floor_number, floor_number)
		p.many("planter", [[11, 13, y], [16, 18, y]])
		p.many("sofa", [[16, 19, y]], W)
		p.many("crate", [[11, 21, y], [11, 22, y], [23, 11, y]])
		p.many("arcade", [[16, 6, y]], W)
		# Pipes along the corridors.
		for x: float in [11.3, 11.75, 16.6]:
			p.beam(Vector3(x, y + 4.35, 4), Vector3(x, y + 4.35, 24), 0.22, true)
		for z: float in [11.35, 16.65]:
			p.beam(Vector3(4, y + 4.1, z), Vector3(24, y + 4.1, z), 0.26, true)
		for z in [9.5, 18.5]:
			p.beam(Vector3(11, y + 4.55, z), Vector3(17, y + 4.55, z), 0.3)
		p.cable(Vector3(11, y + 4.2, 20.5), Vector3(17, y + 4.2, 20.5), true)
		p.cable(Vector3(18.5, y + 4.2, 11), Vector3(18.5, y + 4.2, 17), true)
	p.cut(18, 17, 3, 1, UP, UP + 2.8)
	p.cut(21, 17, 3, 1, 0, 2.8)
	# A flight, a landing, and back.
	p.stairs(21, 19, 3, 3, S, 0, 2.5)
	p.deck(18, 22, 6, 2, "octagon", 2.5)
	p.stairs(18, 19, 3, 3, N, 2.5, UP)
	p.deck(18, 18, 3, 1, "carpet")
	p.lamp(21, 7.5, 21, 2, 9, 2.6)
	p.many("vending", [[11, 4]], S)
	p.many("washer", [[16, 23], [16, 22]], W)
	p.words("RENT IS DUE", Vector3(10.95 + 0.1, 3.4, 5), E)
	p.words("NO CRYING AFTER 10", Vector3(16.9, 8.2, 22), W)
	p.chest([[5, 0, 7], [22, 0, 8], [5, 0, 20], [19, 0, 7], [8, 0, 19]])
	p.chest([[5, UP, 7], [22, UP, 8], [5, UP, 20], [19, UP, 7], [8, UP, 19]])
	p.goal(7.5, UP, 7.5)
	p.goal(20.5, UP, 7.5)
	p.goal(7.5, UP, 20.5)

## Three floors around a hole. The stairs go around with them.
func the_stack(p: Plot) -> void:
	p.room(5, 5, 18, 18, 14.6, "brick", "octagon")
	# The first floor, without the place where the first flight comes up.
	p.deck(6, 6, 4, 16, "octagon")
	p.deck(18, 6, 4, 16, "octagon")
	p.deck(10, 18, 8, 4, "octagon")
	p.deck(10, 9, 8, 1, "octagon")
	p.stairs(10, 6, 8, 3, E)
	# The second one.
	var top := UP * 2
	p.deck(6, 6, 16, 4, "wood", top)
	p.deck(6, 10, 4, 12, "wood", top)
	p.deck(10, 18, 12, 4, "wood", top)
	p.stairs(19, 10, 3, 8, S, UP, top)
	p.pillars([[10, 10], [17, 10], [10, 17], [17, 17]], 0, 14.6)
	p.shop(6, 17, 6, 5, N, UP)
	p.many("crate", [[7, 8], [20, 20], [12, 13], [7, 7, UP], [20, 20, top]])
	p.many("sofa", [[8, 6, top]])
	p.many("vending", [[16, 21]], N)
	p.block(12, 14, 4, 1, 0, 1.2, "lime")
	for y in [UP - 0.15, top - 0.15]:
		p.rim(10.03, 10.03, 7.94, 7.94, y, int(y) % 3)
	p.lamps([[8, 3.6, 8], [20, 3.6, 20], [14, 6, 14], [8, 8.4, 8], [20, 8.4, 20], [14, 13, 14], [8, 13, 20], [20, 13, 8]], 12)
	p.words("UP", Vector3(13, 2.4, 6.1), S, true)
	p.chest([[7, 0, 20], [16, 0, 11], [20, UP, 7], [16, UP, 20], [20, 0, 14]])
	p.chest([[7, top, 8], [14, top, 8], [7, top, 19], [14, top, 20], [20, top, 21]])
	p.goal(7.5, top, 13.5)
	p.goal(15.5, top, 7.5)

## Nothing but a lift, and three floors that wait for it.
func the_hoist(p: Plot) -> void:
	p.room(4, 4, 20, 20, 14.6, "shutter", "grate")
	var top := UP * 2
	# Two floors with a hole for the lift, and one for the stairs from below.
	p.deck(5, 5, 18, 7, "grate")
	p.deck(5, 16, 18, 7, "grate")
	p.deck(8, 12, 4, 4, "grate")
	p.deck(16, 12, 7, 4, "grate")
	p.cut(5, 9, 3, 9, 4.6, UP)
	p.stairs(5, 9, 3, 9, S)
	p.deck(5, 5, 18, 7, "octagon", top)
	p.deck(5, 16, 18, 7, "octagon", top)
	p.deck(5, 12, 7, 4, "octagon", top)
	p.deck(16, 12, 4, 4, "octagon", top)
	p.cut(20, 9, 3, 9, top - 0.4, top)
	p.stairs(20, 9, 3, 9, N, UP, top)
	p.lift(12, 12, [0.0, UP, top], [Vector3(14.5, 0, 17.5), Vector3(14.5, UP, 17.5), Vector3(14.5, top, 17.5)])
	p.pillars([[11, 11], [16, 11], [11, 16], [16, 16]], 0, 14.6, "metal")
	p.container(18, 18, 3, 3, 0, "orange")
	p.container(8, 6, 3, 2, 0, "lime")
	p.many("crate", [[7, 20], [21, 6], [8, 20, UP], [18, 6, UP], [6, 6, top], [21, 21, top]])
	p.many("shelf", [[6, 5, UP], [9, 5, UP], [17, 5, top]])
	p.many("vending", [[22, 11]], W)
	for y in [UP, top]:
		p.rim(11.97, 11.97, 4.06, 4.06, y - 0.15, int(y) % 2)
	p.lamps([[7, 3.6, 7], [21, 3.6, 21], [14, 3.6, 8], [8, 8.4, 20], [20, 8.4, 7], [7, 13, 7], [20, 13, 20], [14, 13, 14]], 12)
	p.words("0", Vector3(14, 3.6, 11), N, true)
	p.words("1", Vector3(14, 8.6, 11), N, true)
	p.words("2", Vector3(14, 13.4, 11), N, true)
	p.chest([[21, 0, 8], [9, 0, 21], [7, UP, 6], [20, UP, 21], [22, 0, 14]])
	p.chest([[7, top, 8], [12, top, 6], [7, top, 20], [18, top, 21], [21, top, 6]])
	p.goal(8.5, top, 14.5)
	p.goal(14.5, top, 7.5)

## Containers that nobody asked for back. Some you can climb.
func lost_cargo(p: Plot) -> void:
	p.room(2, 2, 24, 24, 10, "shutter", "grate")
	p.deck(3, 3, 22, 4, "grate")
	p.stairs(6, 7, 8, 2, E)
	p.deck(14, 7, 3, 2, "grate")
	p.pillars([[6, 6], [13, 6], [21, 6]])
	for each in [[4, 9, 3, 3, 0, "orange"], [4, 9, 3, 3, 2.7, "lime"], [8, 9, 3, 3, 0, "brick"], [19, 10, 5, 2, 0, "lime"], [4, 18, 6, 3, 0, "brick"], [4, 18, 3, 3, 2.7, "orange"], [8, 22, 3, 2, 0, "lime"], [18, 18, 3, 6, 0, "orange"], [22, 18, 2, 4, 0, "brick"], [18, 21, 3, 3, 2.7, "brick"]]:
		p.container(each[0], each[1], each[2], each[3], each[4], each[5])
	p.many("crate", [[12, 13], [11, 10], [12, 21], [17, 20], [19, 12], [10, 17], [8, 4, UP], [19, 4, UP]])
	p.lamps([[7, 6.5, 8], [20, 7, 14], [8, 7, 20], [21, 7.5, 21], [14, 3.6, 5], [14, 8.5, 14]])
	p.glow(Vector3(3, UP - 0.15, 7.03), Vector3(25, UP - 0.15, 7.03), 0)
	p.words("UNCLAIMED", Vector3(14, 7.6, 24.9), N, true)
	p.chest([[3, 0, 16], [21, 0, 23], [3, 0, 23], [24, 0, 13], [7, 0, 14]])
	p.chest([[5, UP, 4], [23, UP, 4], [10, UP, 5], [4, 0, 5], [23, 0, 4]])
	p.goal(6.5, UP, 4.5)
	p.goal(21.5, UP, 5.5)

func laundry(p: Plot) -> void:
	p.room(4, 4, 20, 20, 4.6, "lilac", "octagon")
	for z in [7, 8, 19, 20]:
		for x in [6, 7, 8, 9]:
			p.many("washer", [[x, z]], N if z in [7, 19] else S)
		for x in [18, 19, 20, 21]:
			p.many("washer", [[x, z]], N if z in [7, 19] else S)
	p.pillars([[10, 10], [17, 10], [10, 17], [17, 17]], 0, 4.6, "marble")
	p.many("sofa", [[13, 13]])
	p.many("vending", [[5, 10]], E)
	p.many("table", [[15, 14]])
	p.cable(Vector3(5, 4.2, 10.5), Vector3(23, 4.2, 10.5), true)
	p.cable(Vector3(5, 4.2, 17.5), Vector3(23, 4.2, 17.5), true)
	p.lamps([[8, 3.9, 14], [20, 3.9, 14], [14, 3.9, 7], [14, 3.9, 21]], 11, 2.8)
	p.words("BLOOD: EXTRA", Vector3(8, 3.4, 5.1), S)
	p.chest([[6, 0, 5], [21, 0, 5], [6, 0, 22], [21, 0, 22], [22, 0, 11]])

## Racks that hum. Somebody pays for them.
func servers(p: Plot) -> void:
	p.room(3, 3, 22, 22, 5.6, "metal", "grate")
	for x in [5, 8, 19, 22]:
		for z in [5, 18]:
			p.block(x, z, 1, 5, 0, 3, "metal")
			for y in [0.6, 1.3, 2.0]:
				p.glow(Vector3(x - 0.02, y, z + 0.3), Vector3(x - 0.02, y, z + 4.7), 1)
				p.glow(Vector3(x + 1.02, y, z + 0.3), Vector3(x + 1.02, y, z + 4.7), 2)
	p.block(13, 13, 2, 2, 0, 5.6, "metal")
	for y in [1.0, 2.2, 3.4]:
		p.rim(12.96, 12.96, 2.08, 2.08, y, 0)
	p.block(10, 9, 2, 1, 0, 1.2, "shutter")
	p.block(16, 18, 2, 1, 0, 1.2, "shutter")
	p.lamps([[7, 4.4, 14], [21, 4.4, 14], [14, 4.4, 7], [14, 4.4, 21]], 11, 2.4)
	p.words("IT KNOWS", Vector3(14, 4.6, 12.9), N)
	p.chest([[6, 0, 7], [21, 0, 7], [6, 0, 20], [21, 0, 20], [23, 0, 12]])

func guard_post(p: Plot) -> void:
	p.room(7, 7, 14, 14, 4.8, "concrete", "octagon")
	p.block(9, 9, 2, 1, 0, 1.1, "shutter")
	p.block(17, 18, 2, 1, 0, 1.1, "shutter")
	p.block(16, 11, 1, 2, 0, 1.1, "shutter")
	p.many("bed", [[8, 18]])
	p.many("fridge", [[19, 8]])
	p.many("crate", [[8, 10], [19, 17]])
	p.lamps([[14, 3.8, 14]], 12, 3.4)
	p.words("PAPERS", Vector3(9.5, 3.2, 8.1), S)

# --- Streets without a sky.

## A road on legs runs through the whole square, and everything that is cheaper lies under it.
func overpass(p: Plot) -> void:
	p.room(2, 2, 52, 24, 11.5, "concrete", "street")
	p.deck(14, 10, 28, 8, "street")
	p.stairs(6, 11, 8, 6, E)
	p.stairs(42, 11, 8, 6, W)
	# From the road to the doors of the first floor, over the street.
	for x in [12, 40]:
		p.deck(x, 3, 4, 7, "grate")
		p.deck(x, 18, 4, 7, "grate")
	# Shops on both sides. Their roofs hang a jump away from the road, and one bridge leads to each.
	for x in [19, 29]:
		p.shop(x, 3, 8, 5, S)
		p.shop(x, 20, 8, 5, N)
	p.deck(18, 3, 20, 5, "octagon")
	p.deck(18, 20, 20, 5, "octagon_hot")
	p.deck(33, 8, 2, 2, "grate")
	p.deck(21, 18, 2, 2, "grate")
	p.pillars([[17, 11], [17, 16], [24, 11], [24, 16], [31, 11], [31, 16], [38, 11], [38, 16]], 0, UP - City.SLAB, "concrete")
	p.stall(26, 13)
	p.stall(19, 14)
	p.many("van", [[34, 13], [22, 11, UP], [31, 15, UP]])
	p.many("barrier", [[16, 13, UP], [38, 13, UP], [27, 16, UP]], E)
	p.many("barrier", [[7, 8], [47, 19]])
	p.many("scooter", [[45, 8], [9, 19]])
	p.many("crate", [[29, 10], [21, 17], [37, 10], [20, 4, UP], [36, 23, UP], [35, 4, UP], [19, 23, UP]])
	p.many("vending", [[4, 5], [28, 3]])
	p.many("vending", [[51, 22], [28, 24]], N)
	p.many("planter", [[4, 21], [51, 6]])
	for z in [9.97, 18.03]:
		p.glow(Vector3(16, UP - 0.15, z), Vector3(40, UP - 0.15, z), 0 if z < 14 else 1)
	for x in [20, 26, 32]:
		p.glow(Vector3(x, UP + 0.02, 14), Vector3(x + 3, UP + 0.02, 14), 2)
	for x in [9, 17, 25, 31, 39, 47]:
		p.cable(Vector3(x, 9.6, 3), Vector3(x + 0.5, 9.6, 25), x in [17, 39])
	p.lamps([[8, 4, 6], [48, 4, 22], [7, 4, 21], [49, 4, 7], [21, 3.6, 13], [34, 3.6, 15], [23, 3.6, 5], [33, 3.6, 23], [14, 8.8, 14], [28, 9, 8], [42, 8.8, 14], [28, 9, 21]])
	p.words("LEVEL 9 IS CLOSED. SO IS 8", Vector3(28, 8.7, 3.1), S, true)
	p.words("TOLL: ONE FINGER", Vector3(28, 8.7, 24.9), N, true)
	p.city.leak = Rect2(p.box(14, 8, 28, 12))
	p.chest([[20, 0, 5], [31, 0, 5], [23, 0, 22], [33, 0, 22], [50, 0, 4]])
	p.chest([[24, UP, 4], [31, UP, 22], [36, UP, 6], [19, UP, 21], [26, UP, 23]])
	p.goal(28.5, UP, 5.5)
	p.goal(25.5, UP, 22.5)
	p.goal(20.5, UP, 14.5)
	p.goal(37.5, UP, 14.5)

## Half floors, and ramps from one side to the other. Nobody remembers on which one they parked.
func garage(p: Plot) -> void:
	p.room(3, 3, 22, 22, 14.6, "concrete", "street")
	var top := UP * 2
	# On the west side whole floors, on the east side halves.
	p.deck(4, 4, 7, 20, "street")
	p.deck(4, 4, 7, 20, "street", top)
	p.block(18, 4, 6, 20, 0, 2.5, "street")
	p.deck(18, 4, 6, 20, "street", UP + 2.5)
	p.stairs(11, 9, 7, 3, E, 0, 2.5)
	p.stairs(11, 16, 7, 3, W, 2.5, UP)
	p.stairs(11, 9, 7, 3, E, UP, UP + 2.5)
	p.stairs(11, 16, 7, 3, W, UP + 2.5, top)
	# The doors on the first floor.
	p.deck(11, 4, 6, 3, "grate")
	p.deck(11, 21, 6, 3, "grate")
	p.pillars([[10, 7], [10, 20], [18, 7], [18, 20]], 0, 14.6, "concrete")
	p.many("van", [[5, 7], [5, 18, UP], [5, 5, top]])
	p.many("van", [[21, 14, 2.5], [21, 6, UP + 2.5]], E)
	p.many("barrier", [[13, 13], [8, 12, UP], [7, 15, top]], E)
	p.many("barrier", [[20, 18, 2.5], [19, 14, UP + 2.5]])
	p.many("scooter", [[5, 21], [21, 11, 2.5], [6, 10, top]])
	p.many("crate", [[9, 22], [22, 4, 2.5], [4, 6, UP], [22, 22, UP + 2.5], [9, 22, top]])
	p.many("vending", [[4, 10]], E)
	for y in [UP, top]:
		p.glow(Vector3(11.03, y - 0.15, 4), Vector3(11.03, y - 0.15, 24), int(y) % 3)
	p.glow(Vector3(17.97, 2.3, 4), Vector3(17.97, 2.3, 24), 1)
	p.glow(Vector3(17.97, UP + 2.35, 4), Vector3(17.97, UP + 2.35, 24), 3)
	p.words("P1", Vector3(4.1, 3.0, 14), E)
	p.words("P3", Vector3(4.1, UP + 3.0, 10), E)
	p.words("P5", Vector3(4.1, top + 2.6, 14), E, true)
	p.words("P2", Vector3(23.9, 5.3, 12), W)
	p.words("P4", Vector3(23.9, UP + 5.4, 12), W, true)
	p.lamps([[7, 3.8, 8], [7, 3.8, 20], [21, 6, 8], [21, 6, 20], [7, 8.6, 14], [14, 8, 14], [21, 11, 14], [7, 13, 8], [7, 13, 20]], 12)
	p.chest([[5, 0, 12], [8, 0, 17], [22, 2.5, 21], [19, 2.5, 5], [5, UP, 22]])
	p.chest([[4, top, 11], [8, top, 20], [5, top, 22], [22, UP + 2.5, 13], [19, UP + 2.5, 22]])
	p.goal(5.5, top, 15.5)
	p.goal(8.5, top, 7.5)

## The city between two streets: roofs, planks from one to the next, and laundry over it all.
func rooftops(p: Plot) -> void:
	p.room(2, 2, 24, 24, 11.5, "brick", "street")
	p.shop(3, 3, 7, 7, S)
	p.shop(3, 18, 7, 7, E)
	p.shop(18, 3, 7, 7, W)
	p.deck(3, 3, 7, 7, "octagon")
	p.deck(3, 18, 7, 7, "octagon_hot")
	p.deck(18, 3, 7, 7, "marble")
	# The last house has its stairs outside, around a corner.
	p.block(18, 18, 7, 7, 0, 2.5, "concrete")
	p.stairs(18, 13, 2, 5, S, 0, 2.5)
	p.stairs(18, 19, 4, 2, W, 2.5, UP)
	p.block(18, 21, 7, 4, 2.5, UP, "green")
	# Bridges, and planks.
	p.deck(10, 3, 8, 4, "grate")
	p.deck(10, 19, 8, 6, "grate")
	p.deck(18, 10, 4, 8, "wood")
	p.deck(22, 16, 3, 2, "wood")
	p.deck(23, 18, 2, 3, "wood")
	p.stairs(6, 16, 8, 2, W)
	p.deck(3, 10, 3, 8, "wood")
	p.many("barrier", [[12, 12]], E)
	p.many("scooter", [[16, 10]], E)
	p.many("crate", [[21, 14], [23, 10], [4, 4, UP], [8, 23, UP], [23, 4, UP], [19, 24, UP], [24, 20, 2.5]])
	p.many("tank_tall", [[4, 23, UP], [22, 3, UP]])
	p.many("sofa", [[7, 6, UP]])
	p.many("planter", [[17, 8], [8, 19, UP], [19, 8, UP], [24, 22, UP]])
	p.many("vending", [[24, 11]], W)
	for each in [[Vector3(10.03, UP - 0.15, 3), Vector3(10.03, UP - 0.15, 10)], [Vector3(10.03, UP - 0.15, 18), Vector3(10.03, UP - 0.15, 25)], [Vector3(17.97, UP - 0.15, 3), Vector3(17.97, UP - 0.15, 10)], [Vector3(3, UP - 0.15, 10.03), Vector3(10, UP - 0.15, 10.03)], [Vector3(18, UP - 0.15, 10.03), Vector3(25, UP - 0.15, 10.03)]]:
		p.glow(each[0], each[1], int(each[0].x + each[0].z) % 4)
	for z in [7.5, 11.5, 15.5, 21.5]:
		p.cable(Vector3(3, 9.4, z), Vector3(25, 8.8, z + 0.5), int(z) % 2 == 1)
	p.lamps([[6, 3.6, 6], [22, 3.6, 6], [6, 3.6, 21], [14, 4, 14], [14, 8.8, 5], [6, 8.6, 21], [21, 8.6, 20], [22, 8.6, 8], [23, 3.8, 14]])
	p.words("NO SKY SINCE 2061", Vector3(3.1, 8.6, 14), E, true)
	p.words("JUMP AT YOUR OWN COST", Vector3(24.9, 8.6, 14), W, true)
	p.chest([[5, 0, 5], [20, 0, 5], [5, 0, 21], [24, 0, 16], [19, 0, 8]])
	p.chest([[5, UP, 8], [4, UP, 20], [23, UP, 23], [20, UP, 5], [6, UP, 23]])
	p.goal(6.5, UP, 21.5)
	p.goal(21.5, UP, 6.5)
	p.goal(23.5, UP, 20.5)

## Beds by the hour, stacked two high, and a walkway for whoever got one of the upper ones.
func capsule_inn(p: Plot) -> void:
	p.room(3, 3, 22, 22, 6.6, "lilac", "carpet")
	for z in [8, 17]:
		for x in [4, 17]:
			p.block(x, z, 7, 3, 0, 2.5, "metal")
			# Each hole has a frame of light. Behind some of them somebody sleeps.
			for side in [0, 1]:
				for k in 3:
					var from := Vector3(x + 0.35 + k * 2.2, 0.5, z - 0.02 + side * 3.04)
					var to := from + Vector3(1.8, 1.3, 0)
					var colour: int = (k + side + x + z) % 4
					p.glow(from, Vector3(to.x, from.y, from.z), colour)
					p.glow(Vector3(from.x, to.y, from.z), to, colour)
					p.glow(from, Vector3(from.x, to.y, from.z), colour)
					p.glow(Vector3(to.x, from.y, from.z), to, colour)
		# The upper row.
		p.many("bed", [[5, z, 2.5], [8, z, 2.5], [18, z, 2.5], [21, z, 2.5]] if z == 8 else [[5, z + 2, 2.5], [8, z + 2, 2.5], [18, z + 2, 2.5], [21, z + 2, 2.5]])
	p.deck(11, 9, 6, 2, "grate", 2.5)
	p.deck(11, 17, 6, 2, "grate", 2.5)
	p.deck(9, 11, 2, 6, "grate", 2.5)
	p.deck(17, 11, 2, 6, "grate", 2.5)
	p.stairs(11, 11, 2, 4, N, 0, 2.5)
	p.stairs(15, 13, 2, 4, S, 0, 2.5)
	p.many("vending", [[4, 5], [23, 5]])
	p.many("washer", [[4, 23], [5, 23], [22, 23], [23, 23]], N)
	p.many("sofa", [[8, 23]], N)
	p.many("table", [[19, 5]])
	p.many("planter", [[8, 5], [19, 22]])
	p.lamps([[7, 5.4, 6], [21, 5.4, 6], [14, 5.4, 14], [7, 5.4, 22], [21, 5.4, 22], [5, 4, 14], [23, 4, 14]], 11, 2.7)
	p.words("DREAMS NOT INCLUDED", Vector3(14, 5.6, 4.1), S)
	p.words("CHECK OUT WHILE YOU CAN", Vector3(14, 5.6, 23.9), N)
	p.chest([[6, 0, 5], [21, 0, 5], [6, 0, 22], [21, 0, 22], [14, 0, 15]])

## Tea on an island, with a view of what lives around it.
func tea_house(p: Plot) -> void:
	p.ball(11.4, "wood", true, {deep = true})
	p.round_pit(Vector2(14, 14), 8.2)
	p.block(11, 11, 6, 6, DOWN, 0, "wood")
	p.deck(5, 13, 6, 2, "wood", 0)
	p.deck(17, 13, 6, 2, "wood", 0)
	p.stairs(16, 17, 5, 2, E, DOWN, 0)
	p.stairs(7, 9, 5, 2, W, DOWN, 0)
	p.pool(Vector2(14, 14), 8)
	# Four red posts and a roof with turned up corners.
	p.pillars([[11, 11], [16, 11], [11, 16], [16, 16]], 0, 3.2, "flesh")
	p.block(10, 10, 8, 8, 3.2, 3.6, "awning")
	p.block(12, 12, 4, 4, 3.6, 4.4, "awning")
	p.rim(9.97, 9.97, 8.06, 8.06, 3.3, 1)
	p.rim(11.97, 11.97, 4.06, 4.06, 4.1, 0)
	p.many("table", [[13, 13]])
	p.many("planter", [[5, 9], [22, 9], [5, 18], [22, 18]])
	p.many("sofa", [[8, 5]], S)
	p.many("fish_tank", [[17, 22]], N)
	p.lamps([[14, 2.7, 14], [7, 3.8, 7], [21, 3.8, 21], [9, -1.6, 14], [19, -1.6, 14], [14, 8.4, 14], [21, 3.8, 7], [7, 3.8, 21]])
	p.words("DRINK SLOWLY. IT IS WATCHING", Vector3(14, 6.6, 6.4), S, true)
	p.chest([[9, DOWN, 12], [19, DOWN, 15], [8, DOWN, 17], [19, DOWN, 11], [15, 0, 15]])
	p.creatures.append(p.at(Vector3(9.5, DOWN, 17.5)))
	p.creatures.append(p.at(Vector3(18.5, DOWN, 10.5)))

## Vans go in at one end and come out as something else.
func chop_shop(p: Plot) -> void:
	p.room(4, 4, 20, 20, 6.4, "orange", "octagon")
	# One is up on the blocks, one waits.
	p.block(12, 13, 4, 2, 0, 0.5, "metal")
	p.many("van", [[12, 13, 0.5]])
	p.many("van", [[19, 18]], E)
	p.rim(11.4, 12.4, 5.2, 3.2, 0.03, 2)
	p.many("shelf", [[6, 5], [9, 5]])
	p.many("tank_tall", [[18, 5], [19, 5]])
	p.many("scooter", [[7, 18], [7, 20]])
	p.many("barrier", [[9, 9], [18, 10]])
	p.many("barrier", [[8, 15]], E)
	p.many("crate", [[21, 6], [22, 7], [5, 9], [10, 22]])
	p.many("washer", [[5, 17]], E)
	for z in [8, 19]:
		p.beam(Vector3(5, 5.2, z), Vector3(23, 5.2, z), 0.34)
	p.beam(Vector3(14, 5.5, 5), Vector3(14, 5.5, 23), 0.4)
	p.cable(Vector3(5, 5.9, 14), Vector3(23, 5.9, 14))
	p.lamps([[14, 4.6, 11], [14, 4.6, 17], [7, 4.4, 7], [21, 4.4, 21], [7, 4.4, 20], [21, 4.4, 8]], 11, 2.8)
	p.words("IT WAS LIKE THAT WHEN WE FOUND IT", Vector3(14, 5.3, 5.1), S)
	p.chest([[22, 0, 9], [6, 0, 7], [6, 0, 22], [17, 0, 22], [22, 0, 17]])
