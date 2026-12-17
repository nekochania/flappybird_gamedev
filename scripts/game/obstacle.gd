extends Node2D
## Показывает один проход. Получает время песни в секундах через функцию, поэтому
## не зависит от способа воспроизведения и не накапливает собственную ошибку шага.

class_name SignalObstacle

const Sequence := preload("res://scripts/game/obstacle_sequence.gd")
const Bonus := preload("res://scripts/game/rhythm_bonuses.gd")
const PICKUP_SCENES := {
	Bonus.Kind.OVERCLOCK: preload("res://scenes/game/bonus_disc.tscn"),
	Bonus.Kind.SLOW: preload("res://scenes/game/bonus_globe.tscn"),
	Bonus.Kind.MONITOR: preload("res://scenes/game/bonus_monitor.tscn"),
	Bonus.Kind.DOCUMENT: preload("res://scenes/game/document_trail.tscn"),
}

signal passed
signal pickup_collected(kind: int)

const Pickup := preload("res://scripts/game/pickup.gd")
const SCORING_OFFSET := 14.0

@export var half_width := 64.0
@export var photos: Array[Texture2D]

@onready var visuals: Node2D = $Visuals
@onready var reveal: AnimationPlayer = $Reveal
@onready var upper_photo := get_node_or_null("Visuals/Upper/UpperWindow/ImageArea/Photo") as TextureRect
@onready var lower_photo := get_node_or_null("Visuals/Lower/LowerWindow/ImageArea/Photo") as TextureRect

var world_scale := 1.0
var _spec: Sequence.Spawn
var _elapsed_seconds: Callable
var _origin_x: float
var _scored := false

func initialize(spec: Sequence.Spawn, origin: Vector2, scale_factor: float, elapsed_seconds: Callable) -> void:
	assert(not is_inside_tree() and _spec == null and elapsed_seconds.is_valid())
	_spec = spec
	_elapsed_seconds = elapsed_seconds
	world_scale = scale_factor
	_origin_x = origin.x
	position.y = origin.y + spec.gap_offset

func _ready() -> void:
	assert(_spec != null, "Call initialize before adding an obstacle to the scene.")
	_update_world_position()
	visuals.hide()
	_spawn_pickup()
	_apply_window_art()

func _spawn_pickup() -> void:
	if _spec.pickup == Bonus.Kind.NONE:
		return
	var anchor: Node2D = $Visuals/PickupAnchor
	anchor.position.y = absf(anchor.position.y) * _spec.side
	var scene: PackedScene = PICKUP_SCENES[_spec.pickup]
	var item := scene.instantiate()
	anchor.add_child(item)
	if item is Pickup:
		item.collected.connect(pickup_collected.emit)
	else:
		for child in item.get_children():
			if child is Pickup:
				child.collected.connect(pickup_collected.emit)

func _apply_window_art() -> void:
	if not upper_photo or not lower_photo or photos.size() < 2:
		return
	var upper_index := _spec.photo_index % photos.size()
	var lower_index := (upper_index + 1 + _spec.photo_shift % (photos.size() - 1)) % photos.size()
	upper_photo.texture = photos[upper_index]
	lower_photo.texture = photos[lower_index]
	$Visuals/Upper/UpperWindow.set_filter(_spec.upper_filter)
	$Visuals/Lower/LowerWindow.set_filter(_spec.lower_filter)

func _physics_process(_delta: float) -> void:
	_update_world_position()
	var viewport_rect := get_viewport_rect()
	var to_viewport := get_global_transform_with_canvas()
	if not visuals.visible and (to_viewport * Vector2(-half_width, 0)).x <= viewport_rect.end.x:
		reveal.play(&"reveal")
		reveal.advance(0.0)
		visuals.show()
	if not _scored and position.x + half_width < _origin_x - SCORING_OFFSET:
		_scored = true
		passed.emit()
	if (to_viewport * Vector2(half_width, 0)).x < viewport_rect.position.x:
		queue_free()

func _update_world_position() -> void:
	# При пересечении разность времён равна нулю. Overclock растягивает
	# расстояние относительно игрока, не сдвигая долю прохождения.
	var elapsed: float = _elapsed_seconds.call()
	position.x = _origin_x + (_spec.crossing_time - elapsed) * _spec.speed * world_scale
