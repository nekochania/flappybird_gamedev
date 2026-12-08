extends CharacterBody2D

signal flapped
signal died

@export var gravity: float = 720.0
@export var flap_velocity: float = -245.0
@export var max_fall_speed: float = 380.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var started := false
var alive := true

func _ready() -> void:
	sprite.play("fly")

func _physics_process(delta: float) -> void:
	if not alive:
		return

	if Input.is_action_just_pressed("jump"):
		started = true
		velocity.y = flap_velocity
		flapped.emit()

	if not started:
		return

	velocity.x = 0.0
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)

	var collision := move_and_collide(velocity * delta)
	if collision:
		die()
		return

	var target_angle := deg_to_rad(clampf(velocity.y * 0.045, -12.0, 16.0))
	sprite.rotation = lerp_angle(sprite.rotation, target_angle, minf(delta * 8.0, 1.0))

	var height := get_viewport_rect().size.y
	if global_position.y < 20.0 or global_position.y > height - 22.0:
		die()

func die() -> void:
	if not alive:
		return
	alive = false
	velocity = Vector2.ZERO
	sprite.pause()
	died.emit()
