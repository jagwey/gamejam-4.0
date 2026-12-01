extends Node2D
## Long-walk dressing for the path (docs/PLAN.md §4): flying void fragments, whispered
## Turkish lines that fade in by distance, and ghost waves between memories (only after a
## redeemed memory). Reads the archangel / memory X positions from main.tscn.

const Strip := preload("res://scripts/util/sprite_strip.gd")
const FRAG_PATH := "res://assets/env/void_fragments.png"
const FRAG_FRAME := Vector2(256, 256)
const FRAG_COUNT := 70
const WHISPER_Y := -430.0
const WHISPER_RANGE := 900.0

## Whispers per segment: [before archangel], [archangel -> mem1], ... [mem4 -> end].
const WHISPERS := [
	["Neredeyim?", "Hafifim... çok hafif."],
	["Bir kedinin miyavlaması... nereden geliyor?", "Ne kadar küçüktün...",
		"Kimse hatırlamaz sanıyorsun. Ama hepsi burada."],
	["Bazı sözler yırtılan kâğıttan da çabuk dağılır.", "Ya bir kez olsun dönüp baksaydın?",
		"O kız hâlâ o sırada oturuyor mu?"],
	["Gülüşler... boğuk bir müzik...", "Bir telefon çalıyor. Kimin?",
		"Anneler hep son kez aradıklarını bilmez."],
	["Yağmur başladı.", "Direksiyon... şişe... hız.", "Yanındaki kimdi? Hatırla."],
	["Yol bitiyor.", "Taşıdığın her hüzme bir ağırlık ya da bir kanat.", "Esinti seni bekliyor."],
]

## Off in the smoke test (waves would slow the automated walk).
@export var waves_enabled := true
@export var end_x := 37000.0

var _player: Node2D
var _frags: Array[Sprite2D] = []
var _frag_speed: Array[float] = []
var _whispers: Array[Label] = []
## [x, previous memory id] — a wave fires once when the player passes x.
var _waves: Array = []
var _whisper_cd := 0.0


func _ready() -> void:
	z_index = -8
	_build.call_deferred()


func _build() -> void:
	var main := get_parent()
	_player = main.get_node_or_null("Entities/Player")
	var marks: Array[float] = [0.0]
	var angel := main.get_node_or_null("Entities/Archangel")
	marks.append(angel.global_position.x if angel else 2600.0)
	var mems: Array = []
	var mem_root := main.get_node_or_null("Memories")
	if mem_root:
		mems = mem_root.get_children()
		mems.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	for m in mems:
		marks.append(m.global_position.x)
	marks.append(end_x)
	_build_fragments()
	# whispers spread through each segment; waves at segment midpoints after a memory
	for seg in mini(WHISPERS.size(), marks.size() - 1):
		var a := marks[seg] + 700.0
		var b := marks[seg + 1] - 1100.0
		var lines: Array = WHISPERS[seg]
		for i in lines.size():
			var x := lerpf(a, b, (i + 0.5) / lines.size())
			_add_whisper(lines[i], x)
		if seg >= 2 and seg - 2 < mems.size():
			var prev = mems[seg - 2]
			_waves.append([(marks[seg] + marks[seg + 1]) * 0.5, prev.data.id if prev.get("data") else &""])


func _build_fragments() -> void:
	var tex := Strip.load_tex(FRAG_PATH)
	if tex == null:
		return
	var n := maxi(1, Strip.frame_count(tex, FRAG_FRAME))
	for i in FRAG_COUNT:
		var s := Sprite2D.new()
		s.texture = tex
		s.hframes = n
		s.frame = randi() % n
		var fg := i % 7 == 0  # a few blurry ones pass in front of the lane
		s.position = Vector2(randf_range(-400.0, end_x + 400.0),
			randf_range(170.0, 260.0) if fg else randf_range(-650.0, -200.0))
		var sc := randf_range(0.5, 0.9) if fg else randf_range(0.18, 0.45)
		s.scale = Vector2.ONE * sc * Strip.native_scale(tex, FRAG_FRAME)
		s.rotation = randf() * TAU
		s.modulate = Color(0.75, 0.75, 0.9, 0.35) if fg else Color(0.8, 0.8, 0.95, randf_range(0.35, 0.7))
		s.z_index = 6 if fg else 0
		s.z_as_relative = false if fg else true
		add_child(s)
		_frags.append(s)
		_frag_speed.append(randf_range(-30.0, 30.0))


func _add_whisper(text: String, x: float) -> void:
	var l := Label.new()
	l.text = text
	l.size = Vector2(900, 60)
	l.position = Vector2(x - 450.0, WHISPER_Y + randf_range(-60.0, 60.0))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 34)
	l.add_theme_color_override("font_color", Color(0.85, 0.85, 1.0))
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	l.modulate.a = 0.0
	add_child(l)
	_whispers.append(l)


func _process(delta: float) -> void:
	if _player == null:
		return
	var px := _player.global_position.x
	for i in _frags.size():
		var f := _frags[i]
		f.rotation += _frag_speed[i] * 0.004 * delta
		f.position.y += sin(Time.get_ticks_msec() * 0.0005 + i) * 6.0 * delta
	_whisper_cd = maxf(0.0, _whisper_cd - delta)
	for l in _whispers:
		var d := absf(l.position.x + 450.0 - px)
		var a := clampf(1.0 - d / WHISPER_RANGE, 0.0, 1.0)
		l.modulate.a = a * a * 0.85
		if a > 0.85 and not l.has_meta("heard") and _whisper_cd <= 0.0:
			l.set_meta("heard", true)
			_whisper_cd = 2.0
			Audio.play_sfx("whisper", -10.0, randf_range(0.9, 1.1))
	for w in _waves:
		if w.size() == 2 and px >= w[0]:
			w.append(true)
			if waves_enabled and GameState.memory_results.get(w[1], false):
				get_tree().call_group("ghost_spawner", "queue_ghosts", 2)
