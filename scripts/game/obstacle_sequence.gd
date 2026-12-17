extends RefCounted
## Превращает проход из карты в параметры пролёта. За три доли препятствие проходит
## одно и то же расстояние при любом BPM, поэтому скорость обратно пропорциональна длине доли.

const Patterns := preload("res://scripts/game/rhythm_patterns.gd")
const Bonus := preload("res://scripts/game/rhythm_bonuses.gd")
const APPROACH_BEATS := 3.0
const END_MARGIN_SECONDS := 0.28
const BASE_SPEED := 410.0
const FILTER_COUNT := 8
const PICKUPS := [Bonus.Kind.OVERCLOCK, Bonus.Kind.SLOW, Bonus.Kind.MONITOR, Bonus.Kind.DOCUMENT]
const SIDES := {Bonus.Kind.OVERCLOCK: -1, Bonus.Kind.SLOW: 1, Bonus.Kind.MONITOR: -1, Bonus.Kind.DOCUMENT: 0}

class Spawn:
	var passage: Patterns.Passage
	var pickup := Bonus.Kind.NONE
	var side := 0
	var speed: float
	var crossing_time: float
	var gap_offset := 0.0
	var photo_index: int
	var photo_shift: int
	var upper_filter: int
	var lower_filter: int

var _paint_offset: float
var _pickup_index := 0
var _art := RandomNumberGenerator.new()
var _travel_seconds: float
var _speed: float

func _init(beat_seconds: float, seed_value: int, paint_offset: float) -> void:
	_paint_offset = paint_offset
	_travel_seconds = APPROACH_BEATS * beat_seconds
	_speed = BASE_SPEED * Patterns.BASE_BEAT_SECONDS / beat_seconds
	if seed_value == 0:
		_art.randomize()
	else:
		_art.seed = seed_value

# Вращаем очередь предметов только для появившихся окон. Предпросмотр карты
# и пустые такты не должны менять следующий бонус.
func next(passage: Patterns.Passage, bar_time: float, duration: float) -> Spawn:
	if passage == Patterns.Passage.RECOVERY or bar_time + _travel_seconds + END_MARGIN_SECONDS > duration:
		return null
	var spec := Spawn.new()
	spec.passage = passage
	spec.speed = _speed
	spec.crossing_time = bar_time + _travel_seconds
	if passage == Patterns.Passage.PAINT:
		spec.gap_offset = _paint_offset
	elif passage == Patterns.Passage.PANELS:
		spec.gap_offset = 84.0
	if passage == Patterns.Passage.WINDOW:
		spec.pickup = PICKUPS[_pickup_index]
		spec.side = SIDES[spec.pickup]
		_pickup_index = (_pickup_index + 1) % PICKUPS.size()
	spec.photo_index = _art.randi()
	spec.photo_shift = _art.randi()
	spec.upper_filter = _art.randi_range(0, FILTER_COUNT - 1)
	spec.lower_filter = _art.randi_range(0, FILTER_COUNT - 1)
	return spec
