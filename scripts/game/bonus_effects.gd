extends Node
## Преобразует длительность бонусов в эффекты. Отсчёт долей остаётся у RhythmBonuses,
## поэтому завершение анимации не влияет на множитель очков.

const BonusRules := preload("res://scripts/game/rhythm_bonuses.gd")
const OVERCLOCK_SPEED_GAIN := 0.25
const SLOW_RATE := 0.8

var _beat_duration: float
@onready var player = $"../Player"
@onready var obstacles: Node2D = $"../Obstacles"
@onready var background = $"../Desktop/Hills"
@onready var overclock_label: Label = $"../HUD/OverclockStatus"
@onready var slow_label: Label = $"../HUD/SlowStatus"

var world_scale: float:
	get:
		return 1.0 + OVERCLOCK_SPEED_GAIN * _overclock_amount

var _overclock := false
var _overclock_amount := 0.0
var _speed_tween: Tween
var _slow_active := false
var _slow_amount := 0.0
var _slow_tween: Tween
var _song: AudioStreamPlayer
var _original_time_scale := 1.0
var _original_audio_speed := 1.0

func bind_bonuses(bonuses: BonusRules, beat_duration: float, song: AudioStreamPlayer) -> void:
	_song = song
	_beat_duration = beat_duration
	bonuses.beat_changed.connect(_on_bonus_beat)

func _on_bonus_beat(kind: BonusRules.Kind, beats_remaining: int) -> void:
	match kind:
		BonusRules.Kind.OVERCLOCK:
			_on_overclock_beat(beats_remaining)
		BonusRules.Kind.SLOW:
			_on_slow_beat(beats_remaining)

func _on_overclock_beat(beats_remaining: int) -> void:
	if beats_remaining == 0:
		_overclock = false
		if _speed_tween:
			_speed_tween.kill()
		_set_overclock_amount(0.0)
		overclock_label.hide()
		return

	if not _overclock:
		_overclock = true
		_set_overclock_amount(1.0)
	elif beats_remaining == 1:
		_ramp_overclock(0.0, _beat_duration)

	overclock_label.text = "OVERCLOCK · 2× POINTS PER PASS  /  %02d" % beats_remaining
	overclock_label.show()
	$"../HUD/OverclockAnimation".play(&"flash")

func _ramp_overclock(target: float, duration: float) -> void:
	if _speed_tween:
		_speed_tween.kill()
	_speed_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_speed_tween.tween_method(_set_overclock_amount, _overclock_amount, target, duration)

func _set_overclock_amount(amount: float) -> void:
	_overclock_amount = amount
	background.set_overclock(amount, world_scale)
	player.set_overclock_visuals(amount)
	for obstacle: SignalObstacle in obstacles.get_children():
		obstacle.world_scale = world_scale

func _on_slow_beat(beats_remaining: int) -> void:
	if beats_remaining == 0:
		_end_slow_motion()
		background.set_slow(0.0)
		slow_label.hide()
		return
	if not _slow_active:
		_slow_active = true
		_original_time_scale = Engine.time_scale
		_original_audio_speed = _song.pitch_scale
		_set_slow_amount(1.0)
	elif beats_remaining == 1:
		_ramp_slow_motion(0.0, _beat_duration)
	slow_label.text = "SLOW MOTION  /  %02d" % beats_remaining
	slow_label.show()

func _ramp_slow_motion(target: float, duration: float) -> void:
	if _slow_tween:
		_slow_tween.kill()
	_slow_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_slow_tween.tween_method(_set_slow_amount, _slow_amount, target, duration)

func _set_slow_amount(amount: float) -> void:
	_slow_amount = amount
	var rate := lerpf(1.0, SLOW_RATE, amount)
	# Умножаем обе исходные скорости на один коэффициент. Если изменить
	# только физику, курсор записи начнёт опережать игровую сетку.
	Engine.time_scale = _original_time_scale * rate
	_song.pitch_scale = _original_audio_speed * rate
	background.set_slow(amount)

func _end_slow_motion() -> void:
	if not _slow_active:
		return
	if _slow_tween:
		_slow_tween.kill()
	_slow_active = false
	_slow_amount = 0.0
	Engine.time_scale = _original_time_scale
	if is_instance_valid(_song):
		_song.pitch_scale = _original_audio_speed

# При перезапуске из паузы последняя доля может не наступить.
# Восстанавливаем скорость даже при досрочном выходе из сцены.
func _exit_tree() -> void:
	_end_slow_motion()
