extends Control
## Связывает виджеты с настройками трека. Вывод найденной сетки идёт без сигналов,
## иначе автоматическая подстановка считалась бы ручной правкой.

const GAME_SCENE := "res://scenes/game/game.tscn"
const Settings := preload("res://scripts/ui/track_settings.gd")
const TrackClock := preload("res://scripts/game/track_clock.gd")
const Patterns := preload("res://scripts/game/rhythm_patterns.gd")

@onready var browser: FileDialog = %AudioFiles
@onready var preview: TrackClock = %Preview
@onready var preview_button: Button = %PreviewButton
@onready var launch_button: Button = %LaunchButton
@onready var bpm: SpinBox = %Tempo
@onready var first_beat: SpinBox = %FirstBeat
@onready var filename: Label = %Filename
@onready var status: Label = %Status

@onready var indicator: ProgressBar = %BeatIndicator
var settings := Settings.new()

func _ready() -> void:
	settings.changed.connect(_render)
	bpm.min_value = Settings.MIN_BPM
	bpm.max_value = Settings.MAX_BPM
	%ChooseButton.pressed.connect(_choose_file)
	%BackButton.pressed.connect(GameManager.return_to_menu)
	preview_button.pressed.connect(_toggle_preview)
	launch_button.pressed.connect(_launch)
	browser.file_selected.connect(_load_file)
	preview.finished.connect(_render)
	bpm.value_changed.connect(func(value: float) -> void: settings.set_grid(value, settings.first_beat))
	first_beat.value_changed.connect(func(value: float) -> void: settings.set_grid(settings.bpm, value))
	%HalfTempo.pressed.connect(_scale_tempo.bind(0.5))
	%DoubleTempo.pressed.connect(_scale_tempo.bind(2.0))
	%Earlier.pressed.connect(_shift_grid.bind(-0.02))
	%Later.pressed.connect(_shift_grid.bind(0.02))
	_render()

func _process(_delta: float) -> void:
	# Начало каждой доли совпадает со сбросом полоски. Считаем фазу от
	# слышимой позиции файла, чтобы правки сетки применялись без перезапуска.
	var seconds := preview.heard_position() - settings.first_beat if preview.playing else -1.0
	indicator.value = fposmod(seconds / Patterns.beat_length(settings.bpm), 1.0) if seconds >= 0.0 else 0.0

func _scale_tempo(factor: float) -> void:
	settings.set_grid(settings.bpm * factor, settings.first_beat)

func _shift_grid(seconds: float) -> void:
	settings.set_grid(settings.bpm, settings.first_beat + seconds)

func _render() -> void:
	if not settings.filename.is_empty():
		filename.text = settings.filename
	bpm.set_value_no_signal(settings.bpm)
	first_beat.set_value_no_signal(0.0)
	first_beat.max_value = settings.length
	first_beat.set_value_no_signal(settings.first_beat)
	%HalfTempo.disabled = settings.bpm * 0.5 < Settings.MIN_BPM - 0.5
	%DoubleTempo.disabled = settings.bpm * 2.0 > Settings.MAX_BPM + 0.5
	preview_button.disabled = settings.stream == null
	preview_button.text = "Stop preview" if preview.playing else "Preview from start"
	launch_button.disabled = not settings.can_launch
	status.text = settings.status_text()

func _input(event: InputEvent) -> void:
	if not preview.playing or browser.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		# Пробел отмечает слышимый звук, а не позицию уже подготовленного буфера.
		settings.set_grid(settings.bpm, preview.heard_position())
		get_viewport().set_input_as_handled()

func _choose_file() -> void:
	preview.stop()
	_render()
	browser.popup_centered_ratio(0.70)

func _load_file(path: String) -> void:
	preview.stop()
	preview.stream = null
	settings.load_file(path)

func _exit_tree() -> void:
	settings.cancel_analysis()

func _toggle_preview() -> void:
	if preview.playing:
		preview.stop()
	elif settings.stream:
		preview.stream = settings.stream
		preview.start_clock()
	_render()

func _launch() -> void:
	if not settings.can_launch:
		return
	preview.stop()
	GameManager.start_track_game(
		GAME_SCENE, settings.stream, settings.bpm, settings.first_beat, settings.dynamics
	)
