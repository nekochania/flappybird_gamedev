extends CanvasLayer
## Обрабатывает ввод даже при остановленном дереве. Пауза общая для физики и музыки,
## поэтому меню не пересчитывает позицию песни после продолжения.

@onready var overlay = $Overlay
@onready var buttons = $Overlay/CenterContainer/VBoxContainer

func _ready() -> void:
	overlay.hide()
	buttons.get_node("ResumeButton").pressed.connect(GameManager.resume_game)
	buttons.get_node("SettingsButton").pressed.connect(_open_settings)
	buttons.get_node("RestartButton").pressed.connect(GameManager.restart_game)
	buttons.get_node("MenuButton").pressed.connect(GameManager.return_to_menu)
	GameManager.state_changed.connect(_on_state_changed)
	_on_state_changed(GameManager.state)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if $SettingsMenu.is_open():
			return
		if GameManager.state == GameManager.State.PLAYING:
			GameManager.pause_game()
			get_viewport().set_input_as_handled()
		elif GameManager.state == GameManager.State.PAUSED:
			GameManager.resume_game()
			get_viewport().set_input_as_handled()

func _on_state_changed(new_state: GameManager.State) -> void:
	overlay.visible = new_state == GameManager.State.PAUSED
	if overlay.visible:
		buttons.get_node("ResumeButton").grab_focus()
	else:
		$SettingsMenu.close()

func _open_settings() -> void:
	$SettingsMenu.open(buttons.get_node("SettingsButton"), buttons)
