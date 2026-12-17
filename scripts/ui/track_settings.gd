extends RefCounted
## Хранит параметры запуска независимо от виджетов. Отмена защищает от результата
## другого файла, а версия сетки сохраняет правки в пределах текущего анализа.

signal changed

const Patterns := preload("res://scripts/game/rhythm_patterns.gd")
const Analyzer := preload("res://scripts/ui/track_beat_analyzer.gd")
const Dynamics := preload("res://scripts/game/track_dynamics.gd")

const Job := preload("res://scripts/ui/track_analysis_job.gd")
const MIN_BPM := Analyzer.MIN_BPM
const MAX_BPM := Analyzer.MAX_BPM

var stream: AudioStream
var filename := ""
var bpm := 90.0
var first_beat := 0.0
var dynamics: Dynamics
var length: float:
	get:
		return stream.get_length() if stream else 0.0
var can_launch: bool:
	get:
		return stream != null and not _analysis_pending and length - first_beat >= 4.0 * Patterns.beat_length(bpm)

var _job: Job
var _grid_revision := 0
var _analysis_status := ""
var _analysis_pending := false

func status_text() -> String:
	if filename.is_empty():
		return "MP3, WAV or Ogg Vorbis"
	if not stream:
		return "Could not read this file. Choose MP3, WAV or Ogg Vorbis."
	if not _analysis_pending and not can_launch:
		return "Leave at least four beats after the first beat."
	return _analysis_status

func set_grid(tempo: float, offset: float) -> void:
	if _update_grid(tempo, offset):
		_grid_revision += 1
		changed.emit()

func _update_grid(tempo: float, offset: float) -> bool:
	var next_bpm := clampf(snappedf(tempo, 0.1), MIN_BPM, MAX_BPM)
	var next_offset := clampf(snappedf(offset, 0.001), 0.0, length)
	if next_bpm == bpm and next_offset == first_beat:
		return false
	bpm = next_bpm
	first_beat = next_offset
	return true

func cancel_analysis() -> void:
	if _job:
		_job.cancel()
		_job = null

func load_file(path: String) -> void:
	cancel_analysis()
	filename = path.get_file()
	dynamics = null
	match path.get_extension().to_lower():
		"mp3":
			stream = AudioStreamMP3.load_from_file(path)
		"wav":
			stream = AudioStreamWAV.load_from_file(path)
			if stream:
				(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
		"ogg":
			stream = AudioStreamOggVorbis.load_from_file(path)
		_:
			stream = null
	_analysis_pending = stream != null
	_analysis_status = "Analyzing beat and song dynamics…" if stream else ""
	first_beat = 0.0
	changed.emit()
	if stream:
		_job = Job.new()
		_job.start(stream, _apply_grid.bind(_grid_revision))

func _apply_grid(result: Analyzer.Result, revision: int) -> void:
	_job = null
	_analysis_pending = false
	dynamics = result.dynamics
	# После ручной правки отклоняем только найденные BPM и сдвиг.
	# Карта активности привязана к файлу и остаётся полезной.
	if _grid_revision != revision:
		_analysis_status = "Manual grid. Check the beat indicator."
	elif not result.has_grid():
		_analysis_status = "No clear beat found. Set the grid by ear."
	else:
		_analysis_status = "Tentative grid. Check the beat indicator." if result.tentative else "Grid detected. Check the beat indicator."
		_update_grid(result.bpm, result.first_beat_seconds)
	changed.emit()
