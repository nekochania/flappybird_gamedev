extends AudioStreamPlayer
## Сопоставляет позицию декодера и реальное время звучания. Предпросмотр и игра
## используют один способ учёта задержки аудиовыхода.

const DRIFT_GAIN := 0.20
const MAX_CORRECTION_RATIO := 0.40

var first_beat := 0.0
var duration := 0.0
var ended := false
var _latency := 0.0
var _tail_left := -1.0
var _audible := false

func _ready() -> void:
	finished.connect(_on_stream_finished)

func heard_position() -> float:
	# Между микшированиями позиция потока меняется скачками. Прибавляем время после
	# последнего блока и вычитаем очередь вывода. Обе величины в реальных секундах,
	# поэтому для перевода в секунды записи учитываем замедление звука.
	var offset := (AudioServer.get_time_since_last_mix() - _latency) * pitch_scale
	return get_playback_position() + offset

func start_clock() -> void:
	_tail_left = -1.0
	_audible = false
	ended = false
	_latency = AudioServer.get_output_latency()
	play(first_beat)

func _on_stream_finished() -> void:
	_tail_left = _latency

func advance_clock(previous: float, delta: float) -> float:
	var position := previous
	if _tail_left >= 0.0:
		# После finished звук ещё остаётся в выходном буфере. Он опустошается
		# в реальном времени, даже если игровое время замедлено.
		_tail_left -= delta / Engine.time_scale
		ended = _tail_left <= 0.0
		if not ended:
			position = minf(duration, previous + delta)
	elif playing:
		var heard := heard_position() - first_beat
		if _audible:
			var predicted := previous + delta
			var limit := delta * MAX_CORRECTION_RATIO
			# За кадр гасим пятую часть рассогласования. Предел ±40% шага защищает
			# физику от скачков курсора и не позволяет движению развернуться назад.
			var correction := clampf((heard - predicted) * DRIFT_GAIN, -limit, limit)
			position = minf(duration, predicted + correction)
		elif heard > 0.0:
			_audible = true
			position = minf(heard, delta)
	return position
