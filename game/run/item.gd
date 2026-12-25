class_name Item
extends Node3D
## Something in the city that a diver can use, by pressing a key or by holding it.

## These need only one press. Everything else has to be held.
const QUICK := ["chest", "crate", "chip", "gun", "lift", "market", "core", "snack"]
## These lie around, and float over the floor so that you see them.
const LOOSE := ["chip", "gun", "health", "core"]
## How long something flies when it jumps out of a chest.
const FLIGHT := 0.75

var kind := ""
var id := ""
var label := ""
var hold := 1.0
var worked := 0.0
## Whether someone worked at it in this step. Else the work goes back.
var tended := false
## The same for the step before, so that others can see it.
var tended_last := false
var done := false
var marked := 0.0
var clock := 0.0
var active := false
var look: Node3D
var goal := false
## Where it jumped out of, seen from where it lands, and how far on its way it is. It waits first when that is below 0.
var from := Vector3.ZERO
var flight := FLIGHT

# Only for cameras.
## Whether it works for you.
var mine := false
## How sure it is that it sees you, from 0 to 1.
var notice := 0.0
## It looks away for a while after it has rung the alarm.
var rest := 0.0
var beep := 0.0

func part() -> float:
	return clampf(worked / hold, 0, 1)

func flying() -> bool:
	return flight < FLIGHT

func leap(out_of: Vector3, wait := 0.0) -> void:
	from = out_of - position
	flight = -wait

## Where its look is on the way, seen from where it lands.
func on_the_way() -> Vector3:
	var gone := clampf(flight / FLIGHT, 0, 1)
	return from * (1 - gone) + Vector3.UP * 3.4 * gone * (1 - gone)
