class_name UITheme
extends RefCounted
## Central Hand-Inked Design System ("Mürekkep & Altın Esinti") for Esinti v3.3.
## Replaces generic rounded dark boxes with 9-patch hand-sketched ink frames,
## tapered watercolor brush banners, calligraphic flourish dividers, and hand-drawn feather icons.

const INK_BG := Color(0.055, 0.051, 0.082, 0.90)
const INK_DEEP := Color(0.035, 0.031, 0.055, 0.95)
const INK_HOVER := Color(0.11, 0.10, 0.16, 0.94)
const GOLD_SOFT := Color(0.85, 0.73, 0.45, 0.45)
const GOLD_BRIGHT := Color(0.96, 0.85, 0.55, 0.95)
const TEXT_IVORY := Color(0.96, 0.93, 0.86, 1.0)
const TEXT_MUTED := Color(0.76, 0.72, 0.66, 0.88)
const ICE_BLUE := Color(0.66, 0.78, 0.91, 1.0)
const ROSE_WARM := Color(0.91, 0.76, 0.66, 1.0)
const SHADOW_INK := Color(0.10, 0.08, 0.12, 0.94)

const TEX_SKETCH := "res://assets/ui/sketch_frame.png"
const TEX_BRUSH := "res://assets/ui/brush_banner.png"
const TEX_FLOURISH := "res://assets/ui/flourish_line.png"
const TEX_KEY_SEAL := "res://assets/ui/key_seal.png"
const TEX_GAUGE_BG := "res://assets/ui/wind_gauge_bg.png"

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


static func tex(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path]
	var t: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_cache[path] = t
	return t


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


static func make_sketch_box(pad_x: int = 28, pad_y: int = 20, modulate_col: Color = Color.WHITE) -> StyleBox:
	var t := tex(TEX_SKETCH)
	if t == null:
		return make_ink_box(INK_DEEP, GOLD_SOFT, 2, 4, pad_x, pad_y)
	var sb := StyleBoxTexture.new()
	sb.texture = t
	sb.texture_margin_left = 34
	sb.texture_margin_right = 34
	sb.texture_margin_top = 34
	sb.texture_margin_bottom = 34
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.modulate_color = modulate_col
	return sb


static func make_brush_box(pad_x: int = 44, pad_y: int = 12, modulate_col: Color = Color.WHITE) -> StyleBox:
	var t := tex(TEX_BRUSH)
	if t == null:
		return make_ink_box(INK_BG, GOLD_SOFT, 1, 2, pad_x, pad_y)
	var sb := StyleBoxTexture.new()
	sb.texture = t
	sb.texture_margin_left = 72
	sb.texture_margin_right = 72
	sb.texture_margin_top = 18
	sb.texture_margin_bottom = 18
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.modulate_color = modulate_col
	return sb


static func make_flourish(width: float = 280.0, col: Color = Color(0.97, 0.90, 0.68, 0.90)) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex(TEX_FLOURISH)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(width, 20.0)
	tr.modulate = col
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


static func style_gauge(pb: ProgressBar, fill_col: Color = Color(0.96, 0.84, 0.48, 0.96)) -> void:
	if pb == null:
		return
	var bg_tex := tex(TEX_GAUGE_BG)
	if bg_tex:
		var bg := StyleBoxTexture.new()
		bg.texture = bg_tex
		bg.texture_margin_left = 18
		bg.texture_margin_right = 18
		bg.texture_margin_top = 6
		bg.texture_margin_bottom = 6
		bg.content_margin_left = 6
		bg.content_margin_right = 6
		bg.content_margin_top = 5
		bg.content_margin_bottom = 5
		pb.add_theme_stylebox_override("background", bg)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_col
	fill.set_corner_radius_all(2)
	pb.add_theme_stylebox_override("fill", fill)


static func make_ink_box(
		bg: Color = INK_BG,
		border: Color = GOLD_SOFT,
		border_w: int = 2,
		radius: int = 4,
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
	var f_serif := serif_bold()
	t.default_font = f_sans
	t.default_font_size = 26

	t.set_color("font_color", "Label", TEXT_IVORY)
	t.set_stylebox("panel", "PanelContainer", make_sketch_box(24, 18))

	var btn_empty := StyleBoxEmpty.new()
	var btn_hover := make_brush_box(28, 10, Color(1.0, 0.92, 0.72, 0.88))
	var btn_press := make_brush_box(28, 10, Color(0.85, 0.75, 0.55, 0.96))
	t.set_font("font", "Button", f_serif)
	t.set_font_size("font_size", "Button", 26)
	t.set_color("font_color", "Button", TEXT_IVORY)
	t.set_color("font_hover_color", "Button", GOLD_BRIGHT)
	t.set_color("font_focus_color", "Button", GOLD_BRIGHT)
	t.set_color("font_pressed_color", "Button", Color(1.0, 0.96, 0.80))
	t.set_color("font_disabled_color", "Button", Color(0.5, 0.48, 0.45, 0.5))
	t.set_stylebox("normal", "Button", btn_empty)
	t.set_stylebox("hover", "Button", btn_hover)
	t.set_stylebox("focus", "Button", btn_hover)
	t.set_stylebox("pressed", "Button", btn_press)
	t.set_stylebox("disabled", "Button", btn_empty)

	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.06, 0.05, 0.08, 0.82)
	pb_bg.set_corner_radius_all(2)
	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = Color(0.95, 0.82, 0.44, 0.96)
	pb_fill.set_corner_radius_all(2)
	t.set_stylebox("background", "ProgressBar", pb_bg)
	t.set_stylebox("fill", "ProgressBar", pb_fill)

	var sl_bg := StyleBoxFlat.new()
	sl_bg.bg_color = Color(0.14, 0.12, 0.18, 0.86)
	sl_bg.set_corner_radius_all(2)
	sl_bg.content_margin_top = 4
	sl_bg.content_margin_bottom = 4
	var sl_fill := StyleBoxFlat.new()
	sl_fill.bg_color = Color(0.92, 0.78, 0.46, 0.95)
	sl_fill.set_corner_radius_all(2)
	t.set_stylebox("slider", "HSlider", sl_bg)
	t.set_stylebox("grabber_area", "HSlider", sl_fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", sl_fill)
	return t
