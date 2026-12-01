extends Node2D
## Corridor dressing for Anılar Koridoru (END_X = 14800):
## hand-drawn void fragments, literary Turkish whispers fading in by proximity,
## reactive ambient corridor tint, and ghost waves after redeemed doors.

const Strip := preload("res://scripts/util/sprite_strip.gd")
const UI := preload("res://scripts/ui/ui_theme.gd")
const FRAG_PATH := "res://assets/env/void_fragments.png"
const FRAG_FRAME := Vector2(256, 256)
const FRAG_COUNT := 48
const WHISPER_Y := -380.0
const WHISPER_RANGE := 680.0

## Whispers per corridor segment: [before angel], [angel -> door1], [door1 -> door2], ... [door4 -> end].
const WHISPERS := [
	["Adım neydi?", "Hava bu kadar sessizken insan kendi nefesini bile duymuyor."],
	["Bir kedinin miyavlaması... neden bu kadar yakın?", "Küçük ellerinle bile başını çevirebilmiştin."],
	["Yırtılan kâğıt susar ama utancı kalır.", "Bazen tek bir tebessümü esirgemek bir ömrü kırar."],
	["Boğuk bir müzik, titreşen bir telefon...", "Anneler her aradıklarında son kez olabileceğini bilmez."],
	["Yağmur camlara vuruyor.", "Kendi canını kurtarmak için kimi geride bıraktın?"],
	["Su duruluyor.", "Taşıdığın her hüzme ya omuzlarına bir kanat olur, ya ayaklarına bir düğüm."],
]

@export var waves_enabled := true
@export var end_x := 14800.0

var _player: Node2D
var _frags: Array[Sprite2D] = []
var _frag_speed: Array[float] = []
var _whispers: Array[Label] = []
var _waves: Array = []
var _whisper_cd := 0.0
var _floor_dust: Node2D
var _specks_mid: Node2D


func _ready() -> void:
	z_index = -8
	_build.call_deferred()


func _build() -> void:
	var main := get_parent()
	_player = main.get_node_or_null("Entities/Player")
	_floor_dust = main.get_node_or_null("Background/FloorDust")
	_specks_mid = main.get_node_or_null("Background/SpecksMid")

	var marks: Array[float] = [0.0]
	var angel := main.get_node_or_null("Entities/Archangel")
	marks.append(angel.global_position.x if angel else 1900.0)
	var mems: Array = []
	var mem_root := main.get_node_or_null("Memories")
	if mem_root:
		mems = mem_root.get_children()
		mems.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	for m in mems:
		marks.append(m.global_position.x)
	marks.append(end_x)

	_build_fragments()

	for seg in mini(WHISPERS.size(), marks.size() - 1):
		var a := marks[seg] + 380.0
		var b := marks[seg + 1] - 420.0
		if b <= a:
			b = a + 300.0
		var lines: Array = WHISPERS[seg]
		for i in lines.size():
			var x := lerpf(a, b, (i + 0.5) / lines.size())
			_add_whisper(lines[i], x)
		if seg >= 2 and seg - 2 < mems.size():
			var prev = mems[seg - 2]
			_waves.append([lerpf(marks[seg], marks[seg + 1], 0.55), prev.data.id if prev.get("data") else &""])


func _build_fragments() -> void:
	var tex := Strip.load_tex(FRAG_PATH)
	if tex == null:
		return
	var n := maxi(1, Strip.frame_count(tex, FRAG_FRAME))
	for i in FRAG_COUNT:
		var s := Sprite2D.new()
		s.texture = tex
		s.hframes = n
		s.frame = i % n
		var fg := i % 7 == 0
		s.position = Vector2(randf_range(-300.0, end_x + 300.0),
			randf_range(175.0, 260.0) if fg else randf_range(-580.0, -210.0))
		var sc := randf_range(0.45, 0.72) if fg else randf_range(0.18, 0.36)
		s.scale = Vector2.ONE * sc * Strip.native_scale(tex, FRAG_FRAME)
		s.rotation = randf() * TAU
		s.modulate = Color(0.85, 0.85, 0.94, 0.28) if fg else Color(0.88, 0.86, 0.92, randf_range(0.38, 0.65))
		s.z_index = 6 if fg else 0
		s.z_as_relative = false if fg else true
		add_child(s)
		_frags.append(s)
		_frag_speed.append(randf_range(-24.0, 24.0))


func _add_whisper(text: String, x: float) -> void:
	var l := Label.new()
	l.text = text
	l.size = Vector2(920, 72)
	l.position = Vector2(x - 460.0, WHISPER_Y + randf_range(-40.0, 40.0))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", UI.serif_italic())
	l.add_theme_font_size_override("font_size", 32)
	l.add_theme_color_override("font_color", Color(0.92, 0.89, 0.84))
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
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
		f.position.y += sin(Time.get_ticks_msec() * 0.0005 + i) * 5.0 * delta

	_whisper_cd = maxf(0.0, _whisper_cd - delta)
	for l in _whispers:
		var d := absf(l.position.x + 460.0 - px)
		var a := clampf(1.0 - d / WHISPER_RANGE, 0.0, 1.0)
		l.modulate.a = a * a * 0.88
		if a > 0.82 and not l.has_meta("heard") and _whisper_cd <= 0.0:
			l.set_meta("heard", true)
			_whisper_cd = 2.4
			Audio.play_sfx("whisper", -12.0, randf_range(0.9, 1.1))

	# Subtle corridor tone shift as memories resolve
	var target_tint := Color(1.0, 1.0, 1.0)
	if GameState.yellow_count > GameState.black_count:
		target_tint = Color(1.06, 1.01, 0.90)
	elif GameState.black_count > GameState.yellow_count:
		target_tint = Color(0.86, 0.80, 0.96)
	if _specks_mid:
		_specks_mid.modulate = _specks_mid.modulate.lerp(target_tint, delta * 0.8)
	if _floor_dust:
		_floor_dust.modulate = _floor_dust.modulate.lerp(target_tint, delta * 0.8)

	for w in _waves:
		if w.size() == 2 and px >= w[0]:
			w.append(true)
			if waves_enabled and GameState.memory_results.get(w[1], false):
				get_tree().call_group("ghost_spawner", "queue_ghosts", 2)
