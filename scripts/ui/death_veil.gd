class_name DeathVeil
extends CanvasLayer
## v3.6: "Araf seni geri çekti…" — ink creeps in from the screen edges, the line fades in,
## then the ink drains away after main_3d has moved the spirit back to its checkpoint.
## Never a game over: purely a short (~3 s) breath before respawn.

const UI := preload("res://scripts/ui/ui_theme.gd")
const LINE := "Araf seni geri çekti…"
const INK_SHADER := """
shader_type canvas_item;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 ink : source_color = vec4(0.047, 0.031, 0.035, 1.0);
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 c = UV - vec2(0.5);
	c.x *= 1.78;
	float d = length(c);
	float n = noise(UV * 6.0) * 0.5 + noise(UV * 15.0) * 0.25 + noise(UV * 37.0) * 0.12;
	float edge = 1.0 - d * 1.25 + n * 0.35;
	float thr = -0.4 + progress * 1.95;
	float a = 1.0 - smoothstep(thr - 0.05, thr + 0.05, edge);
	// feathered ink bleed just inside the front
	float bleed = (1.0 - smoothstep(thr - 0.22, thr + 0.02, edge)) * 0.35;
	COLOR = vec4(ink.rgb, clamp(max(a, bleed) * ink.a, 0.0, 1.0));
}
"""

var is_playing := false
var _rect: ColorRect
var _mat: ShaderMaterial
var _label: Label


func _ready() -> void:
	layer = 22
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = INK_SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat.set_shader_parameter("progress", 0.0)
	_rect.material = _mat
	add_child(_rect)

	_label = Label.new()
	_label.text = LINE
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_override("font", UI.serif_italic())
	_label.add_theme_font_size_override("font_size", 52)
	_label.add_theme_color_override("font_color", Color(0.95, 0.88, 0.72, 1.0))
	_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.6))
	_label.add_theme_constant_override("shadow_offset_x", 0)
	_label.add_theme_constant_override("shadow_offset_y", 3)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.modulate.a = 0.0
	add_child(_label)
	visible = false


func set_progress(v: float) -> void:
	_mat.set_shader_parameter("progress", clampf(v, 0.0, 1.0))


func get_text() -> String:
	return _label.text


func ink_in(duration: float = 1.1) -> void:
	is_playing = true
	visible = true
	set_progress(0.0)
	_label.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_method(set_progress, 0.0, 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(_label, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE)
	await tw.finished


func ink_out(duration: float = 0.9) -> void:
	var tw := create_tween()
	tw.tween_property(_label, "modulate:a", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	tw.tween_method(set_progress, 1.0, 0.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw.finished
	visible = false
	is_playing = false
