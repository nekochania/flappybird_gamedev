extends Node2D

@onready var player = $Player

func _ready() -> void:
	var screen_size := get_viewport_rect().size
	player.position = Vector2(screen_size.x * 0.2, screen_size.y * 0.5)
	player.died.connect(_on_player_died)

	if GameManager.state == GameManager.State.MENU:
		GameManager.set_state(GameManager.State.PLAYING)

func _on_player_died() -> void:
	GameManager.finish_game(false)
