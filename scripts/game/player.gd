extends CharacterBody2D
## Движение игрока измеряется временем музыкальной шкалы. Пока первый буфер трека
## не дошёл до выхода, импульс прыжка сохраняется, а полёт ещё не продвигается.

const Timeline := preload("res://scripts/game/rhythm_timeline.gd")

signal flapped
signal died
signal monitor_changed(charged: bool)

@export var gravity: float = 720.0
@export var flap_velocity: float = -245.0
@export var max_fall_speed: float = 380.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var afterimages: Node2D = $Afterimages

var started := false
var alive := true
var monitor_charged := false
var motion_clock: Timeline
var _glitch_tween: Tween
var _flight_history: Array[Vector3] = []

func _ready() -> void:
	sprite.play("fly")

func flash_jump_cue() -> void:
	$CueAnimation.play(&"flash")

func bind_timeline(clock: Timeline) -> void:
	motion_clock = clock
	# При сокращении длительности доли в r раз скорость умножаем на r,
	# а ускорение на r². Так сохраняется высота прыжка на одинаковой доле.
	# Поправка на полшага учитывает применение гравитации до перемещения.
	var ratio := Timeline.BEAT_LENGTH / clock.beat_duration
	var half_step := 0.5 / Engine.physics_ticks_per_second
	var continuous_impulse := flap_velocity + gravity * half_step
	gravity *= ratio * ratio
	flap_velocity = continuous_impulse * ratio - gravity * half_step
	max_fall_speed *= ratio

func set_overclock_visuals(amount: float) -> void:
	sprite.speed_scale = 1.0 + 0.6 * amount
	afterimages.modulate.a = amount
	afterimages.visible = amount > 0.0
	if not afterimages.visible:
		_flight_history.clear()

func charge_monitor() -> void:
	if monitor_charged:
		return
	monitor_charged = true
	monitor_changed.emit(true)

func play_glitch(duration := 0.14) -> void:
	var effect := sprite.material as ShaderMaterial
	if _glitch_tween:
		_glitch_tween.kill()
	effect.set_shader_parameter("pulse", 1.0)
	_glitch_tween = create_tween()
	_glitch_tween.tween_property(effect, "shader_parameter/pulse", 0.0, duration)

func _physics_process(delta: float) -> void:
	if not alive:
		return

	if Input.is_action_just_pressed("jump"):
		started = true
		velocity.y = flap_velocity
		flapped.emit()

	if not started:
		return

	if motion_clock:
		delta = motion_clock.frame_delta
		if delta <= 0.0:
			return

	velocity.x = 0.0
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)

	# Средняя скорость за переменный шаг отличается от скорости в конце шага
	# на g·Δt/2. Добавка стандартного полушага сохраняет исходную траекторию.
	var standard_step := 1.0 / Engine.physics_ticks_per_second
	var vertical_speed := minf(velocity.y + 0.5 * gravity * (standard_step - delta), max_fall_speed)
	var collision := move_and_collide(Vector2(0.0, vertical_speed * delta))
	if collision:
		if not _recover_from_obstacle(collision.get_collider()):
			die()
		return

	var target_angle := deg_to_rad(clampf(velocity.y * 0.045, -12.0, 16.0))
	sprite.rotation = lerp_angle(sprite.rotation, target_angle, minf(delta * 8.0, 1.0))
	if afterimages.visible:
		_update_afterimages()

	var height := get_viewport_rect().size.y
	if global_position.y < 20.0 or global_position.y > height - 22.0:
		die()

func _recover_from_obstacle(collider: Object) -> bool:
	if not monitor_charged or not collider is AnimatableBody2D:
		return false
	var obstacle := (collider as AnimatableBody2D).get_parent() as SignalObstacle
	if not obstacle:
		return false
	monitor_charged = false
	global_position.y = obstacle.global_position.y
	velocity = Vector2.ZERO
	reset_physics_interpolation()
	play_glitch(0.36)
	monitor_changed.emit(false)
	return true

func _update_afterimages() -> void:
	_flight_history.push_front(Vector3(position.y, sprite.rotation, sprite.frame))
	if _flight_history.size() > 10:
		_flight_history.pop_back()
	var delay := 3
	for ghost: AnimatedSprite2D in afterimages.get_children():
		var pose := _flight_history[mini(delay, _flight_history.size() - 1)]
		ghost.position.y = pose.x - position.y
		ghost.rotation = pose.y
		ghost.frame = int(pose.z)
		delay += 3

func die() -> void:
	if not alive:
		return
	alive = false
	velocity = Vector2.ZERO
	sprite.pause()
	died.emit()
