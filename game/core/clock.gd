class_name Clock
## The countdown. It decides how dangerous the city is and how high the water stands.

const LENGTH := 720.0
const WARNING := 20.0
## Water height in metres for each quarter, then for after the glass breaks.
## Until then it stays in the pools, below the streets.
const WATER: Array[float] = [-0.65, -0.55, -0.45, -0.3, 1.75]

var left := LENGTH
## How much higher the danger is because this market lies deeper.
var deep := 0.0

func tick(seconds: float) -> void:
	left -= seconds

func elapsed() -> float:
	return LENGTH - left

func broken() -> bool:
	return left <= 0

func stage() -> int:
	return clampi(int(elapsed() / (LENGTH / 4)), 0, 4)

## 1 at the start, 4 when the clock runs out, and still rising after that.
func danger() -> float:
	return 1.0 + deep + 3.0 * elapsed() / LENGTH

func water_goal() -> float:
	return WATER[stage()]

func water_warning() -> bool:
	var into := fposmod(elapsed(), LENGTH / 4)
	return stage() < 4 and into > LENGTH / 4 - WARNING

func text() -> String:
	var seconds := ceili(absf(left))
	return "%s%d:%02d" % ["+" if left < 0 else "", seconds / 60, seconds % 60]
