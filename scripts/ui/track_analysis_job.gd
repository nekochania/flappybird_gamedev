extends RefCounted
## Владеет рабочим потоком одного файла. Декодирование идёт блоками, чтобы при смене
## трека можно было прерваться, не дожидаясь распаковки всей записи.

const Analyzer := preload("res://scripts/ui/track_beat_analyzer.gd")
const BLOCK_FRAMES := 4096

var _thread := Thread.new()
var _mutex := Mutex.new()
var _cancelled := false

func start(stream: AudioStream, completed: Callable) -> void:
	var playback := stream.instantiate_playback()
	var rate_hz := AudioServer.get_mix_rate()
	var frame_limit := int(stream.get_length() * rate_hz)
	if not playback or _thread.start(_run.bind(playback, rate_hz, frame_limit, completed)) != OK:
		completed.call(Analyzer.Result.new())

func cancel() -> void:
	_mutex.lock()
	_cancelled = true
	_mutex.unlock()
	if _thread.is_started():
		_thread.wait_to_finish()

func _is_cancelled() -> bool:
	_mutex.lock()
	var value := _cancelled
	_mutex.unlock()
	return value

func _run(playback: AudioStreamPlayback, rate_hz: float, remaining_frames: int, completed: Callable) -> void:
	var features := Analyzer.Features.new(rate_hz)
	playback.start()
	while remaining_frames > 0 and not _is_cancelled():
		var frames := playback.mix_audio(1.0, mini(BLOCK_FRAMES, remaining_frames))
		if frames.is_empty():
			break
		features.append_pcm(frames)
		remaining_frames -= frames.size()
	playback.stop()
	if not _is_cancelled():
		var result := Analyzer.new().analyze(features)
		_finish.call_deferred(result, completed)

func _finish(result: Analyzer.Result, completed: Callable) -> void:
	# Отмена могла уже дождаться потока, пока результат стоял в очереди
	# главного потока. Нельзя повторно завершать поток и применять старую сетку.
	if _cancelled:
		return
	_thread.wait_to_finish()
	if completed.is_valid():
		completed.call(result)
