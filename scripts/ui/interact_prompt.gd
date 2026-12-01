class_name InteractPrompt
extends Node2D
## Floating diegetic "[E] Action" ink pill over doors, echoes, and room hotspots.

const UI := preload("res://scripts/ui/ui_theme.gd")

var _label: Label
var _key_lbl: Label
var _text := "İncele"
var _active := false
var _t := 0.0
var _w := 170.0


func _init(prompt_text: String = "İncele") -> void:
	_text = prompt_text


func _ready() -> void:
	z_index = 16
	modulate.a = 0.0
	visible = false

	_key_lbl = Label.new()
	_key_lbl.text = "E"
	_key_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_key_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_key_lbl.add_theme_font_override("font", UI.sans_bold())
	_key_lbl.add_theme_font_size_override("font_size", 18)
	_key_lbl.add_theme_color_override("font_color", Color(0.06, 0.05, 0.08))
	_key_lbl.size = Vector2(28, 28)

	_label = Label.new()
	_label.text = _text
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_override("font", UI.sans_semibold())
	_label.add_theme_font_size_override("font_size", 20)
	_label.add_theme_color_override("font_color", UI.TEXT_IVORY)

	_recalc()
	add_child(_key_lbl)
	add_child(_label)


func set_text(prompt_text: String) -> void:
	_text = prompt_text
	if _label:
		_label.text = prompt_text
		_recalc()
		queue_redraw()


func _recalc() -> void:
	var f := UI.sans_semibold()
	var tw := f.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	_w = maxf(130.0, tw + 68.0)
	_key_lbl.position = Vector2(-_w * 0.5 + 12.0, -14.0)
	_label.position = Vector2(-_w * 0.5 + 48.0, -15.0)
	_label.size = Vector2(_w - 58.0, 30.0)


func set_active(on: bool) -> void:
	if _active == on:
		return
	_active = on
	if on:
		visible = true
		var tw := create_tween().set_parallel(true)
		tw.tween_property(self, "modulate:a", 1.0, 0.22)
		tw.tween_property(self, "scale", Vector2.ONE, 0.22).from(Vector2(0.88, 0.88)).set_trans(Tween.TRANS_BACK)
	else:
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.18)
		tw.tween_callback(func():
			if not _active:
				visible = false)


func _process(delta: float) -> void:
	if visible:
		_t += delta
		_label.position.y = -15.0 + sin(_t * 3.0) * 1.5
		_key_lbl.position.y = -14.0 + sin(_t * 3.0) * 1.5
		queue_redraw()


func _draw() -> void:
	var y_bob := sin(_t * 3.0) * 1.5
	var pill := Rect2(-_w * 0.5, -21.0 + y_bob, _w, 42.0)
	var sb := UI.make_ink_box(Color(0.055, 0.05, 0.085, 0.90), Color(0.92, 0.78, 0.48, 0.65), 1, 20, 0, 0)
	draw_style_box(sb, pill)

	var badge := Rect2(-_w * 0.5 + 12.0, -14.0 + y_bob, 28.0, 28.0)
	var b_sb := StyleBoxFlat.new()
	b_sb.bg_color = Color(0.95, 0.83, 0.52, 0.95)
	b_sb.set_corner_radius_all(6)
	draw_style_box(b_sb, badge)
