extends RefCounted
## Подбирает порядок манёвров под динамику записи. Отсчёт шагов начинается с первой
## доли, а карта громкости измерена от начала файла, поэтому учитываем смещение.

const Patterns := preload("res://scripts/game/rhythm_patterns.gd")
const Dynamics := preload("res://scripts/game/track_dynamics.gd")
const Route = Patterns.Route
const Passage = Patterns.Passage
const DESCENT_CUES: Array[int] = [0, 4, 8, 12, 16, 20, 26, 28, 32, 36, 38, 40, 42, 44, 48, 52, 58, 60]
const CLIMB_CUES: Array[int] = [0, 4, 8, 12, 16, 20, 22, 26, 30, 34, 40, 44, 48, 52, 54, 56, 60]

const PAINT_OFFSET := -84.0
const RECOVERY_WINDOW_CHANCE := 0.5
var _seed: int
var _track_dynamics: Dynamics
var _step_duration: float
var _first_beat: float

func _init(beat: float, first_beat: float, dynamics: Dynamics, seed_value: int) -> void:
	_seed = seed_value if seed_value != 0 else randi()
	_step_duration = Patterns.step_length(beat)
	_first_beat = first_beat
	_track_dynamics = dynamics

func cycle_at(step: int) -> Patterns.Cycle:
	var last := Passage.RECOVERY
	if step > 0:
		var rng := RandomNumberGenerator.new()
		rng.seed = _seed ^ step
		if rng.randf() < RECOVERY_WINDOW_CHANCE:
			last = Passage.WINDOW
	if _track_route_at(step) == Route.CLIMB_FIRST:
		return Patterns.Cycle.new(CLIMB_CUES, [Passage.WINDOW, Passage.PAINT, Passage.PANELS, last])
	return Patterns.Cycle.new(DESCENT_CUES, [Passage.WINDOW, Passage.PANELS, Passage.PAINT, last])

func _track_route_at(cycle_step: int) -> int:
	if _track_dynamics:
		var bar_duration := Patterns.STEPS_PER_BAR * _step_duration
		# Первый такт занят широким окном. Сравниваем два следующих такта
		# и ставим подъём на более выраженный акцент.
		var first_maneuver := _first_beat + cycle_step * _step_duration + bar_duration
		match _track_dynamics.strongest_maneuver_bar(first_maneuver, bar_duration):
			0:
				return Route.CLIMB_FIRST
			1:
				return Route.DESCENT_FIRST
	@warning_ignore("integer_division")
	return (cycle_step / Patterns.STEPS_PER_CYCLE) % Route.size()
