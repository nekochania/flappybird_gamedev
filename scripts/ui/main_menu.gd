extends Control

@export var game_scene: PackedScene

func _ready() -> void:
	var buttons = $CenterContainer/VBoxContainer
	buttons.get_node("PlayButton").pressed.connect(_on_play_pressed)
	buttons.get_node("SettingsButton").pressed.connect(_on_settings_pressed)
	buttons.get_node("ExitButton").pressed.connect(_on_exit_pressed)

func _on_play_pressed() -> void:
	GameManager.start_game(game_scene.resource_path)

func _on_settings_pressed() -> void:
	$SettingsMenu.open()

func _on_exit_pressed() -> void:
	get_tree().quit()
