extends CanvasLayer
## Громкость шины Music одинакова для предпросмотра и самого уровня.

const CONFIG_PATH = "user://settings.cfg"
@onready var overlay = $Overlay
var _opener: Button
var _parent_controls: Control
@onready var controls = $Overlay/CenterContainer/VBoxContainer
@onready var music_slider: HSlider = controls.get_node("MusicSlider")

func _ready() -> void:
	overlay.hide()
	load_settings()
	music_slider.value_changed.connect(set_volume)
	controls.get_node("BackButton").pressed.connect(close)

func open(opener: Button, parent_controls: Control) -> void:
	_opener = opener
	_parent_controls = parent_controls
	_parent_controls.hide()
	load_settings()
	overlay.show()
	controls.get_node("BackButton").grab_focus()

func close() -> void:
	if not overlay.visible:
		return
	overlay.hide()
	if is_instance_valid(_parent_controls):
		_parent_controls.show()
	if is_instance_valid(_opener) and _opener.is_visible_in_tree():
		_opener.grab_focus()
	_opener = null
	_parent_controls = null

func is_open() -> bool:
	return overlay.visible

func _input(event: InputEvent) -> void:
	if overlay.visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()

func set_volume(value: float) -> void:
	apply_volume(value)
	var config := ConfigFile.new()
	config.set_value("audio", "Music", value)
	config.save(CONFIG_PATH)

func apply_volume(value: float) -> void:
	var index := AudioServer.get_bus_index(&"Music")
	if index < 0:
		return
	AudioServer.set_bus_mute(index, value <= 0.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, 0.0001)))

func load_settings() -> void:
	var config := ConfigFile.new()
	config.load(CONFIG_PATH)
	var value := clampf(float(config.get_value("audio", "Music", 1.0)), 0.0, 1.0)
	music_slider.set_value_no_signal(value)
	apply_volume(value)
