extends Area2D
## Сообщает о подборе один раз. До отложенного удаления несколько пересечений
## в одном физическом кадре могли бы повторно начислить очки за документ.

const BonusRules := preload("res://scripts/game/rhythm_bonuses.gd")

signal collected(kind: BonusRules.Kind)

@export var kind: BonusRules.Kind = BonusRules.Kind.OVERCLOCK

var _taken := false

func _on_body_entered(_body: Node2D) -> void:
	if _taken:
		return
	_taken = true
	hide()
	collected.emit(kind)
	queue_free()
