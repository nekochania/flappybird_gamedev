extends Node2D
## Связывает карту, часы и игровые правила на один забег. Приоритет физики −20 в game.tscn
## позволяет обновить время до обработки прыжка и перемещения препятствий.

const TrackClock := preload("res://scripts/game/track_clock.gd")
const Timeline := preload("res://scripts/game/rhythm_timeline.gd")
const TrackChart := preload("res://scripts/game/track_chart.gd")
const Sequence := preload("res://scripts/game/obstacle_sequence.gd")
const Spawner := preload("res://scripts/game/obstacle_spawner.gd")
const RhythmInput := preload("res://scripts/game/rhythm_input.gd")
const RunScore := preload("res://scripts/game/run_score.gd")
const Patterns := preload("res://scripts/game/rhythm_patterns.gd")
const BonusRules := preload("res://scripts/game/rhythm_bonuses.gd")
const Player := preload("res://scripts/game/player.gd")
const Background := preload("res://scripts/game/rhythm_background.gd")
const BonusEffects := preload("res://scripts/game/bonus_effects.gd")
@onready var player: Player = $Player
@onready var song: TrackClock = $Song
@onready var obstacles: Spawner = $Obstacles
@onready var rhythm_label: Label = $HUD/Combo
@onready var background: Background = $Desktop/Hills
@onready var bonus_effects: BonusEffects = $BonusEffects

@export var music_seed := 0
var timeline: Timeline
var bonuses := BonusRules.new()
var rhythm_input := RhythmInput.new()
var score := RunScore.new()
var _sequence: Sequence
var _track_chart: TrackChart
var _started := false
var _finished := false

func _ready() -> void:
	if not GameManager.custom_track:
		# При запуске игровой сцены из редактора файл ещё не выбран.
		set_physics_process(false)
		player.set_physics_process(false)
		get_tree().change_scene_to_file.call_deferred("res://scenes/ui/track_setup.tscn")
		return
	var beat := Patterns.beat_length(GameManager.custom_bpm)
	song.stream = GameManager.custom_track
	song.first_beat = GameManager.custom_first_beat
	song.duration = song.stream.get_length() - song.first_beat
	_track_chart = TrackChart.new(beat, song.first_beat, GameManager.custom_dynamics, music_seed)
	timeline = Timeline.new(_track_chart.cycle_at, beat, song)
	_sequence = Sequence.new(beat, music_seed, TrackChart.PAINT_OFFSET)
	obstacles.passed.connect(_on_obstacle_passed)
	obstacles.pickup_collected.connect(_on_pickup_collected)
	bonuses.monitor_collected.connect(player.charge_monitor)
	bonuses.document_collected.connect(score.record_document)
	player.bind_timeline(timeline)
	bonus_effects.bind_bonuses(bonuses, beat, song)
	timeline.step_reached.connect(_on_step)
	timeline.finished.connect(_on_track_finished)
	var screen_size := get_viewport_rect().size
	player.position = Vector2(screen_size.x * 0.2, screen_size.y * 0.5)
	player.died.connect(_on_player_died)
	player.flapped.connect(_on_player_flapped)
	player.monitor_changed.connect($HUD/MonitorStatus.set_visible)
	timeline.jump_cue.connect($HUD/CueAnimation.play.bind(&"flash"))
	timeline.jump_cue.connect(player.flash_jump_cue)

	if GameManager.state == GameManager.State.MENU:
		GameManager.set_state(GameManager.State.PLAYING)

func _physics_process(delta: float) -> void:
	timeline.advance(delta)

func _on_step(step: int) -> void:
	var local_step := step % Patterns.STEPS_PER_CYCLE
	@warning_ignore("integer_division")
	var bar := local_step / Patterns.STEPS_PER_BAR
	var bar_step := local_step % Patterns.STEPS_PER_BAR
	if step % Patterns.STEPS_PER_BEAT == 0:
		@warning_ignore("integer_division")
		bonuses.advance(step / Patterns.STEPS_PER_BEAT)
	if bar_step == 0:
		# Опорное время берём из номера шага. При задержке кадра несколько
		# тактов могут быть обработаны в одном кадре с разным временем начала.
		_on_downbeat(bar, step * Patterns.step_length(timeline.beat_duration))

func _on_player_died() -> void:
	_finish_run(false)

func _on_track_finished() -> void:
	_finish_run(true)

func _finish_run(completed: bool) -> void:
	if _finished:
		return
	_finished = true
	timeline.stop()
	bonuses.clear()
	$ResultMenu.set_run_stats(score.total, rhythm_input.best_combo, rhythm_input.hits, rhythm_input.attempts)
	GameManager.finish_game(completed)

func _elapsed_seconds() -> float:
	return timeline.elapsed

func _on_downbeat(bar_index: int, bar_time: float) -> void:
	var passage: Patterns.Passage = timeline.events.current.passages[bar_index]
	var spec := _sequence.next(passage, bar_time, timeline.duration)
	if spec:
		obstacles.spawn(spec, player.position.x, bonus_effects.world_scale, _elapsed_seconds)
	player.play_glitch()
	get_tree().call_group("rhythm_windows", "play_accent")
	var change_palette := bar_index == Patterns.BARS_PER_CYCLE - 1
	background.accent(change_palette, timeline.beat_duration)

func _on_player_flapped() -> void:
	if _finished:
		return
	if not _started:
		_started = true
		timeline.start()
		$HUD/RhythmStrip.start(timeline)
		return

	var grade := rhythm_input.judge(timeline.events, timeline.elapsed)
	score.record_jump(grade, rhythm_input.perfect_streak)
	rhythm_label.text = "Combo ×%d" % rhythm_input.combo

func _on_pickup_collected(kind: BonusRules.Kind) -> void:
	if _finished:
		return
	$HUD/LastItem.text = "Item   %s" % BonusRules.PICKUP_NAMES[kind]
	bonuses.collect(kind, timeline.beat_position)

func _on_obstacle_passed() -> void:
	if _finished:
		return
	score.record_pass(bonuses.overclock)
