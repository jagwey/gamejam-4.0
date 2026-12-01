class_name SpeechBubble
extends Node2D
## World-space hand-drawn indie dialogue bubble above characters & whispers.
## Replaces any active bubble attached to the same parent so bubbles never overlap.

enum Style { WARM, SPIRIT }

const UI := preload("res://scripts/ui/ui_theme.gd")
const MAX_W := 320.0
const PAD_X := 16.0
const PAD_Y := 10.0

var _style: Style = Style.WARM
var _size := Vector2(180, 46)
var _label: Label
var _life := 0.0
var _duration := 3.0
var _base_y := 0.0
var _t := 0.0
var _closing := false


static func say(parent: Node2D, offset: Vector2, text: String,
		style: Style = Style.WARM, duration: float = 3.2) -> SpeechBubble:
	if parent == null or not is_instance_valid(parent):
		return null
	for c in parent.get_children():
		if c is SpeechBubble:
			c._dismiss_fast()
	var b := SpeechBubble.new()
	b.setup(text, style, duration)
	b.position = offset
	parent.add_child(b)
	return b


func setup(text: String, style: Style = Style.WARM, duration: float = 3.2) -> void:
	_style = style
	_duration = duration
	z_index = 18
	_label = Label.new()
	_label.text = text
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var f := UI.sans_semibold() if style == Style.WARM else UI.serif_italic()
	_label.add_theme_font_override("font", f)
	_label.add_theme_font_size_override("font_size", 20 if style == Style.WARM else 21)
	var txt_col := Color(0.18, 0.13, 0.10, 1.0) if style == Style.WARM else Color(0.92, 0.90, 0.86, 0.96)
	_label.add_theme_color_override("font_color", txt_col)

	# Measure text cleanly using Font API
	var max_line_w := MAX_W - PAD_X * 2.0
	var wrapped := f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, max_line_w, 20 if style == Style.WARM else 21)
	var bw := clampf(wrapped.x + PAD_X * 2.0, 96.0, MAX_W)
	var bh := maxf(40.0, wrapped.y + PAD_Y * 2.0)
	_size = Vector2(bw, bh)
	_label.size = Vector2(bw - PAD_X * 2.0, bh - PAD_Y * 2.0)
	_label.position = Vector2(-bw * 0.5 + PAD_X, -bh - 12.0 + PAD_Y)
	add_child(_label)


func _ready() -> void:
	_base_y = position.y
	scale = Vector2(0.75, 0.75)
	modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 1.0, 0.22)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	position.y = _base_y + sin(_t * 2.4) * 3.0
	if _closing:
		return
	_life += delta
	if _life >= _duration:
		_close()


func _close() -> void:
	if _closing:
		return
	_closing = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	tw.tween_property(self, "scale", Vector2(0.9, 0.9), 0.35)
	tw.chain().tween_callback(queue_free)


func _dismiss_fast() -> void:
	_closing = true
	queue_free()


func _draw() -> void:
	var rect := Rect2(-_size.x * 0.5, -_size.y - 12.0, _size.x, _size.y)
	var bg := Color(0.96, 0.93, 0.87, 0.97) if _style == Style.WARM else Color(0.06, 0.055, 0.09, 0.88)
	var border := Color(0.227, 0.169, 0.141, 0.95) if _style == Style.WARM else Color(0.66, 0.78, 0.91, 0.55)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2 if _style == Style.WARM else 1)
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 2)
	draw_style_box(sb, rect)

	# Small hand-drawn tail pointing down
	var tail := PackedVector2Array([
		Vector2(-7, -13),
		Vector2(7, -13),
		Vector2(0, -1),
	])
	draw_colored_polygon(tail, bg)
	draw_polyline(PackedVector2Array([Vector2(-7, -12), Vector2(0, -1), Vector2(7, -12)]), border, 2.0, true)
