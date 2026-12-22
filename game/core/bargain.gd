class_name Bargain
## Deals between divers: who agrees, and who gets what.

const LAST_CALL := 180.0
const TEMPERS := {honest = 0.8, greedy = 0.6, treacherous = 0.9, hothead = 0.3}

## A diver's part, by how much of the Breach they were there for.
static func weight(joined_at: float, ended_at: float) -> float:
	return clampf((ended_at - joined_at) / maxf(ended_at, 1.0), 0.05, 1.0)

static func can_join(time_left: float) -> bool:
	return time_left >= LAST_CALL

## Late divers grow faster, but only enough to have a chance.
static func catch_up(joined_at: float) -> float:
	return 1.0 + 0.6 * clampf(joined_at / Clock.LENGTH, 0, 1)

static func split(total: int, weights: Array) -> Array:
	var whole := 0.0
	for each in weights:
		whole += each
	var parts := []
	var given := 0
	for each in weights:
		parts.append(int(total * each / whole))
		given += parts[-1]
	for i in total - given:
		parts[i % parts.size()] += 1
	return parts

## level_gap is how many Surge levels stronger you are than them.
static func chance(temper: String, reputation: int, shot_at: bool, level_gap: int) -> float:
	if shot_at:
		return 0.0
	return clampf(TEMPERS[temper] + 0.05 * reputation + 0.04 * level_gap, 0.05, 0.97)
