class_name FeatherHUD
extends Control
## Minimal diegetic top-left HUD: 4 stylized wing-feather silhouettes that softly fill
## with warm gold (redeemed) or smoky violet (passed) as each memory door is resolved.

const UI := preload("res://scripts/ui/ui_theme.gd")
const ORDER := [&"cat", &"letter", &"call", &"crash"]

var _bloom := [0.0, 0.0, 0.0, 0.0]
var _menu_btn: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	GameState.memory_resolved.connect(_on_memory_resolved)

	_menu_btn = Button.new()
	_menu_btn.text = "ESC · Menü"
	_menu_btn.anchor_left = 1.0
	_menu_btn.anchor_right = 1.0
	_menu_btn.offset_left = -196.0
	_menu_btn.offset_right = -34.0
	_menu_btn.offset_top = 28.0
	_menu_btn.offset_bottom = 70.0
	_menu_btn.focus_mode = Control.FOCUS_NONE
	_menu_btn.add_theme_font_override("font", UI.sans())
	_menu_btn.add_theme_font_size_override("font_size", 18)
	_menu_btn.modulate = Color(1, 1, 1, 0.45)
	_menu_btn.pressed.connect(func():
		var pm := get_node_or_null("/root/PauseMenu")
		if pm:
			pm.open_pause())
	add_child(_menu_btn)


func _on_memory_resolved(memory_id: StringName, _redeemed: bool) -> void:
	var idx := ORDER.find(memory_id)
	if idx != -1:
		_bloom[idx] = 1.0
	queue_redraw()


func _process(delta: float) -> void:
	var dirty := false
	for i in 4:
		if _bloom[i] > 0.0:
			_bloom[i] = maxf(0.0, _bloom[i] - delta * 1.4)
			dirty = true
	if dirty:
		queue_redraw()


func _draw() -> void:
	var base := Vector2(54, 54)
	for i in 4:
		var id: StringName = ORDER[i]
		var center := base + Vector2(i * 44.0, 0.0)
		var sc := 1.0 + sin(_bloom[i] * PI) * 0.28
		var col := Color(0.85, 0.82, 0.78, 0.22)
		var outline := Color(0.85, 0.75, 0.55, 0.28)
		if GameState.memory_results.has(id):
			var good: bool = GameState.memory_results[id]
			col = Color(0.95, 0.78, 0.34, 0.95) if good else Color(0.36, 0.23, 0.48, 0.90)
			outline = Color(1.0, 0.92, 0.65, 0.95) if good else Color(0.62, 0.45, 0.78, 0.85)
		_draw_feather(center, sc, col, outline)


func _draw_feather(center: Vector2, sc: float, fill: Color, outline: Color) -> void:
	var pts := PackedVector2Array([
		center + Vector2(-4, -18) * sc,
		center + Vector2(7, -14) * sc,
		center + Vector2(9, -1) * sc,
		center + Vector2(3, 14) * sc,
		center + Vector2(-5, 19) * sc,
		center + Vector2(-8, 6) * sc,
		center + Vector2(-7, -9) * sc,
	])
	draw_colored_polygon(pts, fill)
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, outline, 1.6, true)
	draw_line(center + Vector2(-1, -14) * sc, center + Vector2(-3, 21) * sc, outline, 1.4, true)
