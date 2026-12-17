extends Node2D
## Создаёт проходы по готовому плану и передаёт события подбора и прохождения игре.

signal passed
signal pickup_collected(kind: int)

const Sequence := preload("res://scripts/game/obstacle_sequence.gd")
const Patterns := preload("res://scripts/game/rhythm_patterns.gd")
const OBSTACLE_SCENES: Dictionary[Patterns.Passage, PackedScene] = {
	Patterns.Passage.WINDOW: preload("res://scenes/game/obstacle.tscn"),
	Patterns.Passage.PAINT: preload("res://scenes/game/paint_obstacle.tscn"),
	Patterns.Passage.PANELS: preload("res://scenes/game/hardware_obstacle.tscn"),
}

func spawn(spec: Sequence.Spawn, player_x: float, world_scale: float, elapsed_seconds: Callable) -> void:
	var obstacle := OBSTACLE_SCENES[spec.passage].instantiate() as SignalObstacle
	var origin := Vector2(player_x, get_viewport_rect().size.y * 0.5)
	obstacle.initialize(spec, origin, world_scale, elapsed_seconds)
	obstacle.passed.connect(passed.emit)
	obstacle.pickup_collected.connect(pickup_collected.emit)
	add_child(obstacle)
