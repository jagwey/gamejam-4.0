class_name Ending3D
extends Node
## Final threshold choreography in Esinti 3D + full-screen ending presentations:
##   heaven (yellow > black): 3D updraft & wings ascent -> ending_heaven.png
##   void   (yellow == black): quiet dimness              -> hero_one_wing.png
##   hell   (black > yellow): 3D burning descent         -> 6-frame animated burning character
## Followed by 10s #000000 mirror epilogue ("Onun bir adı yoktu.") -> Real Team Credits -> [R] / [M].

signal finished(kind: StringName)

const UI := preload("res://scripts/ui/ui_theme.gd")
const CreditsScript := preload("res://scripts/ui/credits.gd")
const MUSIC := {&"heaven": "heaven_rise", &"hell": "hell_drag", &"void": "emptiness"}
const ART_PATHS := {
	&"heaven": "res://assets/art/ending_heaven.png",
	&"hell": "res://assets/art/ending_hell.png",
	&"void": "res://assets/art/hero_spirit_sad.png",
}
const HEADLINES := {
	&"heaven": "ESİNTİ",
	&"hell": "KÜL",
	&"void": "ARAF",
}
const HELL_BURN_STRIP := "res://assets/art/hero_hell_burn_strip.png"
const HELL_BURN_FRAMES := 6
const HELL_BURN_FPS := 5.2
const QUOTES := {
	&"heaven": "Önemli olan günahlarınız değil, o günahlarınızdan vazgeçip doğru yolu bulmaktır.",
	&"hell": "Vazgeçmediğin her günah, seni aşağı çeken bir düğüm oldu.",
	&"void": "Ne yükselecek kadar hafif, ne düşecek kadar ağır...",
}
const EPILOGUE_TEXT := "Onun bir adı yoktu."
## v3.6: second card, same typography + fade, right after the first one.
const EPILOGUE_TEXT_2 := "Çünkü o, hepimizin içindeki iyiyi ve kötüyü simgeliyordu."
const EPILOGUE_CARDS := [EPILOGUE_TEXT, EPILOGUE_TEXT_2]
var epilogue_cards_shown: PackedStringArray = []
var epilogue_line := ""
const RESTART_TEXT := "[R] Yeniden Başla   ·   [M] Ana Menü"

var kind: StringName = &""
var is_playing := false
var can_restart := false
var epilogue_seconds := 10.0
var epilogue_shown := false
var credits_enabled := true

var _layer: CanvasLayer
var _curtain: ColorRect
var _hell_glow: TextureRect
var _hell_embers: Control
var _art_rect: TextureRect
var _headline: Label
var _quote: Label
var _restart: Label
var _epilogue_layer: CanvasLayer
var _epilogue_bg: ColorRect

## v3.6.2 staged endings (2D, team art): heaven = white flash -> wings open ->
## yellow orbs become the esinti -> heaven; hell = black wisps merge into a rope
## that reaches up and drags the soul down. The flags are read by smoke/capture.
const WingArt := preload("res://scripts/ui/wing_art.gd")
const HERO_ART := "res://assets/art/hero_spirit_cut.png"
const HERO_SAD_ART := "res://assets/art/hero_spirit_sad.png"
const HEAVEN_ART := "res://assets/art/ending_heaven_cut.png"	# cut whole from assets/style/heaven_master.jpg
const HEAVEN_BG := Color(0.137, 0.137, 0.137)	# the drawing's own dark grey (35,35,35)
const HEAVEN_CENTER := Vector2(960, 610)
const HEAVEN_H := 600.0
const GLOW_TEX := "res://assets/fx/glow_soft.png"
const ORB_TEX := "res://assets/fx/wisp_yellow.png"
const BLACK_WISP_TEX := "res://assets/fx/wisp_black.png"
const EMBER_TEX := "res://assets/fx/ink_ember.png"
const SIL_GLOW_SHADER := """
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float lum = max(c.r, max(c.g, c.b));
	float body = smoothstep(0.42, 0.78, lum);
	COLOR = vec4(c.rgb, c.a * body);
}
"""
var heaven_flash_done := false
var heaven_wings_open := false
var heaven_orbs_rose := false
var hell_wisps_merged := false
var hell_rope_pulled := false
var mirror_sheen_active := false
## "team" when res://assets/art/wings_open.png is used, else "game" (in-game wing strip)
var wing_source := ""
var stage_phase := ""

var _stage: Control
var _stage_bg: TextureRect
var _stage_glow: TextureRect
var _stage_hero: TextureRect
var _stage_wings: TextureRect
var _stage_fx: Control
var _hero_pulse: TextureRect
var _rope_grow := 0.0
var _rope_taut := 0.0
var _rope_merge := 0.0
var _rope_hook := 0.0
var _rope_vib := 0.0
var _chain_wrap := 0.0
var _chain_heat := 0.0
var _stage_shake := 0.0
var _beams: Array = []
var _front_chains: Array = []
var _sky_light := 0.0
var _ray_amt := 0.0
var _orb_amt := 0.0
var _rays: Array = []
var _orbs: Array = []
var _fogs: Array = []
var _redraw: Array = []
var _bokeh_disc: Texture2D
var _bokeh_soft: Texture2D
var _sheen: Control
var _sheen_x := -0.3

var _hell_tex: Texture2D
var _hell_atlas: AtlasTexture
var _hell_anim_active := false
var _hell_t := 0.0
var _hell_3d_node: Node3D
var _hell_3d_spr: Sprite3D
var _ember_seeds: Array = []


func _ready() -> void:
	for i in 28:
		_ember_seeds.append({
			"x": randf(),
			"phase": randf(),
			"speed": randf_range(0.16, 0.38),
			"rad": randf_range(2.6, 5.4),
			"sway": randf_range(16.0, 42.0),
		})
	_build_ui()


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 14
	add_child(_layer)

	_curtain = ColorRect.new()
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain.color = Color(0.02, 0.02, 0.04, 0.0)
	_layer.add_child(_curtain)

	_hell_glow = TextureRect.new()
	_hell_glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hell_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hell_glow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hell_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/fx/glow_soft.png"):
		_hell_glow.texture = load("res://assets/fx/glow_soft.png") as Texture2D
	_hell_glow.modulate = Color(1.0, 0.36, 0.08, 0.0)
	_hell_glow.visible = false
	_layer.add_child(_hell_glow)

	_hell_embers = Control.new()
	_hell_embers.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hell_embers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hell_embers.visible = false
	_hell_embers.draw.connect(_draw_hell_embers)
	_layer.add_child(_hell_embers)

	_art_rect = TextureRect.new()
	_art_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art_rect.pivot_offset = Vector2(960, 540)
	_art_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art_rect.modulate = Color(1, 1, 1, 0)
	_layer.add_child(_art_rect)

	_headline = Label.new()
	_headline.anchor_left = 0.5
	_headline.anchor_right = 0.5
	_headline.offset_left = -460.0
	_headline.offset_right = 460.0
	_headline.offset_top = 24.0
	_headline.offset_bottom = 86.0
	_headline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_headline.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_headline.add_theme_font_override("font", UI.serif_bold())
	_headline.add_theme_font_size_override("font_size", 42)
	_headline.add_theme_constant_override("outline_size", 10)
	_headline.add_theme_color_override("font_outline_color", Color(0.141, 0.094, 0.086, 0.94))
	_headline.modulate = Color(1, 1, 1, 0)
	_headline.visible = false
	_layer.add_child(_headline)

	_quote = Label.new()
	_quote.anchor_left = 0.5
	_quote.anchor_right = 0.5
	_quote.offset_left = -680.0
	_quote.offset_right = 680.0
	_quote.offset_top = 84.0
	_quote.offset_bottom = 204.0
	_quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quote.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quote.add_theme_font_override("font", UI.serif_italic())
	_quote.add_theme_font_size_override("font_size", 38)
	_quote.add_theme_constant_override("outline_size", 10)
	_quote.add_theme_color_override("font_outline_color", Color(0.141, 0.094, 0.086, 0.90))
	_quote.modulate = Color(1, 1, 1, 0)
	_quote.visible = false
	_layer.add_child(_quote)

	_restart = Label.new()
	_restart.anchor_left = 0.5
	_restart.anchor_right = 0.5
	_restart.anchor_top = 1.0
	_restart.anchor_bottom = 1.0
	_restart.offset_left = -460.0
	_restart.offset_right = 460.0
	_restart.offset_top = -96.0
	_restart.offset_bottom = -38.0
	_restart.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_restart.text = RESTART_TEXT
	_restart.add_theme_font_override("font", UI.vt323())
	_restart.add_theme_font_size_override("font_size", 30)
	_restart.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	_restart.add_theme_constant_override("outline_size", 8)
	_restart.add_theme_color_override("font_outline_color", Color(0.141, 0.094, 0.086, 0.94))
	_restart.modulate = Color(1, 1, 1, 0)
	_restart.visible = false
	_layer.add_child(_restart)


func _process(delta: float) -> void:
	_hell_t += delta
	if _stage and is_instance_valid(_stage) and _stage_shake > 0.01:
		_stage.position = Vector2(
			sin(_hell_t * 68.0) * _stage_shake + cos(_hell_t * 113.0) * _stage_shake * 0.45,
			cos(_hell_t * 79.0) * _stage_shake * 0.85 + sin(_hell_t * 97.0) * _stage_shake * 0.35)
		_stage.rotation = sin(_hell_t * 53.0) * deg_to_rad(_stage_shake * 0.08)
	elif _stage and is_instance_valid(_stage) and kind == &"hell":
		_stage.position = _stage.position.lerp(Vector2.ZERO, delta * 14.0)
		_stage.rotation = lerpf(_stage.rotation, 0.0, delta * 14.0)
	if _stage_fx and is_instance_valid(_stage_fx):
		_stage_fx.queue_redraw()
	for c in _redraw:
		if is_instance_valid(c):
			c.queue_redraw()
	if not _fogs.is_empty():
		_update_fogs()
	if _sheen and is_instance_valid(_sheen):
		_sheen.queue_redraw()
	if _hell_3d_spr and is_instance_valid(_hell_3d_spr) and _hell_3d_spr.hframes > 1:
		_hell_3d_spr.frame = int(_hell_t * 5.5) % _hell_3d_spr.hframes

	if _hell_anim_active and _hell_atlas and _hell_tex:
		var f_idx := int(_hell_t * HELL_BURN_FPS) % HELL_BURN_FRAMES
		var fw := float(_hell_tex.get_width()) / float(HELL_BURN_FRAMES)
		var fh := float(_hell_tex.get_height())
		_hell_atlas.region = Rect2(fw * float(f_idx), 0.0, fw, fh)
		if _hell_glow and _hell_glow.visible:
			_hell_glow.modulate.a = 0.42 + 0.12 * sin(_hell_t * 6.5)
		if _hell_embers and _hell_embers.visible:
			_hell_embers.queue_redraw()


func _draw_hell_embers() -> void:
	if _hell_embers == null:
		return
	var sz := _hell_embers.size
	for s in _ember_seeds:
		var prog := fmod(float(s["phase"]) + _hell_t * float(s["speed"]), 1.0)
		var px := sz.x * float(s["x"]) + sin(_hell_t * 2.2 + float(s["phase"]) * 12.0) * float(s["sway"])
		var py := sz.y * (1.05 - prog * 1.15)
		var alpha := sin(prog * PI) * 0.86
		if alpha <= 0.02:
			continue
		var r := float(s["rad"]) * 2.1
		var ang := sin(_hell_t * 2.8 + float(s["phase"]) * 10.0) * 0.55
		var ca := cos(ang)
		var sa := sin(ang)

		var petal_local := [
			Vector2(0.0, -r * 1.35),
			Vector2(r * 0.58, -r * 0.25),
			Vector2(r * 0.44, r * 0.72),
			Vector2(0.0, r * 1.20),
			Vector2(-r * 0.44, r * 0.72),
			Vector2(-r * 0.58, -r * 0.25),
		]
		var petal_pts := PackedVector2Array()
		for lp in petal_local:
			petal_pts.append(Vector2(px + lp.x * ca - lp.y * sa, py + lp.x * sa + lp.y * ca))

		var inner_local := [
			Vector2(0.0, -r * 0.72),
			Vector2(r * 0.28, 0.0),
			Vector2(0.0, r * 0.75),
			Vector2(-r * 0.28, 0.0),
		]
		var inner_pts := PackedVector2Array()
		for lp in inner_local:
			inner_pts.append(Vector2(px + lp.x * ca - lp.y * sa, py + lp.x * sa + lp.y * ca))

		_hell_embers.draw_colored_polygon(petal_pts, Color(0.95, 0.52, 0.18, alpha))
		_hell_embers.draw_colored_polygon(inner_pts, Color(1.0, 0.85, 0.42, alpha * 0.92))
		var outline_pts := petal_pts.duplicate()
		outline_pts.append(petal_pts[0])
		_hell_embers.draw_polyline(outline_pts, Color(0.141, 0.094, 0.086, alpha * 0.95), 2.0, true)


func quote_text() -> String:
	return _quote.text


func restart_visible() -> bool:
	return can_restart and _restart.visible


func play(player: Player3D, forced_kind: StringName = &"") -> void:
	if is_playing:
		return
	is_playing = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	kind = forced_kind if forced_kind != &"" else GameState.get_ending()
	print("ENDING3D: %s (yellow=%d black=%d)" % [kind, GameState.yellow_count, GameState.black_count])

	get_tree().call_group("ghost_spawner", "clear_all")
	if player:
		player.lock()
		player.camera_override = true

	Audio.set_tension(0.0, 0.3)
	Audio.set_music_duck(false, 0.2)
	Audio.set_music_muffled(false, 0.35)
	Audio.play_music(MUSIC.get(kind, "emptiness"), 0.9, kind == &"void")

	match kind:
		&"heaven":
			await _choreo_heaven(player)
			_headline.add_theme_font_override("font", UI.serif_bold())
			_headline.add_theme_font_size_override("font_size", 42)
			_headline.add_theme_color_override("font_color", Color(1.0, 0.93, 0.66))
			_quote.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
		&"hell":
			await _choreo_hell(player)
			_headline.add_theme_font_override("font", UI.glitch())
			_headline.add_theme_font_size_override("font_size", 52)
			_headline.add_theme_color_override("font_color", Color(0.98, 0.56, 0.42))
			_quote.add_theme_color_override("font_color", Color(0.98, 0.84, 0.74))
		_:
			await _choreo_void(player)
			_headline.add_theme_font_override("font", UI.serif_bold())
			_headline.add_theme_font_size_override("font_size", 42)
			_headline.add_theme_color_override("font_color", Color(0.93, 0.91, 0.87))
			_quote.add_theme_color_override("font_color", Color(0.93, 0.92, 0.90))

	await _reveal_ending_art(kind)
	if _hell_3d_node and is_instance_valid(_hell_3d_node):
		_hell_3d_node.queue_free()
		_hell_3d_node = null
		_hell_3d_spr = null

	_headline.text = HEADLINES.get(kind, HEADLINES[&"void"])
	_headline.visible = true
	_quote.text = QUOTES.get(kind, QUOTES[&"void"])
	_quote.visible = true
	var tq := create_tween().set_parallel(true)
	tq.tween_property(_headline, "modulate:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	tq.tween_property(_quote, "modulate:a", 1.0, 1.4).set_trans(Tween.TRANS_SINE)
	await tq.finished
	await get_tree().create_timer(3.0 if kind == &"hell" else 2.4).timeout

	await _play_epilogue()
	if credits_enabled:
		var credits: CanvasLayer = CreditsScript.new()
		credits.start_black = true
		add_child(credits)
		_headline.modulate.a = 0.0
		_quote.modulate.a = 0.0
		_clear_epilogue()
		Audio.play_music("credits", 1.6)
		await credits.roll()
		credits.queue_free()
		_headline.modulate.a = 1.0
		_quote.modulate.a = 1.0
	else:
		await _fade_out_epilogue()

	_restart.visible = true
	can_restart = true
	create_tween().tween_property(_restart, "modulate:a", 0.92, 0.8)
	finished.emit(kind)


# ------------------------------------------------------------ v3.6.2 stage
func _stage_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


## Centred texture in 1920x1080 stage space; `h` is its height.
func _stage_img(tex: Texture2D, center: Vector2, h: float, tint := Color.WHITE, additive := false) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var aspect := 1.0
	if tex:
		aspect = float(tex.get_width()) / float(maxi(1, tex.get_height()))
	tr.size = Vector2(h * aspect, h)
	tr.position = center - tr.size * 0.5
	tr.pivot_offset = tr.size * 0.5
	tr.modulate = tint
	if additive:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		tr.material = m
	_stage.add_child(tr)
	return tr


func _build_stage(top: Color, bottom: Color) -> void:
	_free_stage()
	_stage = Control.new()
	_stage.name = "EndingStage"
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_stage)
	_layer.move_child(_stage, _curtain.get_index() + 1)

	var grad := Gradient.new()
	grad.set_color(0, top)
	grad.set_color(1, bottom)
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	gt.width = 8
	gt.height = 256
	_stage_bg = TextureRect.new()
	_stage_bg.texture = gt
	_stage_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_stage_bg.stretch_mode = TextureRect.STRETCH_SCALE
	_stage_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_stage_bg)


func _add_stage_hero(center: Vector2, h: float) -> void:
	# team drawing as-is: uncropped, its own ghost fade at the feet stays visible
	_stage_hero = _stage_img(_stage_tex(HERO_ART), center, h)


func _add_stage_fx() -> void:
	_stage_fx = Control.new()
	_stage_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_fx.draw.connect(_draw_stage_fx)
	_stage.add_child(_stage_fx)


func _free_stage() -> void:
	if _stage and is_instance_valid(_stage):
		_stage.queue_free()
	_stage = null
	_stage_fx = null
	_stage_hero = null
	_stage_wings = null
	_hero_pulse = null
	_redraw.clear()
	_fogs.clear()


func _hero_anchor(fy: float) -> Vector2:
	if _stage_hero == null or not is_instance_valid(_stage_hero):
		return Vector2(960, 600)
	return _stage_hero.position + Vector2(_stage_hero.size.x * 0.5, _stage_hero.size.y * fy)


func _draw_stage_fx() -> void:
	pass


# ------------------------------------------------------------ v3.6.2 (EK NOT 9) heaven
## Procedural round bokeh disc (flat body, soft edge, faint brighter rim) -- no image asset.
func _make_bokeh_tex(px: int, rim: float) -> ImageTexture:
	var img := Image.create(px, px, false, Image.FORMAT_RGBA8)
	var c := (float(px) - 1.0) * 0.5
	for y in px:
		for x in px:
			var d := Vector2(float(x) - c, float(y) - c).length() / c
			var body := 1.0 - smoothstep(0.80, 1.0, d)
			var ring := smoothstep(0.55, 0.92, d) * rim
			img.set_pixel(x, y, Color(1, 1, 1, clampf(body * (0.62 + ring), 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _add_draw_layer(cb: Callable, additive: bool) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if additive:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		c.material = m
	c.draw.connect(cb.bind(c))
	_stage.add_child(c)
	_redraw.append(c)
	return c


## Sky: the drawing's dark grey slowly warms into heaven light (vertical 3-stop gradient).
func _draw_heaven_sky(c: Control) -> void:
	var sz := c.size
	var l := _sky_light
	var grey := HEAVEN_BG
	var top := grey.lerp(Color(0.74, 0.60, 0.42), l)
	var mid := grey.lerp(Color(0.30, 0.255, 0.215), l)
	var bot := grey.lerp(Color(0.14, 0.12, 0.11), l)
	var ym := sz.y * 0.58
	c.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(sz.x, 0), Vector2(sz.x, ym), Vector2(0, ym)]),
		PackedColorArray([top, top, mid, mid]))
	c.draw_polygon(PackedVector2Array([Vector2(0, ym), Vector2(sz.x, ym), Vector2(sz.x, sz.y), Vector2(0, sz.y)]),
		PackedColorArray([mid, mid, bot, bot]))


## God rays: soft wedges from above, slowly turning and breathing (additive layer).
func _draw_god_rays(c: Control) -> void:
	if _ray_amt <= 0.01:
		return
	var apex := Vector2(960.0 + sin(_hell_t * 0.09) * 60.0, -320.0)
	var turn := sin(_hell_t * 0.11) * 0.07
	for r in _rays:
		var ang: float = float(r["ang"]) + turn
		var half: float = r["w"]
		var breath := 0.70 + 0.30 * sin(_hell_t * float(r["spd"]) + float(r["ph"]))
		var a: float = float(r["a"]) * breath * _ray_amt
		var ln: float = r["len"]
		var dir := Vector2(sin(ang), cos(ang))
		var side := Vector2(dir.y, -dir.x)
		var far := apex + dir * ln
		var lft := far + side * ln * half
		var rgt := far - side * ln * half
		var col := Color(1.0, 0.93, 0.78, a)
		var clr := Color(1.0, 0.93, 0.78, 0.0)
		var mid := Color(1.0, 0.93, 0.78, a * 0.35)
		c.draw_polygon(PackedVector2Array([apex, lft, far]), PackedColorArray([col, clr, mid]))
		c.draw_polygon(PackedVector2Array([apex, far, rgt]), PackedColorArray([col, mid, clr]))


func _orb_state(o: Dictionary) -> Dictionary:
	var ang: float = float(o["ang"]) + _hell_t * float(o["spd"])
	var lift := fmod(float(o["lp"]) + _hell_t * float(o["ls"]), 1.0)
	var depth := sin(ang)			# > 0: passing in front of the soul
	var p := Vector2(960.0 + cos(ang) * float(o["rx"]),
		610.0 + depth * float(o["ry"]) + lerpf(300.0, -460.0, lift))
	var s: float = float(o["size"]) * (1.0 + 0.30 * depth)
	var a: float = float(o["a"]) * pow(sin(lift * PI), 0.8) * _orb_amt * (0.75 + 0.25 * depth)
	return {"p": p, "s": s, "a": a, "front": depth > 0.0}


func _draw_orbs_back(c: Control) -> void:
	_draw_orbs(c, false)


func _draw_orbs_front(c: Control) -> void:
	_draw_orbs(c, true)


## Yellow orbs as round bokeh lights orbiting the soul and drifting up (additive).
func _draw_orbs(c: Control, front: bool) -> void:
	if _orb_amt <= 0.01:
		return
	for o in _orbs:
		var st := _orb_state(o)
		if bool(st["front"]) != front or float(st["a"]) <= 0.01:
			continue
		var s: float = st["s"]
		var p: Vector2 = st["p"]
		var tex: Texture2D = _bokeh_soft if bool(o["soft"]) else _bokeh_disc
		var col := Color(1.0, 0.86, 0.42, float(st["a"]))
		c.draw_texture_rect(tex, Rect2(p - Vector2(s, s) * 0.5, Vector2(s, s)), false, col)


func _add_fog(y: float, h: float, a: float, spd: float, amp: float) -> void:
	var f := TextureRect.new()
	f.texture = _stage_tex(GLOW_TEX)
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.stretch_mode = TextureRect.STRETCH_SCALE
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.size = Vector2(2300.0, h)
	f.position = Vector2(-190.0, y - h * 0.5)
	f.modulate = Color(1.0, 0.94, 0.84, 0.0)
	_stage.add_child(f)
	_fogs.append({"n": f, "a": a, "spd": spd, "amp": amp, "ph": randf() * TAU, "x": -190.0})


func _update_fogs() -> void:
	for f in _fogs:
		var n: TextureRect = f["n"]
		if not is_instance_valid(n):
			continue
		n.position.x = float(f["x"]) + sin(_hell_t * float(f["spd"]) + float(f["ph"])) * float(f["amp"])
		n.modulate.a = float(f["a"]) * (0.25 + 0.75 * _sky_light)


func _choreo_heaven(player: Player3D) -> void:
	Audio.play_sfx("light_swell", -3.0)
	if player:
		var t3 := create_tween().set_parallel(true)
		t3.tween_property(player, "global_position:y", 1.4, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if player.camera:
			t3.tween_property(player.camera, "rotation_degrees:x", 14.0, 0.8)
	# 1) white flash
	stage_phase = "flash"
	_curtain.color = Color(1.0, 1.0, 1.0, 0.0)
	var tf := create_tween()
	tf.tween_property(_curtain, "color", Color(1.0, 0.99, 0.95, 1.0), 0.6).set_trans(Tween.TRANS_SINE)
	await tf.finished
	heaven_flash_done = true
	_build_stage(HEAVEN_BG, HEAVEN_BG)
	_stage.pivot_offset = Vector2(960, 540)
	_stage_bg.visible = false
	_sky_light = 0.0
	_ray_amt = 0.0
	_orb_amt = 0.0
	_bokeh_disc = _make_bokeh_tex(96, 0.38)
	_bokeh_soft = _stage_tex(GLOW_TEX)
	_rays.clear()
	for i in 7:
		_rays.append({"ang": lerpf(-0.62, 0.62, float(i) / 6.0) + randf_range(-0.05, 0.05),
			"w": randf_range(0.035, 0.085), "len": randf_range(1500.0, 1750.0),
			"a": randf_range(0.055, 0.115), "spd": randf_range(0.35, 0.6), "ph": randf() * TAU})
	_orbs.clear()
	var n := clampi(GameState.yellow_count * 3, 10, 18)
	for i in n:
		var soft := i % 3 == 0
		_orbs.append({"ang": randf() * TAU, "spd": randf_range(0.10, 0.20),
			"rx": randf_range(430.0, 660.0), "ry": randf_range(60.0, 140.0),
			"lp": float(i) / float(n) + randf_range(-0.03, 0.03), "ls": randf_range(0.045, 0.075),
			"size": randf_range(70.0, 120.0) if soft else randf_range(26.0, 52.0),
			"a": randf_range(0.30, 0.45) if soft else randf_range(0.55, 0.85), "soft": soft})
	_fogs.clear()

	_add_draw_layer(_draw_heaven_sky, false)
	_add_draw_layer(_draw_god_rays, true)
	_add_fog(430.0, 520.0, 0.10, 0.05, 140.0)
	_add_fog(800.0, 460.0, 0.13, 0.08, 220.0)
	_add_draw_layer(_draw_orbs_back, true)
	# the canon silhouette, cut whole from assets/style/heaven_master.jpg -- only moved,
	# scaled (breathing) and given an additive glow of its own pixels; never redrawn.
	_stage_hero = _stage_img(_stage_tex(HEAVEN_ART), HEAVEN_CENTER, HEAVEN_H)
	_stage_hero.modulate = Color(1, 1, 1, 0)
	var sh := Shader.new()
	sh.code = SIL_GLOW_SHADER
	var sm := ShaderMaterial.new()
	sm.shader = sh
	_stage_hero.material = sm
	wing_source = "heaven_master"
	var rest_y := _stage_hero.position.y
	_stage_hero.position.y = rest_y + 200.0
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_stage_glow = TextureRect.new()		# soft cyan halo behind the drawing
	_stage_glow.texture = _stage_tex(GLOW_TEX)
	_stage_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_stage_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_stage_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_glow.material = add
	_stage_glow.show_behind_parent = true
	_stage_glow.size = Vector2(1150, 1000)
	_stage_glow.position = _stage_hero.size * 0.5 - _stage_glow.size * 0.5
	_stage_glow.modulate = Color(0.70, 0.92, 1.0, 0.22)
	_stage_hero.add_child(_stage_glow)
	_hero_pulse = TextureRect.new()		# inner glow: the same pixels added on top, pulsing
	_hero_pulse.texture = _stage_hero.texture
	_hero_pulse.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_pulse.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hero_pulse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_pulse.material = add
	_hero_pulse.size = _stage_hero.size
	_hero_pulse.modulate = Color(0.80, 0.96, 1.0, 0.0)
	_stage_hero.add_child(_hero_pulse)
	var dust := CPUParticles2D.new()		# fine light dust falling from the spirit tail
	dust.texture = _bokeh_disc
	dust.position = Vector2(_stage_hero.size.x * 0.42, _stage_hero.size.y * 0.92)
	dust.local_coords = false
	dust.amount = 46
	dust.lifetime = 2.8
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = 12.0
	dust.direction = Vector2(0, 1)
	dust.spread = 16.0
	dust.gravity = Vector2(0, 14)
	dust.initial_velocity_min = 18.0
	dust.initial_velocity_max = 46.0
	dust.scale_amount_min = 0.05
	dust.scale_amount_max = 0.12
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.86, 0.97, 1.0, 0.0))
	ramp.add_point(0.12, Color(0.86, 0.97, 1.0, 0.85))
	ramp.set_color(ramp.get_point_count() - 1, Color(1.0, 0.95, 0.80, 0.0))
	dust.color_ramp = ramp
	dust.material = add
	dust.emitting = false
	_stage_hero.add_child(dust)
	_add_draw_layer(_draw_orbs_front, true)
	_add_fog(1060.0, 380.0, 0.10, 0.12, 300.0)
	var flash := ColorRect.new()
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.color = Color(1.0, 0.99, 0.95, 1.0)
	_stage.add_child(flash)
	_update_fogs()
	await get_tree().create_timer(0.35).timeout

	# 2) the flash dissolves into god rays; the soul rises slowly from below
	stage_phase = "wings"
	Audio.play_sfx("choir_rise", -5.0)
	Audio.play_sfx("wing_flap", -8.0)
	dust.emitting = true
	var t1 := create_tween().set_parallel(true)
	t1.tween_property(flash, "color:a", 0.0, 1.4).set_trans(Tween.TRANS_SINE)
	t1.tween_property(self, "_ray_amt", 1.0, 2.2).set_trans(Tween.TRANS_SINE)
	t1.tween_property(self, "_sky_light", 1.0, 7.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t1.tween_property(_stage, "scale", Vector2(1.08, 1.08), 11.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t1.tween_property(_stage_hero, "modulate:a", 1.0, 1.8).set_trans(Tween.TRANS_SINE).set_delay(0.2)
	t1.tween_property(_stage_hero, "position:y", rest_y, 2.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(2.2).timeout
	heaven_wings_open = true
	var br := _stage_hero.create_tween().set_loops()		# breathing
	br.tween_property(_stage_hero, "scale", Vector2(1.02, 1.02), 2.3).set_trans(Tween.TRANS_SINE)
	br.tween_property(_stage_hero, "scale", Vector2.ONE, 2.3).set_trans(Tween.TRANS_SINE)
	var gp := _hero_pulse.create_tween().set_loops()		# rhythmic inner glow
	gp.tween_property(_hero_pulse, "modulate:a", 0.13, 2.3).set_trans(Tween.TRANS_SINE)
	gp.tween_property(_hero_pulse, "modulate:a", 0.0, 2.3).set_trans(Tween.TRANS_SINE)
	var hp := _stage_glow.create_tween().set_loops()
	hp.tween_property(_stage_glow, "modulate:a", 0.26, 2.3).set_trans(Tween.TRANS_SINE)
	hp.tween_property(_stage_glow, "modulate:a", 0.14, 2.3).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.6).timeout

	# 3) the yellow lights gather round the soul as bokeh and drift upward
	stage_phase = "orbs"
	Audio.play_sfx("heaven_shimmer", -4.0)
	create_tween().tween_property(self, "_orb_amt", 1.0, 2.0).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(2.0).timeout

	# 4) heaven brightens
	stage_phase = "heaven"
	Audio.play_sfx("heaven_shimmer", -9.0, 1.08)
	await get_tree().create_timer(1.8).timeout
	heaven_orbs_rose = true


# ------------------------------------------------------------ v3.6.3 hell (fiery front+back chains & shake)
func _hero_pt(fx: float, fy: float) -> Vector2:
	if _stage_hero == null or not is_instance_valid(_stage_hero):
		return Vector2(960, 520)
	var local := Vector2(_stage_hero.size.x * fx, _stage_hero.size.y * fy)
	var piv := _stage_hero.pivot_offset
	var p := piv + (local - piv).rotated(_stage_hero.rotation) * _stage_hero.scale
	return _stage_hero.position + p


func _back_anchor(side: int, tier: int = 0) -> Vector2:
	match tier:
		1:
			return _hero_pt(0.24 if side < 0 else 0.76, 0.56)
		2:
			return _hero_pt(0.32 if side < 0 else 0.68, 0.76)
		_:
			return _hero_pt(0.26 if side < 0 else 0.74, 0.42)


func _rope_base(side: int, tier: int = 0) -> Vector2:
	return Vector2(960.0 + float(side) * (310.0 + float(tier) * 165.0), 1190.0)


func _rope_point(side: int, u: float, tier: int = 0) -> Vector2:
	var a := _rope_base(side, tier)
	var b := _back_anchor(side, tier)
	var spread_x := float(side) * (220.0 - 55.0 * _rope_taut + float(tier) * 65.0)
	var ctrl := b + Vector2(spread_x, 160.0 + float(tier) * 40.0)
	var p := a.lerp(ctrl, u).lerp(ctrl.lerp(b, u), u)
	var bow := sin(u * PI)
	p.x += sin(u * 5.2 - _hell_t * 2.5 + float(side) + float(tier)) * 22.0 * bow * (1.0 - _rope_taut * 0.7)
	p.x += sin(_hell_t * 64.0 + u * 23.0 + float(side) * 1.7 + float(tier) * 2.1) * (4.2 * _rope_vib * bow)
	return p


func _sample_chain_pts(spec: Dictionary, wrap: float) -> PackedVector2Array:
	var a: Vector2 = spec["base_a"]
	var h0 := _hero_pt(float(spec["p0"].x), float(spec["p0"].y))
	var h1 := _hero_pt(float(spec["p1"].x), float(spec["p1"].y))
	var h2 := _hero_pt(float(spec["p2"].x), float(spec["p2"].y))
	var b: Vector2 = spec["base_b"]
	var pull_shift := Vector2(0.0, _rope_taut * 22.0)
	h0 += pull_shift * 0.6
	h1 += pull_shift
	h2 += pull_shift * 0.6
	var all_pts := [a, a.lerp(h0, 0.62) + Vector2(spec.get("bow_a", 0.0), 0.0), h0, h1, h2, h2.lerp(b, 0.38) + Vector2(spec.get("bow_b", 0.0), 0.0), b]
	var out := PackedVector2Array()
	var steps := 32
	for i in steps + 1:
		var t := (float(i) / float(steps)) * clampf(wrap, 0.0, 1.0)
		var f := t * float(all_pts.size() - 1)
		var idx := mini(int(f), all_pts.size() - 2)
		var loc := f - float(idx)
		var p: Vector2 = all_pts[idx].lerp(all_pts[idx + 1], loc)
		var vib := sin(_hell_t * 58.0 + t * 21.0 + float(spec["phase"])) * (3.6 * _rope_vib) * sin(t * PI)
		p.x += vib
		p.y += cos(_hell_t * 47.0 + t * 17.0) * (1.8 * _rope_vib) * sin(t * PI)
		out.append(p)
	return out


func _draw_chain_links(c: Control, pts: PackedVector2Array, link_step: float, link_w: float, heat: float, is_front: bool) -> void:
	if pts.size() < 2:
		return
	var iron_core := Color(0.04, 0.015, 0.025, 0.96)
	var iron_rim := Color(0.32, 0.10, 0.12, 0.95).lerp(Color(1.0, 0.42, 0.10, 0.98), clampf(heat * 0.65, 0.0, 1.0))
	var hot_core := Color(1.0, 0.52, 0.12, clampf(heat * 0.85, 0.0, 0.95))
	c.draw_polyline(pts, iron_core, link_w * 0.65, true)

	var acc := 0.0
	var idx := 0
	for i in pts.size() - 1:
		var p0 := pts[i]
		var p1 := pts[i + 1]
		var seg := p0.distance_to(p1)
		if seg < 0.001:
			continue
		var tvec := (p1 - p0) / seg
		var nvec := Vector2(-tvec.y, tvec.x)
		while acc <= seg:
			var pos := p0 + tvec * acc
			if idx % 2 == 0:
				var ring := PackedVector2Array()
				var rx := link_step * 0.56
				var ry := link_w * 0.54
				for k in 9:
					var ang := float(k) / 8.0 * TAU
					ring.append(pos + tvec * (cos(ang) * rx) + nvec * (sin(ang) * ry))
				c.draw_polyline(ring, Color(0.06, 0.02, 0.03, 0.98), 4.8 if is_front else 4.0, true)
				c.draw_polyline(ring, iron_rim, 2.0, true)
			else:
				var e0 := pos - tvec * (link_step * 0.45)
				var e1 := pos + tvec * (link_step * 0.45)
				c.draw_line(e0, e1, Color(0.05, 0.015, 0.025, 0.98), 6.0 if is_front else 5.0, true)
				if heat > 0.12:
					c.draw_line(e0, e1, hot_core, 2.2, true)
			acc += link_step * 0.82
			idx += 1
		acc -= seg


func _draw_flame_tongue(c: Control, pos: Vector2, h: float, w: float, lean: float, col_outer: Color, col_inner: Color) -> void:
	var n := 8
	var seed_p := pos.x * 0.031 + pos.y * 0.017
	var pts_l := PackedVector2Array()
	var pts_r := PackedVector2Array()
	var cols_l := PackedColorArray()
	var cols_r := PackedColorArray()
	var i_l := PackedVector2Array()
	var i_r := PackedVector2Array()
	var icol_l := PackedColorArray()
	var icol_r := PackedColorArray()
	for s in n:
		var u := float(s) / float(n - 1)
		var sway := sin(u * 4.4 - _hell_t * 9.5 + seed_p) * (w * 0.34 * u) + lean * h * 0.22 * u
		var cx := pos.x + sway
		var cy := pos.y - u * h
		var hw := w * 0.52 * sin(clampf(pow(u * 0.92 + 0.08, 0.68), 0.0, 1.0) * PI) * (1.0 - 0.15 * u)
		hw = maxf(hw, 1.5 if u < 0.98 else 0.0)
		var fade := pow(1.0 - u, 0.75) * (0.45 + 0.55 * smoothstep(0.0, 0.18, u))
		var oc := Color(col_outer.r, lerpf(col_outer.g, col_outer.g + 0.16, u), col_outer.b, col_outer.a * fade)
		pts_l.append(Vector2(cx - hw, cy))
		pts_r.append(Vector2(cx + hw, cy))
		cols_l.append(oc)
		cols_r.append(oc)
		if u <= 0.78:
			var iu := u / 0.78
			var ihw := hw * 0.48 * (1.0 - iu * 0.65)
			var ic := Color(col_inner.r, col_inner.g, col_inner.b, col_inner.a * pow(1.0 - iu, 0.75))
			i_l.append(Vector2(cx - ihw, cy))
			i_r.append(Vector2(cx + ihw, cy))
			icol_l.append(ic)
			icol_r.append(ic)
	pts_r.reverse()
	cols_r.reverse()
	pts_l.append_array(pts_r)
	cols_l.append_array(cols_r)
	if pts_l.size() >= 3:
		c.draw_polygon(pts_l, cols_l)
	i_r.reverse()
	icol_r.reverse()
	i_l.append_array(i_r)
	icol_l.append_array(icol_r)
	if i_l.size() >= 3:
		c.draw_polygon(i_l, icol_l)


func _draw_chain_flames(c: Control, pts: PackedVector2Array, stride: int, intensity: float, max_h: float) -> void:
	if pts.size() < 4 or intensity <= 0.03:
		return
	var outer := Color(1.0, 0.34, 0.06, clampf(0.58 * intensity, 0.0, 0.85))
	var inner := Color(1.0, 0.86, 0.36, clampf(0.50 * intensity, 0.0, 0.88))
	for i in range(2, pts.size() - 1, stride):
		var p := pts[i]
		var flicker := 0.70 + 0.35 * sin(_hell_t * 14.0 + float(i) * 1.9)
		_draw_flame_tongue(c, p, max_h * flicker * clampf(intensity, 0.25, 1.3), max_h * 0.40, sin(float(i)), outer, inner)


## Back chains + dark beams behind the soul.
func _draw_hell_back_chains(c: Control) -> void:
	if _rope_grow <= 0.01:
		return
	for side in [-1, 1]:
		for b in _beams:
			if int(b["side"]) != side:
				continue
			var pts := PackedVector2Array()
			var k := 20
			for i in k + 1:
				var u := _rope_grow * float(i) / float(k)
				var p := _rope_point(side, u, 0)
				var spread := (1.0 - _rope_merge) * (1.0 - u * 0.55)
				p.x += float(b["off"]) * spread + sin(u * 7.0 + _hell_t * float(b["spd"]) + float(b["ph"])) * 16.0 * spread
				pts.append(p)
			var a: float = float(b["a"]) * (1.0 - 0.85 * _rope_merge)
			c.draw_polyline(pts, Color(0.02, 0.01, 0.02, a * 0.22), float(b["w"]) * 3.4, true)
			c.draw_polyline(pts, Color(0.02, 0.01, 0.02, a), float(b["w"]), true)
		if _rope_merge > 0.02:
			for tier in 3:
				var pts := PackedVector2Array()
				var n := 24
				for j in n + 1:
					pts.append(_rope_point(side, _rope_grow * float(j) / float(n), tier))
				_draw_chain_links(c, pts, 28.0 - float(tier) * 2.0, (20.0 - float(tier) * 2.0) * _rope_merge, _chain_heat * 0.85, false)
		if _rope_hook > 0.01:
			for tier in 2:
				var e := _back_anchor(side, tier)
				var arc := PackedVector2Array()
				var hc := e + Vector2(0.0, -16.0)
				for j in 11:
					var ang := PI * 0.5 - float(side) * PI * 1.25 * _rope_hook * float(j) / 10.0
					arc.append(hc + Vector2(cos(ang), sin(ang)) * 18.0)
				c.draw_polyline(arc, Color(0.05, 0.015, 0.025, 1.0), 11.0, true)
				c.draw_circle(e, 11.0, Color(0.18, 0.04, 0.05, 1.0))


## Additive abyss inferno and embers behind hero.
func _draw_hell_back_fire(c: Control) -> void:
	if _chain_heat <= 0.03:
		return
	var fi := _chain_heat
	var sz := c.size
	for k in 22:
		var u := float(k) / 21.0
		var fx := sz.x * lerpf(0.04, 0.96, u) + sin(float(k) * 2.3) * 18.0
		var center_w := 0.55 + 0.65 * sin(u * PI)
		var fh := (115.0 + 105.0 * (0.5 + 0.5 * sin(_hell_t * 3.9 + float(k) * 1.7))) * center_w * clampf(fi, 0.25, 1.35)
		_draw_flame_tongue(c, Vector2(fx, sz.y + 18.0), fh, fh * 0.44, (960.0 - fx) * 0.00025,
			Color(0.95, 0.26, 0.05, 0.48 * clampf(fi, 0.2, 1.0)),
			Color(1.0, 0.78, 0.28, 0.42 * clampf(fi, 0.2, 1.0)))
	if _rope_merge > 0.05:
		for side in [-1, 1]:
			var pts := PackedVector2Array()
			for j in 17:
				pts.append(_rope_point(side, _rope_grow * float(j) / 16.0, 0))
			_draw_chain_flames(c, pts, 3, fi * _rope_merge, 52.0)


## Heavy forged chains wrapping diagonally and horizontally RIGHT OVER the hero's front & ghost tail!
func _draw_hell_front_chains(c: Control) -> void:
	if _chain_wrap <= 0.02:
		return
	for spec in _front_chains:
		var pts := _sample_chain_pts(spec, _chain_wrap)
		_draw_chain_links(c, pts, 26.0, float(spec["w"]), _chain_heat, true)


## Roaring additive flames licking along the front wrapping chains!
func _draw_hell_front_fire(c: Control) -> void:
	if _chain_wrap <= 0.05 or _chain_heat <= 0.04:
		return
	for spec in _front_chains:
		var pts := _sample_chain_pts(spec, _chain_wrap)
		_draw_chain_flames(c, pts, 4, _chain_heat * _chain_wrap, 46.0)


func _choreo_hell(player: Player3D) -> void:
	Audio.play_sfx("black_wisp", -6.0)
	if player:
		var t3 := create_tween().set_parallel(true)
		t3.tween_property(player, "global_position:y", -0.9, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if player.camera:
			t3.tween_property(player.camera, "rotation_degrees:x", -16.0, 0.9)
	var tc := create_tween()
	tc.tween_property(_curtain, "color", Color(0.05, 0.015, 0.03, 1.0), 0.75)
	await tc.finished
	_build_stage(Color(0.04, 0.015, 0.028), Color(0.22, 0.045, 0.075))
	_stage.pivot_offset = Vector2(960, 540)
	_stage.modulate.a = 0.0
	_rope_grow = 0.0
	_rope_merge = 0.0
	_rope_hook = 0.0
	_rope_taut = 0.0
	_rope_vib = 0.0
	_chain_wrap = 0.0
	_chain_heat = 0.15
	_stage_shake = 0.0
	_beams.clear()
	var nb := clampi(GameState.black_count * 2, 6, 10)
	for side in [-1, 1]:
		for i in nb:
			_beams.append({"side": side, "off": randf_range(-380.0, 380.0) + float(side) * 120.0,
				"w": randf_range(2.5, 6.0), "a": randf_range(0.55, 0.95),
				"spd": randf_range(1.5, 3.0), "ph": randf() * TAU})
	_front_chains = [
		{"base_a": Vector2(1460, 1185), "p0": Vector2(0.76, 0.42), "p1": Vector2(0.49, 0.50), "p2": Vector2(0.22, 0.58), "base_b": Vector2(490, 1185), "w": 22.0, "bow_a": 70.0, "bow_b": -60.0, "phase": 0.4},
		{"base_a": Vector2(460, 1185), "p0": Vector2(0.23, 0.41), "p1": Vector2(0.50, 0.47), "p2": Vector2(0.78, 0.57), "base_b": Vector2(1490, 1185), "w": 22.0, "bow_a": -70.0, "bow_b": 60.0, "phase": 1.7},
		{"base_a": Vector2(610, 1190), "p0": Vector2(0.18, 0.54), "p1": Vector2(0.50, 0.61), "p2": Vector2(0.81, 0.53), "base_b": Vector2(1320, 1190), "w": 20.0, "bow_a": -40.0, "bow_b": 40.0, "phase": 2.9},
		{"base_a": Vector2(760, 1195), "p0": Vector2(0.29, 0.72), "p1": Vector2(0.49, 0.77), "p2": Vector2(0.67, 0.71), "base_b": Vector2(1170, 1195), "w": 18.0, "bow_a": -25.0, "bow_b": 25.0, "phase": 4.1},
	]

	_stage_glow = _stage_img(_stage_tex(GLOW_TEX), Vector2(960, 1120), 1500, Color(0.95, 0.24, 0.14, 0.45), true)
	# Back chains + back inferno BEHIND hero
	_add_draw_layer(_draw_hell_back_chains, false)
	_add_draw_layer(_draw_hell_back_fire, true)
	_add_stage_hero(Vector2(960, 515), 570)
	_stage_hero.modulate = Color(0.96, 0.90, 0.90)
	# Front chains + front licking flames + additive sparks IN FRONT OF hero
	_add_draw_layer(_draw_hell_front_chains, false)
	_add_draw_layer(_draw_hell_front_fire, true)

	var ember_tex := _stage_tex(EMBER_TEX)
	if ember_tex:
		var sparks := CPUParticles2D.new()
		sparks.texture = ember_tex
		sparks.position = Vector2(960, 1080)
		sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		sparks.emission_rect_extents = Vector2(760, 25)
		sparks.amount = 44
		sparks.lifetime = 2.6
		sparks.direction = Vector2(0.0, -1.0)
		sparks.spread = 22.0
		sparks.gravity = Vector2(0, -110)
		sparks.initial_velocity_min = 160.0
		sparks.initial_velocity_max = 360.0
		sparks.scale_amount_min = 0.25
		sparks.scale_amount_max = 0.70
		sparks.color = Color(1.0, 0.62, 0.18, 0.85)
		var em_mat := CanvasItemMaterial.new()
		em_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		sparks.material = em_mat
		_stage.add_child(sparks)

	var under := _stage_img(_stage_tex(GLOW_TEX), Vector2(960, 1080), 1400, Color(0.95, 0.22, 0.10, 0.0), true)
	var dark := ColorRect.new()
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.color = Color(0.0, 0.0, 0.0, 0.0)
	_stage.add_child(dark)
	var tin := create_tween()
	tin.tween_property(_stage, "modulate:a", 1.0, 0.55)
	await tin.finished

	# 1) black beams ignite and forge into back chains
	stage_phase = "wisps"
	Audio.play_sfx("black_wisp", -7.0, 0.82)
	var tb := create_tween().set_parallel(true)
	tb.tween_property(self, "_rope_grow", 1.0, 2.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tb.tween_property(self, "_rope_merge", 1.0, 1.55).set_delay(0.75).set_trans(Tween.TRANS_SINE)
	tb.tween_property(self, "_chain_heat", 0.55, 2.15).set_trans(Tween.TRANS_SINE)
	await tb.finished
	hell_wisps_merged = true

	# 2) chains whip over the front, coil tight around body + ghost tail, flame up & jolt screen
	stage_phase = "rope"
	Audio.play_sfx("rope_snap_hook", -1.5)
	var th := create_tween()
	th.tween_property(self, "_rope_hook", 1.0, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	th.parallel().tween_property(self, "_chain_wrap", 1.0, 0.78).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	th.parallel().tween_property(self, "_chain_heat", 0.95, 0.78)
	th.tween_callback(func(): Audio.play_sfx("rope_tension", -2.5))
	th.tween_property(self, "_rope_taut", 1.0, 0.36)
	th.parallel().tween_property(self, "_rope_vib", 1.5, 0.36)
	th.parallel().tween_property(self, "_stage_shake", 14.0, 0.20)
	th.parallel().tween_property(_stage_hero, "position:y", _stage_hero.position.y + 24.0, 0.36).set_trans(Tween.TRANS_QUAD)
	th.tween_property(self, "_stage_shake", 3.5, 0.54)
	await th.finished
	await get_tree().create_timer(0.54).timeout

	# 3) soul struggles upward — glowing hot chains flare up and shake violently!
	stage_phase = "resist"
	Audio.play_sfx("rope_creak", -2.5, 1.08)
	var hy := _stage_hero.position.y
	var hx := _stage_hero.position.x
	var tr := create_tween()
	tr.tween_property(_stage_hero, "position:y", hy - 44.0, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tr.parallel().tween_property(self, "_rope_vib", 3.0, 0.36)
	tr.parallel().tween_property(self, "_chain_heat", 1.45, 0.36)
	tr.parallel().tween_property(self, "_stage_shake", 22.0, 0.30)
	for k in 7:
		tr.tween_property(_stage_hero, "position:x", hx + (11.0 if k % 2 == 0 else -11.0), 0.062)
		tr.parallel().tween_property(_stage_hero, "rotation", deg_to_rad(2.4 if k % 2 == 0 else -2.4), 0.062)
	tr.tween_property(_stage_hero, "position:x", hx, 0.06)
	tr.parallel().tween_property(_stage_hero, "rotation", 0.0, 0.06)
	tr.tween_property(_stage_hero, "position:y", hy - 22.0, 0.26)
	await tr.finished
	await get_tree().create_timer(0.25).timeout

	# 4) violently yanked downward into roaring flames and ash black
	stage_phase = "pull"
	Audio.play_sfx("drag_down", -1.0)
	var tp := create_tween().set_parallel(true)
	tp.tween_property(self, "_stage_shake", 18.0, 0.32)
	tp.tween_property(self, "_chain_heat", 1.65, 0.65)
	tp.tween_property(self, "_rope_vib", 2.4, 0.75)
	tp.tween_property(_stage_hero, "position:y", 1280.0, 2.00).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tp.tween_property(_stage_hero, "modulate", Color(0.95, 0.36, 0.22), 1.30)
	tp.tween_property(under, "modulate:a", 0.75, 1.00)
	tp.tween_property(_stage_glow, "modulate:a", 0.90, 1.15)
	tp.tween_property(dark, "color:a", 0.95, 1.10).set_delay(1.35)
	tp.tween_callback(func(): Audio.play_sfx("heavy_impact_dark", -1.5)).set_delay(1.50)
	if player:
		tp.tween_property(player, "global_position:y", -4.8, 2.00).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tp.finished
	_stage_shake = 0.0
	if _stage and is_instance_valid(_stage):
		_stage.position = Vector2.ZERO
		_stage.rotation = 0.0
	hell_rope_pulled = true
	await get_tree().create_timer(0.30).timeout


func _choreo_void(player: Player3D) -> void:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_curtain, "color", Color(0.025, 0.025, 0.04, 0.96), 0.75)
	if player:
		tw.tween_property(player, "scale", Vector3.ONE * 0.25, 0.75)
	await tw.finished
	stage_phase = "void"
	_build_stage(Color(0.055, 0.058, 0.078), Color(0.024, 0.024, 0.036))
	_stage.modulate.a = 0.0
	_stage_glow = _stage_img(_stage_tex(GLOW_TEX), Vector2(960, 560), 900, Color(0.76, 0.80, 0.90, 0.18), true)
	_stage_hero = _stage_img(_stage_tex(HERO_SAD_ART), Vector2(960, 560), 530, Color(0.84, 0.86, 0.92, 0.95))
	var tin := create_tween()
	tin.tween_property(_stage, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	await tin.finished
	var br := _stage_hero.create_tween().set_loops()
	br.tween_property(_stage_hero, "position:y", _stage_hero.position.y - 8.0, 1.8).set_trans(Tween.TRANS_SINE)
	br.tween_property(_stage_hero, "position:y", _stage_hero.position.y, 1.8).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.6).timeout


func _reveal_ending_art(ending_kind: StringName) -> void:
	if (ending_kind == &"heaven" or ending_kind == &"void") and _stage and is_instance_valid(_stage):
		# v3.6.3: keep staged canon scene live behind the headline & quote card
		_curtain.color = Color(0.02, 0.02, 0.04, 1.0)
		await get_tree().create_timer(0.4).timeout
		return
	if ending_kind == &"hell" and _stage and is_instance_valid(_stage):
		# v3.6.4: dissolve chain stage cleanly into the slow-burning cracked-rock hero under KÜL
		_curtain.color = Color(0.03, 0.01, 0.015, 1.0)
		var ts := create_tween()
		ts.tween_property(_stage, "modulate:a", 0.0, 0.55)
		ts.tween_callback(_free_stage)
		await ts.finished
	elif _stage and is_instance_valid(_stage):
		var tf := create_tween()
		tf.tween_property(_stage, "modulate:a", 0.0, 0.5)
		tf.tween_callback(_free_stage)
	if ending_kind == &"hell" and ResourceLoader.exists(HELL_BURN_STRIP):
		_hell_tex = load(HELL_BURN_STRIP) as Texture2D
		if _hell_tex:
			var fw := float(_hell_tex.get_width()) / float(HELL_BURN_FRAMES)
			var fh := float(_hell_tex.get_height())
			_hell_atlas = AtlasTexture.new()
			_hell_atlas.atlas = _hell_tex
			_hell_atlas.region = Rect2(0.0, 0.0, fw, fh)

			_art_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
			_art_rect.offset_left = 120.0
			_art_rect.offset_right = -120.0
			_art_rect.offset_top = 185.0
			_art_rect.offset_bottom = -105.0
			_art_rect.pivot_offset = Vector2(840.0, 395.0)
			_art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_art_rect.texture = _hell_atlas
			_art_rect.scale = Vector2.ONE
			_hell_glow.visible = true
			_hell_embers.visible = true
			_hell_anim_active = true

			var tw := create_tween().set_parallel(true)
			tw.tween_property(_curtain, "color", Color(0.055, 0.018, 0.016, 1.0), 0.7)
			tw.tween_property(_art_rect, "modulate:a", 1.0, 1.0).set_trans(Tween.TRANS_SINE)
			tw.tween_property(_art_rect, "scale", Vector2(1.04, 1.04), 4.6).set_trans(Tween.TRANS_SINE)
			tw.tween_property(_hell_glow, "modulate:a", 0.44, 1.0)
			await get_tree().create_timer(1.3).timeout
			return

	_hell_anim_active = false
	_hell_glow.visible = false
	_hell_embers.visible = false
	var path := String(ART_PATHS.get(ending_kind, ART_PATHS[&"void"]))
	if ResourceLoader.exists(path):
		_art_rect.texture = load(path) as Texture2D
	_art_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_art_rect.offset_left = 0.0
	_art_rect.offset_top = 0.0
	_art_rect.offset_right = 0.0
	_art_rect.offset_bottom = 0.0
	_art_rect.pivot_offset = Vector2(960.0, 540.0)
	_art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art_rect.scale = Vector2.ONE
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_curtain, "color", Color(0.02, 0.02, 0.04, 1.0), 0.7)
	tw.tween_property(_art_rect, "modulate:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_art_rect, "scale", Vector2(1.035, 1.035), 4.0).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(1.2).timeout


func _play_epilogue() -> void:
	_epilogue_layer = CanvasLayer.new()
	_epilogue_layer.name = "EpilogueLayer"
	_epilogue_layer.layer = 22
	add_child(_epilogue_layer)

	_epilogue_bg = ColorRect.new()
	_epilogue_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_epilogue_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_epilogue_bg.color = Color(0.0, 0.0, 0.0, 0.0)
	_epilogue_layer.add_child(_epilogue_bg)

	Audio.stop_music(1.2)
	Audio.stop_ambience(1.2)
	var tw := create_tween()
	tw.tween_property(_epilogue_bg, "color:a", 1.0, 1.0)
	await tw.finished

	for card_text in EPILOGUE_CARDS:
		var lbl := Label.new()
		lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = card_text
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_override("font", UI.serif_italic())
		lbl.add_theme_font_size_override("font_size", 34)
		lbl.add_theme_color_override("font_color", Color(0.88, 0.88, 0.90))
		lbl.modulate.a = 0.0
		_epilogue_layer.add_child(lbl)
		epilogue_line = card_text
		epilogue_cards_shown.append(card_text)
		tw = create_tween()
		tw.tween_property(lbl, "modulate:a", 1.0, 0.9)
		await tw.finished
		await get_tree().create_timer(2.0).timeout
		tw = create_tween()
		tw.tween_property(lbl, "modulate:a", 0.0, 0.9)
		await tw.finished
		lbl.queue_free()
	epilogue_line = ""
	epilogue_shown = true
	if epilogue_seconds > 0.0:
		# v3.6.2 mirror: silent black + a barely-there glass sheen drifting across,
		# so the player notices their own reflection in the screen.
		_sheen = Control.new()
		_sheen.name = "MirrorSheen"
		_sheen.set_anchors_preset(Control.PRESET_FULL_RECT)
		_sheen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sheen.draw.connect(_draw_sheen)
		_epilogue_layer.add_child(_sheen)
		mirror_sheen_active = true
		_sheen_x = -0.35
		create_tween().tween_property(self, "_sheen_x", 1.35, maxf(epilogue_seconds, 0.1)).set_trans(Tween.TRANS_SINE)
		await get_tree().create_timer(epilogue_seconds).timeout
		mirror_sheen_active = false
		if _sheen and is_instance_valid(_sheen):
			_sheen.queue_free()
		_sheen = null


func _draw_sheen() -> void:
	if _sheen == null:
		return
	var sz := _sheen.size
	var x := sz.x * _sheen_x
	# soft-edged glass streaks: alpha peaks mid-band and fades to 0 at both edges
	var bands := [[0.0, 220.0, 0.085], [250.0, 70.0, 0.050], [-150.0, 50.0, 0.032]]
	for b in bands:
		var bx: float = x + float(b[0])
		var bw: float = b[1]
		var ba: float = b[2]
		var poly := PackedVector2Array([
			Vector2(bx + 380.0, 0.0), Vector2(bx + 380.0 + bw * 0.5, 0.0), Vector2(bx + 380.0 + bw, 0.0),
			Vector2(bx + bw - 380.0, sz.y), Vector2(bx + bw * 0.5 - 380.0, sz.y), Vector2(bx - 380.0, sz.y)])
		var c0 := Color(0.80, 0.86, 1.0, 0.0)
		var c1 := Color(0.80, 0.86, 1.0, ba)
		_sheen.draw_polygon(poly, PackedColorArray([c0, c1, c0, c0, c1, c0]))


func _fade_out_epilogue() -> void:
	if _epilogue_bg and is_instance_valid(_epilogue_bg):
		var tw := create_tween()
		tw.tween_property(_epilogue_bg, "color:a", 0.0, 0.6)
		await tw.finished
	_clear_epilogue()


func _clear_epilogue() -> void:
	if _epilogue_layer and is_instance_valid(_epilogue_layer):
		if _epilogue_layer.get_parent():
			_epilogue_layer.get_parent().remove_child(_epilogue_layer)
		_epilogue_layer.queue_free()
	_epilogue_layer = null
	_epilogue_bg = null


func _unhandled_input(event: InputEvent) -> void:
	if not can_restart or event.is_echo():
		return
	if event.is_action_pressed("restart"):
		get_viewport().set_input_as_handled()
		_restart_game()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_M:
		get_viewport().set_input_as_handled()
		_to_title()


func _restart_game() -> void:
	can_restart = false
	_clear_epilogue()
	Audio.stop_music(0.3)
	Audio.stop_ambience(0.3)
	GameState.reset()
	get_tree().reload_current_scene()


func _to_title() -> void:
	can_restart = false
	_clear_epilogue()
	Audio.stop_music(0.3)
	Audio.stop_ambience(0.3)
	GameState.reset()
	get_tree().change_scene_to_file("res://scenes/title.tscn")
