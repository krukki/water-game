class_name Things
## How big the things are that stand in the market, seen from above, as their models are drawn:
## from x, to x, from z, to z, and how high. A test compares them with the models.

const SIZE := {
	arcade = [-0.45, 0.45, -0.45, 0.53, 1.87], bed = [-0.95, 0.95, -0.48, 0.48, 0.67], crate = [-0.49, 0.49, -0.49, 0.49, 1.08],
	fish_tank = [-1.48, 1.48, -0.48, 0.48, 2.0], fridge = [-0.47, 0.47, -0.41, 0.46, 1.97], jukebox = [-0.55, 0.55, -0.31, 0.34, 1.64],
	noodle_bar = [-2.1, 2.1, -0.98, 1.54, 3.3], planter = [-0.47, 0.47, -0.47, 0.47, 2.3], reactor_core = [-1.0, 1.0, -1.0, 1.0, 3.3],
	shelf = [-0.97, 1.37, -0.35, 0.35, 2.16], sofa = [-1.67, 1.67, -0.54, 0.54, 0.97], stall = [-2.0, 2.0, -1.4, 1.4, 2.67],
	statue = [-1.21, 1.21, -1.15, 1.15, 6.41], table = [-0.98, 0.98, -0.47, 0.47, 1.19], tank_tall = [-0.46, 0.46, -0.46, 0.46, 2.39],
	vending = [-0.48, 0.48, -0.43, 0.51, 2.11], washer = [-0.47, 0.47, -0.43, 0.48, 1.05],
	van = [-1.97, 1.98, -0.96, 0.96, 1.74], barrier = [-0.95, 0.95, -0.31, 0.31, 1.08], scooter = [-0.97, 0.86, -0.33, 0.33, 1.2],
	# What you can use.
	bench = [-0.95, 0.95, -0.49, 0.47, 1.85], bomb = [-0.48, 0.48, -0.48, 0.48, 1.02], cage = [-0.75, 0.75, -0.75, 0.75, 2.3],
	chest = [-0.65, 0.65, -0.44, 0.45, 0.89], gun_chest = [-1.05, 1.05, -0.42, 0.42, 0.77], idol = [-0.96, 0.96, -0.96, 0.96, 1.8],
	camera = [-0.24, 0.24, -0.44, 0.24, 3.79], relay = [-0.43, 0.49, -0.28, 0.29, 2.39], seal = [-0.99, 0.99, -0.99, 0.99, 2.45], terminal = [-0.9, 0.9, -0.93, 0.52, 2.05],
	market = [-1.15, 1.15, -0.64, 0.76, 2.7],
	cradle = [-0.62, 0.62, -0.62, 0.62, 1.76], valve = [-0.9, 0.9, -0.56, 0.56, 1.7], vault = [-0.8, 0.8, -0.78, 0.78, 1.9],
}

## Leaves give way, and a roof on four posts lets you through: what stops you there is less than what you see.
const SOLID := {
	planter = [[-0.46, 0.46, -0.46, 0.46, 0.9]],
	stall = [[-2.0, 2.0, -0.5, 0.5, 1.1], [-1.96, -1.84, -1.41, -1.29, 2.66], [1.84, 1.96, -1.41, -1.29, 2.66], [-1.96, -1.84, 1.29, 1.41, 2.66], [1.84, 1.96, 1.29, 1.41, 2.66]],
	noodle_bar = [[-1.95, 1.95, -0.85, 0.87, 1.15], [-1.93, -1.77, -0.88, -0.72, 3.0], [1.77, 1.93, -0.88, -0.72, 3.0]],
}

## The ground something covers, in so many quarter turns.
static func area(size: Array, place: Vector3, turn: int) -> Rect2:
	var a := Vector2(size[0], size[2])
	var b := Vector2(size[1], size[3])
	for i in posmod(turn, 4):
		a = Vector2(a.y, -a.x)
		b = Vector2(b.y, -b.x)
	return Rect2(Vector2(place.x, place.z) + a.min(b), (b - a).abs())
