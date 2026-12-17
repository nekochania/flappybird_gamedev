extends Control
## Управляет шейдером отдельного окна. Новый тактовый акцент прерывает затухание
## предыдущего, чтобы два Tween не записывали одновременно один параметр.

@onready var effect: ShaderMaterial = $ImageArea/Photo.material

var _pulse_tween: Tween

func set_filter(filter: int) -> void:
	effect.set_shader_parameter("color_mode", filter)

func play_accent() -> void:
	if _pulse_tween:
		_pulse_tween.kill()
	effect.set_shader_parameter("pulse", 0.7)
	_pulse_tween = create_tween()
	_pulse_tween.tween_property(effect, "shader_parameter/pulse", 0.0, 0.16)
