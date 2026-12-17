extends Control
## Показывает ближайшие метки из той же карты, по которой оценивается прыжок.
## Расстояние до линии пропорционально оставшимся секундам, без отдельного таймера.

const Timeline := preload("res://scripts/game/rhythm_timeline.gd")

const PREVIEW_TIME := 2.4
const MARKER_COUNT := 3

@onready var markers: Control = $Markers
@onready var track: Control = $Track

var _timeline: Timeline

func _ready() -> void:
	set_process(false)

func start(timeline: Timeline) -> void:
	_timeline = timeline
	set_process(true)
	_update_markers()

func _process(_delta: float) -> void:
	_update_markers()

func _update_markers() -> void:
	var cues := _timeline.events.upcoming_times(_timeline.elapsed, MARKER_COUNT)
	for index in markers.get_child_count():
		var marker := markers.get_child(index) as ColorRect
		if index >= cues.size():
			marker.hide()
			continue
		var distance := (cues[index] - _timeline.elapsed) / PREVIEW_TIME
		marker.visible = distance <= 1.0
		marker.position.x = track.position.x + track.size.x * distance - marker.size.x * 0.5
