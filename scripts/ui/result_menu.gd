extends CanvasLayer

@onready var overlay = $Overlay
@onready var buttons = $Overlay/CenterContainer/VBoxContainer

func _ready() -> void:
	overlay.hide()
	buttons.get_node("RestartButton").pressed.connect(GameManager.restart_game)
	buttons.get_node("MenuButton").pressed.connect(GameManager.return_to_menu)
	GameManager.state_changed.connect(_on_state_changed)
	_on_state_changed(GameManager.state)

func _on_state_changed(new_state: GameManager.State) -> void:
	overlay.visible = new_state in [GameManager.State.VICTORY, GameManager.State.DEFEAT]
	if overlay.visible:
		buttons.get_node("Title").text = "Victory" if new_state == GameManager.State.VICTORY else "Defeat"
		buttons.get_node("RestartButton").grab_focus()
