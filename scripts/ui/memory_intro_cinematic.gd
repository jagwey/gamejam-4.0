class_name MemoryIntroCinematic
extends CanvasLayer
## Pre-Room 3-Frame Storybook Intro Cinematic (layer 21 — above Atmosphere curtain layer 20,
## below PauseMenu layer 25).
## Displays 3 painted storyboard illustrations per door (&"cat", &"letter", &"call", &"crash")
## with Ken Burns zoom, cross-dissolve, parchment caption ribbon, Lora italic typewriter, and skip.

signal finished

const UI := preload("res://scripts/ui/ui_theme.gd")
const TYPEWRITER_CPS := 48.0
const HOLD_SECONDS := 2.4

const STORYBOARDS := {
	&"cat": {
		"title": "I · Sekiz Yaş — Börek",
		"frames": [
			{
				"img": "res://assets/cinematics/cat_1.png",
				"caption": "Akşam kızıllığı mahalleye çökerken aklımdaki tek şey o son goldü.",
			},
			{
				"img": "res://assets/cinematics/cat_2.png",
				"caption": "Kaldırım taşının kıyısında titreyen minik Börek'in sesini duymazdan geldim.",
			},
			{
				"img": "res://assets/cinematics/cat_3.png",
				"caption": "Adımlarım sokağın sonuna karışırken geride yalnızca üşüyen bir bakış kaldı.",
			},
		],
	},
	&"letter": {
		"title": "II · On Yedi Yaş — Mektup",
		"frames": [
			{
				"img": "res://assets/cinematics/letter_1.png",
				"caption": "Yağmurlu bir teneffüste titreyen ellerle uzatılan o pembe zarf...",
			},
			{
				"img": "res://assets/cinematics/letter_2.png",
				"caption": "Sınıftakilerin gülüşünden korkup kendi cesaretsizliğimi kâğıda ödettim.",
			},
			{
				"img": "res://assets/cinematics/letter_3.png",
				"caption": "Yere saçılan parçalarla birlikte bir kalbin kapısı da usulca kapandı.",
			},
		],
	},
	&"call": {
		"title": "III · Yirmi Beş Yaş — Cevapsız Arama",
		"frames": [
			{
				"img": "res://assets/cinematics/call_1.png",
				"caption": "Kadehler tokuşurken gürültünün içinde her şeyi unutabileceğimi sanıyordum.",
			},
			{
				"img": "res://assets/cinematics/call_2.png",
				"caption": "Masanın üstünde titreyen ekranda tek bir isim yanıp sönüyordu: Annem.",
			},
			{
				"img": "res://assets/cinematics/call_3.png",
				"caption": "Kahkahalar yarım kalmasın diye o sesi kendi ellerimle susturdum.",
			},
		],
	},
	&"crash": {
		"title": "IV · Otuz Yedi Yaş — Kaza",
		"frames": [
			{
				"img": "res://assets/cinematics/crash_1.png",
				"caption": "Yağmurun dövdüğü yolda öfkemin ve hızımın ardına sığınıp gidiyordum.",
			},
			{
				"img": "res://assets/cinematics/crash_2.png",
				"caption": "Bir anlık savruluşta camlar kırıldı, zaman o ağacın altında dondu.",
			},
			{
				"img": "res://assets/cinematics/crash_3.png",
				"caption": "Ve ben... arkamda sıkışıp kalmış canı bırakıp karanlığa doğru yürüdüm.",
			},
		],
	},
}

var is_playing := false

var _root: Control
var _bg: ColorRect
var _chapter_lbl: Label
var _flourish: TextureRect
var _frame: PanelContainer
var _clip: Control
var _img_a: TextureRect
var _img_b: TextureRect
var _front: TextureRect
var _caption_panel: PanelContainer
var _caption_lbl: Label
var _hint_lbl: Label

var _tex_cache := {}
var _kb_tween: Tween
var _fade_tween: Tween
var _typing := false
var _typed := 0.0
var _last_blip := -4
var _advance_req := false
var _skip_req := false
var _grace := 0.0


func _ready() -> void:
	layer = 21
	_build_ui()
	_layout_responsive()
	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_layout_responsive):
		vp.size_changed.connect(_layout_responsive)
	visible = false


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			advance())
	add_child(_root)

	_bg = ColorRect.new()
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.color = Color(0.045, 0.032, 0.038, 1.0)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bg)

	_chapter_lbl = Label.new()
	_chapter_lbl.anchor_left = 0.5
	_chapter_lbl.anchor_right = 0.5
	_chapter_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chapter_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_chapter_lbl.add_theme_font_override("font", UI.serif_bold())
	_chapter_lbl.add_theme_font_size_override("font_size", 32)
	_chapter_lbl.add_theme_color_override("font_color", UI.GOLD_BRIGHT)
	_chapter_lbl.add_theme_constant_override("outline_size", 6)
	_chapter_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.03, 0.92))
	_chapter_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_chapter_lbl)

	_flourish = UI.make_flourish(320.0)
	_flourish.anchor_left = 0.5
	_flourish.anchor_right = 0.5
	_root.add_child(_flourish)

	_frame = PanelContainer.new()
	_frame.anchor_left = 0.5
	_frame.anchor_right = 0.5
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_theme_stylebox_override("panel", UI.make_sketch_box(18, 18))
	_root.add_child(_frame)

	_clip = Control.new()
	_clip.clip_contents = true
	_clip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.resized.connect(_sync_img_pivots)
	_frame.add_child(_clip)

	_img_a = _make_frame_tex()
	_img_b = _make_frame_tex()
	_clip.add_child(_img_a)
	_clip.add_child(_img_b)
	_front = _img_b

	_caption_panel = PanelContainer.new()
	_caption_panel.anchor_left = 0.5
	_caption_panel.anchor_right = 0.5
	_caption_panel.anchor_top = 1.0
	_caption_panel.anchor_bottom = 1.0
	_caption_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_panel.add_theme_stylebox_override("panel", UI.make_parchment_brush(48, 12))
	_root.add_child(_caption_panel)

	_caption_lbl = Label.new()
	_caption_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_caption_lbl.add_theme_font_override("font", UI.serif_italic())
	_caption_lbl.add_theme_font_size_override("font_size", 24)
	_caption_lbl.add_theme_color_override("font_color", UI.INK_TEXT)
	_caption_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_panel.add_child(_caption_lbl)

	_hint_lbl = Label.new()
	_hint_lbl.text = "[Space / Tıkla] Devam  ·  [ESC] Geç"
	_hint_lbl.anchor_left = 1.0
	_hint_lbl.anchor_right = 1.0
	_hint_lbl.anchor_top = 1.0
	_hint_lbl.anchor_bottom = 1.0
	_hint_lbl.offset_left = -420.0
	_hint_lbl.offset_top = -54.0
	_hint_lbl.offset_right = -32.0
	_hint_lbl.offset_bottom = -18.0
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_lbl.add_theme_font_override("font", UI.vt323())
	_hint_lbl.add_theme_font_size_override("font_size", 24)
	_hint_lbl.add_theme_color_override("font_color", Color(0.95, 0.87, 0.64, 0.88))
	_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hint_lbl)


func _make_frame_tex() -> TextureRect:
	var tr := TextureRect.new()
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.modulate.a = 0.0
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _sync_img_pivots() -> void:
	if _clip == null:
		return
	var p := _clip.size * 0.5
	_img_a.pivot_offset = p
	_img_b.pivot_offset = p


func _layout_responsive() -> void:
	if _frame == null:
		return
	var vp := get_viewport()
	var vp_sz := vp.get_visible_rect().size if vp else Vector2(1920.0, 1080.0)
	if vp_sz.x <= 0.0 or vp_sz.y <= 0.0:
		vp_sz = Vector2(1920.0, 1080.0)
	var vp_w := vp_sz.x
	var vp_h := vp_sz.y

	var title_w := minf(880.0, vp_w - 80.0)
	_chapter_lbl.offset_left = -title_w * 0.5
	_chapter_lbl.offset_right = title_w * 0.5
	_chapter_lbl.offset_top = vp_h * 0.036
	_chapter_lbl.offset_bottom = vp_h * 0.095
	_chapter_lbl.add_theme_font_size_override("font_size", clampi(int(vp_h * 0.030), 24, 32))

	_flourish.offset_left = -160.0
	_flourish.offset_right = 160.0
	_flourish.offset_top = vp_h * 0.092
	_flourish.offset_bottom = vp_h * 0.114

	var max_w := minf(1140.0, vp_w - 140.0)
	var max_h := minf(620.0, vp_h - 300.0)
	var img_w := minf(max_w, max_h * (16.0 / 9.0))
	var img_h := img_w * (9.0 / 16.0)
	var frame_w := img_w + 36.0
	var frame_h := img_h + 36.0
	var frame_top := vp_h * 0.132

	_frame.offset_left = -frame_w * 0.5
	_frame.offset_right = frame_w * 0.5
	_frame.offset_top = frame_top
	_frame.offset_bottom = frame_top + frame_h

	var cap_w := minf(1060.0, vp_w - 100.0)
	_caption_panel.offset_left = -cap_w * 0.5
	_caption_panel.offset_right = cap_w * 0.5
	_caption_panel.offset_top = -clampf(vp_h * 0.155, 118.0, 164.0)
	_caption_panel.offset_bottom = -clampf(vp_h * 0.068, 56.0, 74.0)
	_caption_lbl.add_theme_font_size_override("font_size", clampi(int(vp_h * 0.023), 20, 25))


func _load_tex(path: String) -> Texture2D:
	if path == "":
		return null
	if not _tex_cache.has(path):
		_tex_cache[path] = UI.tex(path)
	return _tex_cache.get(path)


func play_memory_intro(memory_id: StringName) -> void:
	if is_playing:
		return
	var board: Dictionary = STORYBOARDS.get(memory_id, {})
	var frames: Array = board.get("frames", [])
	if frames.is_empty():
		finished.emit()
		return

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	is_playing = true
	_skip_req = false
	_advance_req = false
	_typing = false
	_grace = 0.10

	_layout_responsive()
	_chapter_lbl.text = String(board.get("title", ""))
	_caption_lbl.text = ""
	_img_a.texture = null
	_img_b.texture = null
	_img_a.modulate.a = 0.0
	_img_b.modulate.a = 0.0
	_front = _img_b

	visible = true
	_root.modulate.a = 0.0
	var open_tw := create_tween()
	open_tw.tween_property(_root, "modulate:a", 1.0, 0.32).set_trans(Tween.TRANS_SINE)
	await open_tw.finished

	for i in frames.size():
		if _skip_req:
			break
		var f: Dictionary = frames[i]
		_show_frame(String(f.get("img", "")), i == 0)
		_caption_lbl.text = String(f.get("caption", ""))
		_caption_lbl.visible_characters = 0
		_typed = 0.0
		_last_blip = -3
		_typing = true
		await _wait_frame_or_skip(HOLD_SECONDS)

	is_playing = false
	_typing = false
	if _kb_tween:
		_kb_tween.kill()
	if _fade_tween:
		_fade_tween.kill()

	var close_tw := create_tween()
	close_tw.tween_property(_root, "modulate:a", 0.0, 0.30).set_trans(Tween.TRANS_SINE)
	await close_tw.finished
	visible = false
	finished.emit()


func _is_paused() -> bool:
	var pm := get_node_or_null("/root/PauseMenu")
	return pm != null and bool(pm.get("is_open"))


func _play_sfx(sfx_name: String, vol_db: float = -10.0) -> void:
	var aud := get_node_or_null("/root/Audio")
	if aud and aud.has_method("play_sfx"):
		aud.play_sfx(sfx_name, vol_db)


func _play_blip() -> void:
	var aud := get_node_or_null("/root/Audio")
	if aud and aud.has_method("play_voice_blip"):
		aud.play_voice_blip(0.95)


func _show_frame(img_path: String, is_first: bool) -> void:
	var back := _front
	_front = _img_a if _front == _img_b else _img_b
	_clip.move_child(_front, _clip.get_child_count() - 1)
	_sync_img_pivots()

	_front.texture = _load_tex(img_path)
	_front.scale = Vector2.ONE
	_front.modulate.a = 0.0

	if _kb_tween:
		_kb_tween.kill()
	_kb_tween = create_tween()
	_kb_tween.tween_property(_front, "scale", Vector2(1.045, 1.045), 5.2).set_trans(Tween.TRANS_SINE)

	if _fade_tween:
		_fade_tween.kill()
	_fade_tween = create_tween().set_parallel(true)
	_fade_tween.tween_property(_front, "modulate:a", 1.0, 0.42).set_trans(Tween.TRANS_SINE)
	if not is_first:
		_fade_tween.tween_property(back, "modulate:a", 0.0, 0.42).set_trans(Tween.TRANS_SINE)
		_play_sfx("paper_flutter", -10.0)


func advance() -> void:
	if not is_playing or _grace > 0.0:
		return
	if _typing:
		_typing = false
		_caption_lbl.visible_characters = -1
		_grace = 0.08
	else:
		_advance_req = true


func skip_all() -> void:
	if not is_playing:
		return
	_skip_req = true
	_advance_req = true
	_typing = false


func _wait_frame_or_skip(hold_seconds: float) -> void:
	_advance_req = false
	_grace = 0.10
	var hold := 0.0
	while not _advance_req and not _skip_req:
		await get_tree().process_frame
		if _is_paused():
			continue
		var dt := get_process_delta_time()
		_grace = maxf(0.0, _grace - dt)
		if _typing:
			_typed += dt * TYPEWRITER_CPS
			var cur := int(_typed)
			if cur >= _caption_lbl.get_total_character_count():
				_typing = false
				_caption_lbl.visible_characters = -1
			else:
				_caption_lbl.visible_characters = cur
				if cur - _last_blip >= 3:
					_last_blip = cur
					_play_blip()
		else:
			hold += dt
			if hold >= hold_seconds:
				break
	_advance_req = false


func _unhandled_input(event: InputEvent) -> void:
	if not is_playing or event.is_echo() or _is_paused():
		return
	if event.is_action_pressed("pause") or (event is InputEventKey and event.pressed and (event.keycode == KEY_ESCAPE or event.keycode == KEY_TAB)):
		get_viewport().set_input_as_handled()
		skip_all()
	elif event.is_action_pressed("skip_dialog") or event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		advance()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		advance()
