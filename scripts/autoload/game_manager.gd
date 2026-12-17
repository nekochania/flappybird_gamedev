extends Node
## Сохраняет параметры выбранного трека между настройкой, игрой и повтором.
## При выходе в меню освобождает запись и карту динамики вместе.

enum State { MENU, PLAYING, PAUSED, VICTORY, DEFEAT }
signal state_changed(new_state: State)

var state: State = State.MENU
var custom_track: AudioStream
var custom_bpm := 90.0
var custom_first_beat := 0.0
var custom_dynamics: Dynamics

const Dynamics := preload("res://scripts/game/track_dynamics.gd")
const MAIN_MENU = "res://scenes/ui/main_menu.tscn"

func set_state(new_state: State) -> void:
	state = new_state
	get_tree().paused = state in [State.PAUSED, State.VICTORY, State.DEFEAT]
	state_changed.emit(state)

func start_track_game(scene_path: String, track: AudioStream, bpm: float, first_beat: float, dynamics: Dynamics = null) -> void:
	custom_track = track
	custom_bpm = bpm
	custom_first_beat = first_beat
	custom_dynamics = dynamics
	set_state(State.PLAYING)
	get_tree().change_scene_to_file(scene_path)

func pause_game() -> void:
	if state == State.PLAYING:
		set_state(State.PAUSED)

func resume_game() -> void:
	if state == State.PAUSED:
		set_state(State.PLAYING)

func restart_game() -> void:
	set_state(State.PLAYING)
	get_tree().reload_current_scene()

func return_to_menu() -> void:
	custom_track = null
	custom_dynamics = null
	set_state(State.MENU)
	get_tree().change_scene_to_file(MAIN_MENU)

func finish_game(won: bool) -> void:
	if state == State.PLAYING:
		set_state(State.VICTORY if won else State.DEFEAT)
