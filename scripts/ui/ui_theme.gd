class_name UITheme
extends RefCounted
## Central Hand-Inked & Parchment Design System ("Parşömen & #4A3F3B Mürekkep") for Esinti.
## Provides warm parchment frames, brush ribbons, key seals, dark sketch fallbacks for cinematics,
## and typography helpers (VT323, Lora Serif, RubikGlitch, Nunito Sans).

# Dark ink / atmospheric cinema palette (kept for dark cinematics & backward compatibility)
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

# Warm parchment & espresso ink palette
const INK_TEXT := Color(0.290, 0.247, 0.231, 1.0)
const INK_MUTED := Color(0.42, 0.36, 0.33, 0.90)
const INK_DEEP_LINE := Color(0.141, 0.094, 0.086, 1.0)
const PARCHMENT_BG := Color(0.949, 0.914, 0.847, 0.97)
const GOLD_INK := Color(0.620, 0.443, 0.141, 1.0)
const TRAUMA_CRIMSON := Color(0.45, 0.12, 0.15, 1.0)

# Texture asset paths
const TEX_SKETCH := "res://assets/ui/sketch_frame.png"
const TEX_BRUSH := "res://assets/ui/brush_banner.png"
const TEX_FLOURISH := "res://assets/ui/flourish_line.png"
const TEX_KEY_SEAL := "res://assets/ui/key_seal.png"
const TEX_GAUGE_BG := "res://assets/ui/wind_gauge_bg.png"

const TEX_PARCHMENT := "res://assets/ui/parchment_frame.png"
const TEX_PARCHMENT_BRUSH := "res://assets/ui/parchment_brush.png"
const TEX_PARCHMENT_SEAL := "res://assets/ui/parchment_seal.png"

static var _cache := {}


static func _font(path: String) -> Font:
	if _cache.has(path):
		return _cache[path]
	var f: Font = null
	if ResourceLoader.exists(path):
		f = load(path) as Font
	if f == null:
		var abs_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			var ff := FontFile.new()
			if ff.load_dynamic_font(abs_path) == OK:
				f = ff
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
	if path == "":
		return null
	if _cache.has(path):
		return _cache[path]
	var t: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	if t == null:
		var abs_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				t = ImageTexture.create_from_image(img)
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


static func vt323() -> Font:
	var path := "res://assets/fonts/VT323-Regular.ttf"
	if ResourceLoader.exists(path) or FileAccess.file_exists(ProjectSettings.globalize_path(path)):
		return _font(path)
	return serif()


static func glitch() -> Font:
	var path := "res://assets/fonts/RubikGlitch-Regular.ttf"
	if ResourceLoader.exists(path) or FileAccess.file_exists(ProjectSettings.globalize_path(path)):
		return _font(path)
	return serif_bold()


static func make_parchment_box(pad_x: int = 34, pad_y: int = 24, modulate_col: Color = Color.WHITE) -> StyleBox:
	var t := tex(TEX_PARCHMENT)
	if t == null:
		return make_ink_box(PARCHMENT_BG, INK_DEEP_LINE, 3, 4, pad_x, pad_y)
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


static func make_parchment_brush(pad_x: int = 46, pad_y: int = 10, modulate_col: Color = Color.WHITE) -> StyleBox:
	var t := tex(TEX_PARCHMENT_BRUSH)
	if t == null:
		return make_ink_box(PARCHMENT_BG, INK_DEEP_LINE, 2, 3, pad_x, pad_y)
	var sb := StyleBoxTexture.new()
	sb.texture = t
	sb.texture_margin_left = 72
	sb.texture_margin_right = 72
	sb.texture_margin_top = 14
	sb.texture_margin_bottom = 14
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.modulate_color = modulate_col
	return sb


static func make_parchment_hover(pad_x: int = 24, pad_y: int = 8) -> StyleBox:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.88, 0.76, 0.46, 0.36)
	sb.border_color = INK_DEEP_LINE
	sb.border_width_left = 3
	sb.border_width_bottom = 2
	sb.border_width_top = 0
	sb.border_width_right = 0
	sb.set_corner_radius_all(3)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func make_wash_pill(pad_x: int = 18, pad_y: int = 7, bg_alpha: float = 0.86) -> StyleBox:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.949, 0.914, 0.847, bg_alpha)
	sb.border_color = Color(INK_TEXT.r, INK_TEXT.g, INK_TEXT.b, 0.35)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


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
	var f_vt := vt323()
	t.default_font = f_sans
	t.default_font_size = 26

	t.set_color("font_color", "Label", INK_TEXT)
	t.set_stylebox("panel", "PanelContainer", make_parchment_box(24, 18))

	var btn_empty := StyleBoxEmpty.new()
	var btn_hover := make_parchment_hover(24, 8)
	var btn_press := make_parchment_hover(24, 8)
	t.set_font("font", "Button", f_vt)
	t.set_font_size("font_size", "Button", 28)
	t.set_color("font_color", "Button", INK_TEXT)
	t.set_color("font_hover_color", "Button", INK_DEEP_LINE)
	t.set_color("font_focus_color", "Button", INK_DEEP_LINE)
	t.set_color("font_pressed_color", "Button", INK_DEEP_LINE)
	t.set_color("font_disabled_color", "Button", INK_MUTED)
	t.set_stylebox("normal", "Button", btn_empty)
	t.set_stylebox("hover", "Button", btn_hover)
	t.set_stylebox("focus", "Button", btn_hover)
	t.set_stylebox("pressed", "Button", btn_press)
	t.set_stylebox("disabled", "Button", btn_empty)

	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.290, 0.247, 0.231, 0.18)
	pb_bg.set_corner_radius_all(2)
	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = GOLD_INK
	pb_fill.set_corner_radius_all(2)
	t.set_stylebox("background", "ProgressBar", pb_bg)
	t.set_stylebox("fill", "ProgressBar", pb_fill)

	var sl_bg := StyleBoxFlat.new()
	sl_bg.bg_color = Color(0.290, 0.247, 0.231, 0.24)
	sl_bg.set_corner_radius_all(2)
	sl_bg.content_margin_top = 4
	sl_bg.content_margin_bottom = 4
	var sl_fill := StyleBoxFlat.new()
	sl_fill.bg_color = GOLD_INK
	sl_fill.set_corner_radius_all(2)
	t.set_stylebox("slider", "HSlider", sl_bg)
	t.set_stylebox("grabber_area", "HSlider", sl_fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", sl_fill)
	return t
