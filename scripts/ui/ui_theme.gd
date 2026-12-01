class_name UITheme
extends RefCounted
## Central design system ("Mürekkep & Altın Esinti") for Esinti v2.0.
## Provides Turkish-complete OFL fonts, hand-drawn muted ink palette, and custom StyleBox theme.

const INK_BG := Color(0.055, 0.051, 0.082, 0.90)
const INK_DEEP := Color(0.035, 0.031, 0.055, 0.95)
const INK_HOVER := Color(0.11, 0.10, 0.16, 0.94)
const GOLD_SOFT := Color(0.85, 0.73, 0.45, 0.45)
const GOLD_BRIGHT := Color(0.96, 0.85, 0.55, 0.95)
const TEXT_IVORY := Color(0.95, 0.91, 0.84, 1.0)
const TEXT_MUTED := Color(0.74, 0.70, 0.65, 0.85)
const ICE_BLUE := Color(0.66, 0.78, 0.91, 1.0)
const ROSE_WARM := Color(0.91, 0.76, 0.66, 1.0)
const SHADOW_INK := Color(0.227, 0.169, 0.141, 1.0)  # #3A2B24 hero_master ink

static var _cache := {}


static func _font(path: String) -> Font:
	if _cache.has(path):
		return _cache[path]
	var f: Font = null
	if ResourceLoader.exists(path):
		f = load(path) as Font
	if f == null:
		var sys := SystemFont.new()
		sys.font_names = PackedStringArray(["Georgia", "Candara", "Segoe UI"])
		f = sys
	_cache[path] = f
	return f


static func _var_font(path: String, wght: int) -> Font:
	var key := "%s#%d" % [path, wght]
	if _cache.has(key):
		return _cache[key]
	var base := _font(path)
	var fv := FontVariation.new()
	fv.base_font = base
	var ts := TextServerManager.get_primary_interface()
	if ts:
		fv.variation_opentype = {ts.name_to_tag("wght"): float(wght)}
	_cache[key] = fv
	return fv


static func serif() -> Font:
	return _var_font("res://assets/fonts/Lora-Regular.ttf", 400)


static func serif_italic() -> Font:
	return _var_font("res://assets/fonts/Lora-Italic.ttf", 400)


static func serif_bold() -> Font:
	return _var_font("res://assets/fonts/Lora-Regular.ttf", 650)


static func sans() -> Font:
	return _var_font("res://assets/fonts/Nunito-Regular.ttf", 450)


static func sans_semibold() -> Font:
	return _var_font("res://assets/fonts/Nunito-Regular.ttf", 650)


static func sans_bold() -> Font:
	return _var_font("res://assets/fonts/Nunito-Regular.ttf", 800)


static func make_ink_box(
		bg: Color = INK_BG,
		border: Color = GOLD_SOFT,
		border_w: int = 2,
		radius: int = 10,
		pad_x: int = 20,
		pad_y: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func build_theme() -> Theme:
	var t := Theme.new()
	var f_sans := sans()
	var f_semi := sans_semibold()
	t.default_font = f_sans
	t.default_font_size = 28

	# Label
	t.set_color("font_color", "Label", TEXT_IVORY)

	# PanelContainer
	t.set_stylebox("panel", "PanelContainer", make_ink_box(INK_BG, GOLD_SOFT, 2, 12, 24, 18))

	# Button
	var btn_norm := make_ink_box(Color(0.07, 0.065, 0.105, 0.78), Color(0.85, 0.73, 0.45, 0.30), 1, 8, 22, 12)
	var btn_hover := make_ink_box(INK_HOVER, GOLD_BRIGHT, 2, 8, 22, 12)
	var btn_press := make_ink_box(INK_DEEP, GOLD_BRIGHT, 2, 8, 22, 12)
	var btn_empty := StyleBoxEmpty.new()
	t.set_font("font", "Button", f_semi)
	t.set_font_size("font_size", "Button", 28)
	t.set_color("font_color", "Button", TEXT_IVORY)
	t.set_color("font_hover_color", "Button", GOLD_BRIGHT)
	t.set_color("font_focus_color", "Button", GOLD_BRIGHT)
	t.set_color("font_pressed_color", "Button", Color(1.0, 0.94, 0.75))
	t.set_color("font_disabled_color", "Button", Color(0.5, 0.48, 0.45, 0.5))
	t.set_stylebox("normal", "Button", btn_norm)
	t.set_stylebox("hover", "Button", btn_hover)
	t.set_stylebox("focus", "Button", btn_hover)
	t.set_stylebox("pressed", "Button", btn_press)
	t.set_stylebox("disabled", "Button", btn_empty)

	# ProgressBar
	var pb_bg := make_ink_box(Color(0.06, 0.055, 0.09, 0.85), Color(0.85, 0.73, 0.45, 0.35), 1, 6, 2, 2)
	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = Color(0.92, 0.76, 0.38, 0.95)
	pb_fill.set_corner_radius_all(5)
	t.set_stylebox("background", "ProgressBar", pb_bg)
	t.set_stylebox("fill", "ProgressBar", pb_fill)

	# HSlider
	var sl_bg := StyleBoxFlat.new()
	sl_bg.bg_color = Color(0.14, 0.13, 0.20, 0.9)
	sl_bg.set_corner_radius_all(4)
	sl_bg.content_margin_top = 4
	sl_bg.content_margin_bottom = 4
	var sl_fill := StyleBoxFlat.new()
	sl_fill.bg_color = Color(0.88, 0.75, 0.46, 0.95)
	sl_fill.set_corner_radius_all(4)
	t.set_stylebox("slider", "HSlider", sl_bg)
	t.set_stylebox("grabber_area", "HSlider", sl_fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", sl_fill)
	return t
