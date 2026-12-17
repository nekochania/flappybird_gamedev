extends RefCounted
## Хранит метки двух циклов в порядке времени. На входе шаги внутри цикла,
## на выходе абсолютное время от первой доли и сквозной номер для защиты от повторов.

const Patterns := preload("res://scripts/game/rhythm_patterns.gd")
const CYCLE_STEPS := Patterns.STEPS_PER_CYCLE

class Cue:
	var id: int
	var time: float

	func _init(index: int, seconds: float) -> void:
		id = index
		time = seconds

var current: Patterns.Cycle
var _next: Patterns.Cycle
var _cycle_at: Callable
var _step_seconds: float
var _duration: float
var _cues: Array[Cue] = []
var _next_id := 0

func _init(cycle_at: Callable, beat_seconds: float, duration: float) -> void:
	_cycle_at = cycle_at
	_step_seconds = Patterns.step_length(beat_seconds)
	_duration = duration
	current = _load_cycle(0)
	_next = _load_cycle(CYCLE_STEPS)

func _load_cycle(start_step: int) -> Patterns.Cycle:
	var cycle: Patterns.Cycle = _cycle_at.call(start_step)
	for offset in cycle.cues:
		var seconds := (start_step + offset) * _step_seconds
		if seconds >= _duration:
			break
		_cues.append(Cue.new(_next_id, seconds))
		_next_id += 1
	return cycle

func advance_cycle(start_step: int) -> void:
	# Раннее нажатие могло уже попасть в следующий цикл. Сохраняем те же объекты
	# меток, чтобы после перехода повторное нажатие не дало ещё одно очко.
	_cues = _cues.slice(current.cues.size())
	current = _next
	_next = _load_cycle(start_step + CYCLE_STEPS)

func nearest(seconds: float, window: float) -> Cue:
	var match_cue: Cue
	var best_error := window
	for cue in _cues:
		if cue.time > seconds + window:
			break
		var error := absf(seconds - cue.time)
		if error <= best_error:
			best_error = error
			match_cue = cue
	return match_cue

func upcoming_times(seconds: float, limit: int) -> PackedFloat32Array:
	var times := PackedFloat32Array()
	for cue in _cues:
		if times.size() >= limit:
			break
		if cue.time >= seconds:
			times.append(cue.time)
	return times
