extends CanvasLayer
## Показывает статистику завершённого забега. Точность считается по попыткам игрока,
## поэтому пропущенная без нажатия метка влияет на комбо, но не на знаменатель.

@onready var overlay = $Overlay
@onready var buttons = $Overlay/CenterContainer/VBoxContainer

func set_run_stats(score: int, combo: int, hits: int, attempts: int) -> void:
	var accuracy := "%d%% (%d/%d)" % [roundi(100.0 * hits / attempts), hits, attempts] if attempts > 0 else "—"
	var score_line := "Score %d" % score
	buttons.get_node("Stats").text = "%s\nMax combo ×%d\nJump accuracy %s" % [score_line, combo, accuracy]

func _ready() -> void:
	overlay.hide()
	buttons.get_node("RestartButton").pressed.connect(GameManager.restart_game)
	buttons.get_node("MenuButton").pressed.connect(GameManager.return_to_menu)
	GameManager.state_changed.connect(_on_state_changed)
	_on_state_changed(GameManager.state)

func _on_state_changed(new_state: GameManager.State) -> void:
	overlay.visible = new_state in [GameManager.State.VICTORY, GameManager.State.DEFEAT]
	if overlay.visible:
		buttons.get_node("Title").text = "Track complete" if new_state == GameManager.State.VICTORY else "Signal lost"
		buttons.get_node("RestartButton").grab_focus()
