extends RefCounted
## Единственный источник игрового времени. Физика и подсказки следуют за
## слышимой позицией выбранного файла с поправкой на задержку аудиовыхода.

signal step_reached(step: int)
signal jump_cue
signal finished

const Events := preload("res://scripts/game/rhythm_events.gd")
const Patterns := preload("res://scripts/game/rhythm_patterns.gd")
const TrackClock := preload("res://scripts/game/track_clock.gd")
const STEPS_PER_BEAT := Patterns.STEPS_PER_BEAT
const STEPS_PER_CYCLE := Patterns.STEPS_PER_CYCLE
const BEAT_LENGTH := Patterns.BASE_BEAT_SECONDS

var elapsed := 0.0
var frame_delta := 0.0
var duration: float
var beat_duration: float
var events: Events
var beat_position: float:
	get:
		return maxf(float(_step - 1) / STEPS_PER_BEAT, elapsed / beat_duration)

var _song: TrackClock
var _step := 0
var _running := false

func _init(cycle_at: Callable, beat_length: float, song: TrackClock) -> void:
	_song = song
	duration = song.duration
	beat_duration = beat_length
	events = Events.new(cycle_at, beat_duration, duration)

func start() -> void:
	if _step > 0 or _running:
		return
	_running = true
	_song.start_clock()
	_dispatch_step()

func stop() -> void:
	_running = false
	_song.stop()
	frame_delta = 0.0

func advance(delta: float) -> void:
	if not _running:
		return
	var position := _song.advance_clock(elapsed, delta)
	frame_delta = position - elapsed
	elapsed = position
	if _song.ended:
		stop()
		finished.emit()
		return
	# Малый допуск компенсирует округление на границе шага. Догоняем все шаги
	# по абсолютному номеру, не перезапуская таймер от фактического времени кадра.
	# Конец файла исключён так же, как при построении списка меток.
	var due_step := Patterns.step_at(elapsed + 0.00001, beat_duration)
	while _running and _step <= due_step and _step * Patterns.step_length(beat_duration) < duration:
		_dispatch_step()

func _dispatch_step() -> void:
	var local_step := _step % STEPS_PER_CYCLE
	if local_step == 0 and _step > 0:
		events.advance_cycle(_step)
	step_reached.emit(_step)
	if local_step in events.current.cues:
		jump_cue.emit()
	_step += 1
