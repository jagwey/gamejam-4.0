extends CanvasLayer
## Global atmospheric layer (autoload "Atmosphere", layer 20):
## - Applies the unified UITheme to the SceneTree root on startup
## - Renders subtle vignette + film grain shader across the game
## - Provides warm dark espresso ink fade_out / fade_in / mood shifts for doors, echoes and prologues

const SHADER := preload("res://assets/shaders/vignette_grain.gdshader")
const UI := preload("res://scripts/ui/ui_theme.gd")
const ESPRESSO_CURTAIN := Color(0.055, 0.038, 0.042, 1.0)

var _fx_rect: ColorRect
var _mat: ShaderMaterial
var _curtain: ColorRect
var _mood_tween: Tween
var _fade_tween: Tween
var _cur_tint: Color = Color(1.0, 0.98, 0.95, 1.0)
var _cur_vignette: float = 0.42


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.theme = UI.build_theme()

	_fx_rect = ColorRect.new()
	_fx_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("mood_tint", _cur_tint)
	_mat.set_shader_parameter("vignette_strength", _cur_vignette)
	_fx_rect.material = _mat
	add_child(_fx_rect)

	_curtain = ColorRect.new()
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain.color = Color(ESPRESSO_CURTAIN.r, ESPRESSO_CURTAIN.g, ESPRESSO_CURTAIN.b, 0.0)
	add_child(_curtain)


func set_mood(tint: Color, vignette_strength: float = 0.42, duration: float = 1.0) -> void:
	if _mat == null:
		return
	if _mood_tween:
		_mood_tween.kill()
	var start_tint: Color = _cur_tint
	var start_vig: float = _cur_vignette
	_mood_tween = create_tween().set_parallel(true)
	_mood_tween.tween_method(func(c: Color):
		_cur_tint = c
		_mat.set_shader_parameter("mood_tint", c),
		start_tint, tint, maxf(0.05, duration))
	_mood_tween.tween_method(func(v: float):
		_cur_vignette = v
		_mat.set_shader_parameter("vignette_strength", v),
		start_vig, vignette_strength, maxf(0.05, duration))


func reset_mood(duration: float = 1.0) -> void:
	set_mood(Color(1.0, 0.98, 0.95, 1.0), 0.42, duration)


func set_pulse(amount: float, color: Color = Color(0.9, 0.35, 0.25, 1.0)) -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter("pulse_amount", clampf(amount, 0.0, 0.6))
	_mat.set_shader_parameter("pulse_color", color)


func fade_out(duration: float = 0.6, color: Color = ESPRESSO_CURTAIN) -> void:
	if _fade_tween:
		_fade_tween.kill()
	_curtain.color = Color(color.r, color.g, color.b, _curtain.color.a)
	_fade_tween = create_tween()
	_fade_tween.tween_property(_curtain, "color:a", 1.0, maxf(0.04, duration)).set_trans(Tween.TRANS_SINE)
	await _fade_tween.finished


func fade_in(duration: float = 0.7) -> void:
	if _fade_tween:
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_curtain, "color:a", 0.0, maxf(0.04, duration)).set_trans(Tween.TRANS_SINE)
	await _fade_tween.finished
