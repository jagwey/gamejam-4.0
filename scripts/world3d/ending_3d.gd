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
const MUSIC := {&"heaven": "heaven", &"hell": "hell", &"void": "emptiness"}
const ART_PATHS := {
	&"heaven": "res://assets/art/ending_heaven.png",
	&"hell": "res://assets/art/ending_hell.png",
	&"void": "res://assets/art/hero_one_wing.png",
}
const HEADLINES := {
	&"heaven": "ESİNTİ",
	&"hell": "KÜL",
	&"void": "ARAF",
}
const HELL_BURN_STRIP := "res://assets/art/hero_hell_burn_strip.png"
const HELL_BURN_FRAMES := 6
const QUOTES := {
	&"heaven": "Önemli olan günahların değil; onlardan vazgeçip doğru yolu bulabilmektir.",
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
	if _hell_3d_spr and is_instance_valid(_hell_3d_spr) and _hell_3d_spr.hframes > 1:
		_hell_3d_spr.frame = int(_hell_t * 9.0) % _hell_3d_spr.hframes

	if _hell_anim_active and _hell_atlas and _hell_tex:
		var f_idx := int(_hell_t * 8.5) % HELL_BURN_FRAMES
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

	Audio.set_music_muffled(false, 0.35)
	Audio.play_music(MUSIC.get(kind, "emptiness"), 1.6)

	match kind:
		&"heaven":
			await _choreo_heaven(player)
			_headline.add_theme_font_override("font", UI.serif_bold())
			_headline.add_theme_font_size_override("font_size", 42)
			_headline.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0))
			_quote.add_theme_color_override("font_color", Color(0.88, 0.96, 1.0))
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
	await get_tree().create_timer(2.4).timeout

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


func _choreo_heaven(player: Player3D) -> void:
	if player == null:
		return
	player.attach_heaven_wings()
	Audio.play_sfx("choir_rise", -4.0)
	Audio.play_sfx("wing_flap", -4.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(player, "global_position:y", 6.5, 1.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if player.camera:
		tw.tween_property(player.camera, "rotation_degrees:x", 22.0, 1.8)
		tw.tween_property(player.camera, "fov", 76.0, 1.8)
	await tw.finished


func _choreo_hell(player: Player3D) -> void:
	if player == null:
		return
	if ResourceLoader.exists(HELL_BURN_STRIP):
		var tex := load(HELL_BURN_STRIP) as Texture2D
		if tex:
			if player.visual_root:
				player.set("_invuln", 0.0)
				player.visual_root.visible = false
			_hell_3d_node = Node3D.new()
			_hell_3d_node.name = "HellBurn3D"
			player.add_child(_hell_3d_node)

			_hell_3d_spr = Sprite3D.new()
			_hell_3d_spr.texture = tex
			_hell_3d_spr.hframes = HELL_BURN_FRAMES
			_hell_3d_spr.vframes = 1
			_hell_3d_spr.frame = 0
			_hell_3d_spr.pixel_size = 3.1 / float(maxi(1, tex.get_height()))
			_hell_3d_spr.offset = Vector2(0.0, float(tex.get_height()) * 0.5)
			_hell_3d_spr.shaded = false
			_hell_3d_spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			_hell_3d_node.add_child(_hell_3d_spr)

			var fl := OmniLight3D.new()
			fl.light_color = Color(1.0, 0.45, 0.12)
			fl.light_energy = 3.6
			fl.omni_range = 7.0
			fl.position = Vector3(0.0, 1.4, 0.6)
			_hell_3d_node.add_child(fl)

			# Hand-inked cel ember petals (ZERO SphereMesh!)
			var ep := CPUParticles3D.new()
			ep.position = Vector3(0.0, 0.8, 0.0)
			ep.amount = 26
			ep.lifetime = 0.85
			ep.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			ep.emission_sphere_radius = 0.55
			ep.direction = Vector3(0.0, 1.0, 0.0)
			ep.spread = 32.0
			ep.gravity = Vector3(0.0, 2.2, 0.0)
			ep.initial_velocity_min = 1.4
			ep.initial_velocity_max = 3.2
			var qm := QuadMesh.new()
			qm.size = Vector2(0.14, 0.14)
			ep.mesh = qm
			ep.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ep.material_override = MatLib3D.make_ink_particle_mat(
				"res://assets/fx/ink_ember.png",
				Color(1.0, 0.70, 0.24)
			)
			ep.emitting = true
			_hell_3d_node.add_child(ep)

	Audio.play_sfx("rope_creak", -4.0)
	Audio.play_sfx("black_wisp", -6.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(player, "global_position:y", -4.8, 1.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_curtain, "color", Color(0.16, 0.025, 0.020, 0.72), 1.6)
	if player.camera:
		tw.tween_property(player.camera, "rotation_degrees:x", -26.0, 1.8)
	await tw.finished


func _choreo_void(player: Player3D) -> void:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_curtain, "color", Color(0.015, 0.015, 0.03, 0.85), 1.5)
	if player:
		tw.tween_property(player, "scale", Vector3.ONE * 0.15, 1.5)
	await tw.finished


func _reveal_ending_art(ending_kind: StringName) -> void:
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
			tw.tween_property(_art_rect, "scale", Vector2(1.04, 1.04), 3.6).set_trans(Tween.TRANS_SINE)
			tw.tween_property(_hell_glow, "modulate:a", 0.44, 1.0)
			await get_tree().create_timer(1.1).timeout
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
		await get_tree().create_timer(epilogue_seconds).timeout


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
