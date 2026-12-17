extends RefCounted
## Отвечает за правила предметов. Монитор и документ действуют сразу, а временные
## эффекты взаимоисключающие и заканчиваются на целой границе такта.

enum Kind { NONE, OVERCLOCK, SLOW, MONITOR, DOCUMENT }

signal monitor_collected
signal document_collected
signal beat_changed(kind: Kind, beats_remaining: int)

const PICKUP_NAMES := {
	Kind.MONITOR: "Monitor", Kind.DOCUMENT: "Document",
	Kind.OVERCLOCK: "Disc", Kind.SLOW: "Globe",
}
const Patterns := preload("res://scripts/game/rhythm_patterns.gd")
@warning_ignore("integer_division")
const BEATS_PER_BAR := Patterns.STEPS_PER_BAR / Patterns.STEPS_PER_BEAT
const OVERCLOCK_BARS := 4
const SLOW_BARS := 2

var active := Kind.NONE
var _end_beat := 0

var overclock: bool:
	get:
		return active == Kind.OVERCLOCK

func collect(kind: Kind, beat_position: float) -> void:
	match kind:
		Kind.MONITOR:
			monitor_collected.emit()
		Kind.DOCUMENT:
			document_collected.emit()
		Kind.OVERCLOCK, Kind.SLOW:
			_activate(kind, beat_position)

func _activate(kind: Kind, beat_position: float) -> void:
	if kind == active:
		return
	clear()
	active = kind
	var bars := OVERCLOCK_BARS if kind == Kind.OVERCLOCK else SLOW_BARS
	# Неполный такт подбора уже входит в длительность. Округление вниз
	# привязывает окончание бонуса к началу такта.
	_end_beat = (floori(beat_position / BEATS_PER_BAR) + bars) * BEATS_PER_BAR
	beat_changed.emit(active, ceili(_end_beat - beat_position))

func advance(beat_index: int) -> void:
	if active == Kind.NONE:
		return
	if beat_index >= _end_beat:
		clear()
	else:
		beat_changed.emit(active, _end_beat - beat_index)

func clear() -> void:
	if active == Kind.NONE:
		return
	var ended := active
	active = Kind.NONE
	beat_changed.emit(ended, 0)
