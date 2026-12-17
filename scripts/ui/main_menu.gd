extends Control
## Кнопка запуска открывает выбор песни и настройку сетки.

func _ready() -> void:
	var buttons = $CenterContainer/VBoxContainer
	buttons.get_node("TrackButton").grab_focus()
	buttons.get_node("TrackButton").pressed.connect(_on_track_pressed)
	buttons.get_node("SettingsButton").pressed.connect(_on_settings_pressed)
	buttons.get_node("ExitButton").pressed.connect(_on_exit_pressed)

func _on_track_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/track_setup.tscn")

func _on_settings_pressed() -> void:
	var buttons := $CenterContainer/VBoxContainer
	$SettingsMenu.open(buttons.get_node("SettingsButton"), buttons)

func _on_exit_pressed() -> void:
	get_tree().quit()
