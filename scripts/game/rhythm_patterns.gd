extends RefCounted
## Общая сетка для маршрута и музыки. Шаг соответствует шестнадцатой ноте,
## четыре шага составляют долю, четыре доли составляют такт.

enum Passage { WINDOW, PAINT, PANELS, RECOVERY }
enum Route { DESCENT_FIRST, CLIMB_FIRST }

const BASE_BEAT_SECONDS := 60.0 / 90.0
const STEPS_PER_BEAT := 4
const BARS_PER_CYCLE := 4
const STEPS_PER_BAR := 16
const STEPS_PER_CYCLE := STEPS_PER_BAR * BARS_PER_CYCLE

# После построения нельзя менять число меток или порядок препятствий —
# на их основе уже могут быть вычислены номера меток следующего цикла.
class Cycle:
	var cues: Array[int]
	var passages: Array[Passage]

	func _init(steps: Array[int], bars: Array[Passage]) -> void:
		cues = steps
		passages = bars
		cues.make_read_only()
		passages.make_read_only()

static func beat_length(bpm: float) -> float:
	return 60.0 / bpm

static func step_length(beat: float) -> float:
	return beat / STEPS_PER_BEAT

static func step_at(elapsed: float, beat: float) -> int:
	return floori(elapsed / step_length(beat))
