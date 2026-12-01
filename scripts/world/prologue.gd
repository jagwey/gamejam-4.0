extends CanvasLayer
## Literary interactive Prologue (Act 0: Sessiz Uyanış).
## Replaces the old placeholder intro slides:
##   1) Pure dark with distant wind ambience & soft floating gold motes
##   2) 4 poetic serif lines fading gently in & out (Space advances)
##   3) Smooth transition into IntroEyes blinking open

signal finished

const UI := preload("res://scripts/ui/ui_theme.gd")
const DOT_TEX := preload("res://assets/fx/breeze_particle.png")

const LINES := [
	"İnsan bazen düşerken değil, durduğunda fark eder.",
	"Bir uğultu diner. Yağmurun cama vuruşu bile uzaklaşır.",
	"Geriye ne bir isim kalır, ne bir ağırlık...",
	"Yalnızca karanlığın içinde kıpırdayan ince bir esinti.",
]

var is_playing := false

var _bg: ColorRect
var _dust: CPUParticles2D
var _line_lbl: Label
var _hint_lbl: Label
var _advance_req := false
var _grace := 0.0


func _ready() -> void:
	layer = 14
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false


func _build() -> void:
	_bg = ColorRect.new()
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.color = Color(0.015, 0.015, 0.028, 1.0)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)

	_dust = CPUParticles2D.new()
	_dust.texture = DOT_TEX
	_dust.position = Vector2(960, 540)
	_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_dust.emission_rect_extents = Vector2(960, 540)
	_dust.amount = 45
	_dust.lifetime = 9.0
	_dust.preprocess = 4.0
	_dust.direction = Vector2(1.0, -0.25)
	_dust.spread = 35.0
	_dust.gravity = Vector2.ZERO
	_dust.initial_velocity_min = 10.0
	_dust.initial_velocity_max = 28.0
	_dust.scale_amount_min = 0.14
	_dust.scale_amount_max = 0.36
	_dust.color = Color(0.95, 0.86, 0.62, 0.38)
	var add_m := CanvasItemMaterial.new()
	add_m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_dust.material = add_m
	_dust.emitting = false
	add_child(_dust)

	_line_lbl = Label.new()
	_line_lbl.anchor_left = 0.5
	_line_lbl.anchor_right = 0.5
	_line_lbl.anchor_top = 0.5
	_line_lbl.anchor_bottom = 0.5
	_line_lbl.offset_left = -640.0
	_line_lbl.offset_top = -90.0
	_line_lbl.offset_right = 640.0
	_line_lbl.offset_bottom = 90.0
	_line_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_line_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line_lbl.add_theme_font_override("font", UI.serif_italic())
	_line_lbl.add_theme_font_size_override("font_size", 42)
	_line_lbl.add_theme_color_override("font_color", Color(0.95, 0.90, 0.82))
	_line_lbl.modulate.a = 0.0
	add_child(_line_lbl)

	_hint_lbl = Label.new()
	_hint_lbl.text = "◆  [Space]"
	_hint_lbl.anchor_left = 1.0
	_hint_lbl.anchor_right = 1.0
	_hint_lbl.anchor_top = 1.0
	_hint_lbl.anchor_bottom = 1.0
	_hint_lbl.offset_left = -220.0
	_hint_lbl.offset_top = -64.0
	_hint_lbl.offset_right = -44.0
	_hint_lbl.offset_bottom = -28.0
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_lbl.add_theme_font_override("font", UI.sans())
	_hint_lbl.add_theme_font_size_override("font_size", 18)
	_hint_lbl.add_theme_color_override("font_color", Color(0.90, 0.85, 0.76, 0.42))
	add_child(_hint_lbl)


func play(intro_eyes: CanvasLayer) -> void:
	is_playing = true
	visible = true
	_bg.color.a = 1.0
	_dust.emitting = true
	Audio.play_ambience("wind_loop", 2.0)

	for i in LINES.size():
		_line_lbl.text = LINES[i]
		var tw_in := create_tween()
		tw_in.tween_property(_line_lbl, "modulate:a", 1.0, 0.85).set_trans(Tween.TRANS_SINE)
		await tw_in.finished
		await _wait_or_advance(3.4)
		var tw_out := create_tween()
		tw_out.tween_property(_line_lbl, "modulate:a", 0.0, 0.65).set_trans(Tween.TRANS_SINE)
		await tw_out.finished

	_dust.emitting = false
	_hint_lbl.visible = false
	is_playing = false

	# Hand directly to eyelids opening while fading prologue backdrop smoothly
	var tw_bg := create_tween()
	tw_bg.tween_property(_bg, "color:a", 0.0, 0.4)
	if intro_eyes:
		await intro_eyes.play()
	visible = false
	finished.emit()


func advance() -> void:
	if is_playing and _grace <= 0.0:
		_advance_req = true


func _wait_or_advance(seconds: float) -> void:
	_advance_req = false
	_grace = 0.25
	var t := 0.0
	while t < seconds and not _advance_req:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		_grace = maxf(0.0, _grace - dt)
	_advance_req = false


func _unhandled_input(event: InputEvent) -> void:
	if is_playing and event.is_action_pressed("skip_dialog") and not event.is_echo():
		get_viewport().set_input_as_handled()
		advance()
