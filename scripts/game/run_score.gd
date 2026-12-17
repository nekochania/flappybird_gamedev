extends RefCounted
## Стоимость действий за один забег. Серия точных прыжков и обычное комбо
## различаются, а удвоение очков действует только на прохождение препятствий.

const RhythmInput := preload("res://scripts/game/rhythm_input.gd")

var total := 0

func record_jump(grade: RhythmInput.Grade, perfect_streak: int) -> void:
	match grade:
		RhythmInput.Grade.HIT:
			total += 1
		RhythmInput.Grade.PERFECT:
			if perfect_streak >= 8:
				total += 4
			elif perfect_streak >= 4:
				total += 3
			else:
				total += 2

func record_pass(overclock: bool) -> void:
	total += 10 if overclock else 5

func record_document() -> void:
	total += 3
