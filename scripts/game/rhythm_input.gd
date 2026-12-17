extends RefCounted
## Оценивает только реальные нажатия. Окна точности заданы в секундах, поэтому
## при ускорении музыки допуск на реакцию игрока остаётся прежним.

enum Grade { MISS, HIT, PERFECT }

const Events := preload("res://scripts/game/rhythm_events.gd")
const HIT_WINDOW := 0.095
const PERFECT_WINDOW := 0.045

var combo := 0
var best_combo := 0
var attempts := 0
var hits := 0
var perfect_streak := 0
# Метка ноль запускает музыку и исключена из статистики. При промахе
# сбрасываем серию, но уже засчитанные метки остаются закрытыми.
var _last_hit_cue := 0

func judge(events: Events, seconds: float) -> Grade:
	attempts += 1
	var cue := events.nearest(seconds, HIT_WINDOW)
	if not cue or cue.id <= _last_hit_cue:
		combo = 0
		perfect_streak = 0
		return Grade.MISS

	var consecutive := cue.id == _last_hit_cue + 1
	_last_hit_cue = cue.id
	hits += 1
	combo = combo + 1 if consecutive else 1
	best_combo = maxi(best_combo, combo)
	if absf(seconds - cue.time) <= PERFECT_WINDOW:
		perfect_streak = perfect_streak + 1 if consecutive else 1
		return Grade.PERFECT
	perfect_streak = 0
	return Grade.HIT
