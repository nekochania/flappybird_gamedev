extends CanvasLayer

const CONFIG_PATH = "user://settings.cfg"
@onready var overlay = $Overlay
@onready var controls = $Overlay/CenterContainer/VBoxContainer
@onready var sliders = {
	"Music": controls.get_node("MusicSlider"),
	"SFX": controls.get_node("SFXSlider")
}

func _ready() -> void:
	overlay.hide()
	load_settings()
	for bus in sliders:
		sliders[bus].value_changed.connect(set_volume.bind(bus))
	controls.get_node("BackButton").pressed.connect(close)

func open() -> void:
	load_settings()
	overlay.show()
	controls.get_node("BackButton").grab_focus()

func close() -> void:
	overlay.hide()

func is_open() -> bool:
	return overlay.visible

func _input(event: InputEvent) -> void:
	if overlay.visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()

func set_volume(value: float, bus: String) -> void:
	apply_volume(value, bus)
	save_settings()

func apply_volume(value: float, bus: String) -> void:
	var index = AudioServer.get_bus_index(bus)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, value <= 0.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, 0.0001)))

func save_settings() -> void:
	var config = ConfigFile.new()
	for bus in sliders:
		config.set_value("audio", bus, sliders[bus].value)
	config.save(CONFIG_PATH)

func load_settings() -> void:
	var config = ConfigFile.new()
	config.load(CONFIG_PATH)
	for bus in sliders:
		var value = clampf(float(config.get_value("audio", bus, 1.0)), 0.0, 1.0)
		sliders[bus].set_value_no_signal(value)
		apply_volume(value, bus)
