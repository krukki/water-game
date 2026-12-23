class_name Goals
## What you have to do. Everything new shows up as a list first, and then each sign flies
## from the list to its own place in the world.

## Seconds between two lines, that the list stands still, between two signs leaving, and in flight.
const LINE := 0.22
const READ := 2.4
const AFTER := 0.18
const FLIGHT := 0.85
const TICKED := 3.0

## {key, words, short, room, at, ready, row, rows, age, done, left}
var entries: Array[Dictionary] = []

## list is what Run.goals() says now. With drop, whatever is gone was given up instead of done.
func step(delta: float, list: Array, drop := false) -> void:
	for each in entries:
		each.age += delta
		if each.done:
			each.left -= delta
	var fresh := []
	for goal in list:
		var known := entries.filter(func(e): return e.key == goal.key and not e.done)
		if known:
			known[0].merge(goal, true)
		else:
			fresh.append(goal)
	for i in fresh.size():
		entries.append(fresh[i].merged({row = i, rows = fresh.size(), age = 0.0, done = false, left = TICKED}))
	for each in entries:
		if not each.done and not list.any(func(goal): return goal.key == each.key):
			each.done = true
			if drop:
				each.left = 0.0
	entries = entries.filter(func(e): return e.left > 0)

## When the sign of an entry leaves the list.
static func leaves(entry: Dictionary) -> float:
	return entry.rows * LINE + READ + entry.row * AFTER

## How far a sign is on its way: 0 in the list, 1 in its place.
func flown(entry: Dictionary) -> float:
	return clampf((entry.age - leaves(entry)) / FLIGHT, 0, 1)

## How clearly the words of a line can be read.
func seen(entry: Dictionary) -> float:
	return clampf((entry.age - entry.row * LINE) / 0.2, 0, 1) * (1 - clampf((entry.age - leaves(entry)) / 0.4, 0, 1))

func listing() -> bool:
	return entries.any(func(e): return flown(e) < 1 and not e.done)
