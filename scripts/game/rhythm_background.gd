extends Parallax2D
## Получает акценты от игры. Переход палитры длится три доли, чтобы закончиться
## до следующего такта и не зависеть от темпа выбранной песни.

@onready var wallpaper_effect: ShaderMaterial = $Wallpaper.material
@onready var _base_scroll := autoscroll.x
var _wallpaper_tween: Tween
var _dusk := false

func accent(change_palette: bool, beat_duration: float) -> void:
	if _wallpaper_tween:
		_wallpaper_tween.kill()
	_wallpaper_tween = create_tween()
	wallpaper_effect.set_shader_parameter("tracking", 0.85)
	_wallpaper_tween.tween_property(wallpaper_effect, "shader_parameter/tracking", 0.0, 0.24)
	if change_palette:
		_dusk = not _dusk
		var target := 1.0 if _dusk else 0.0
		_wallpaper_tween.parallel().tween_property(
			wallpaper_effect, "shader_parameter/dusk_mix", target, 3.0 * beat_duration
		)

func set_overclock(amount: float, world_scale: float) -> void:
	autoscroll.x = _base_scroll * world_scale
	wallpaper_effect.set_shader_parameter("overclock", amount)

func set_slow(amount: float) -> void:
	wallpaper_effect.set_shader_parameter("slow_amount", amount)
