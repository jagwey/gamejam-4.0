extends "res://scripts/minigames/minigame.gd"
## Mektup: collect the 6 wind-blown pieces across the classroom.
## Each collected piece reveals a genuine line from the girl's letter before they unite.

const PIECES_PATH := "res://assets/memories/letter/pieces.png"
const PIECE_FRAME := Vector2(128, 128)
const COUNT := 6
const PICK_RADIUS := 70.0
const FLEE_RADIUS := 220.0
const FLEE_SPEED := 150.0
const AREA := Rect2(-820, -40, 1640, 190)

const LETTER_FRAGMENTS := [
	"\"Sana bunu yüzüne bakarak söyleyemedim...\"",
	"\"Pencere kenarında sessizce oturduğunda...\"",
	"\"Herkes gülerken sen hep uzağa bakıyorsun.\"",
	"\"Yalnız olmadığını bil istedim.\"",
	"\"Eğer istersen okul çıkışı...\"",
	"\"...seninle biraz yürümek isterim.\"",
]

var pieces: Array[AnimatedSprite2D] = []
var collected := 0

var _vel: Array[Vector2] = []
var _t := 0.0


func _setup() -> void:
	for i in COUNT:
		var p := make_sprite(PIECES_PATH, PIECE_FRAME, Vector2(-100, -60), 0.42, 1.0, [i % 4])
		p.offset = Vector2.ZERO
		p.rotation = randf() * TAU
		pieces.append(p)
		var ang := -PI * 0.5 + (i - 2.5) * 0.45
		_vel.append(Vector2(cos(ang), sin(ang)) * randf_range(500, 700))
		var target := Vector2(randf_range(AREA.position.x + 80, AREA.end.x - 80), randf_range(10, 130))
		var tw := p.create_tween().set_parallel(true)
		tw.tween_property(p, "position", target, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "rotation", p.rotation + randf_range(-6, 6), 1.2)
	Audio.play_sfx("paper_flutter")
	bar.visible = true
	_update_hint()


func _tick(delta: float) -> void:
	_t += delta
	var me := player_local()
	for i in range(pieces.size() - 1, -1, -1):
		var p := pieces[i]
		var wind := Vector2(sin(_t * 0.7 + i) * 60.0, cos(_t * 1.1 + i * 2.0) * 25.0)
		var away := p.position - me
		var d := away.length()
		if d < FLEE_RADIUS and i % 2 == 0:
			wind += away / maxf(d, 1.0) * FLEE_SPEED
		p.position += wind * delta
		p.position.x = clampf(p.position.x, AREA.position.x, AREA.end.x)
		p.position.y = clampf(p.position.y, AREA.position.y, AREA.end.y)
		p.rotation += delta * (0.8 if i % 2 == 0 else -0.6)
		if p.position.distance_to(me + Vector2(0, -40)) < PICK_RADIUS or p.position.distance_to(me) < PICK_RADIUS:
			_collect(i)


func _collect(i: int) -> void:
	var p := pieces[i]
	pieces.remove_at(i)
	collected += 1
	Audio.play_sfx("paper_flutter", -4.0, 1.15)
	if collected - 1 < LETTER_FRAGMENTS.size():
		sub_note(LETTER_FRAGMENTS[collected - 1], 2.5)
	var tw := p.create_tween().set_parallel(true)
	tw.tween_property(p, "position", Vector2(0, -250), 0.5)
	tw.tween_property(p, "rotation", 0.0, 0.5)
	tw.tween_property(p, "scale", p.scale * 0.6, 0.5)
	_update_hint()
	if pieces.is_empty():
		_merge()


func _update_hint() -> void:
	bar.value = float(collected) / COUNT
	set_hint("Savrulan mektup parçalarını topla  (%d / %d)" % [collected, COUNT])


func _merge() -> void:
	set_hint("Satırlar yeniden birleşiyor...")
	await get_tree().create_timer(0.8).timeout
	var letter := make_sprite("res://assets/memories/letter/letter.png", Vector2(256, 192), Vector2(0, -200), 0.58, 1.0)
	letter.offset = Vector2.ZERO
	letter.modulate.a = 0.0
	letter.create_tween().tween_property(letter, "modulate:a", 1.0, 0.6)
	var glow := make_glow(Vector2(0, -200), Color(1, 0.85, 0.5, 0.9), 1.4)
	get_tree().call_group("screen_flash", "flash", Color(1, 0.95, 0.8))
	Audio.play_sfx("wisp_chime")
	await get_tree().create_timer(1.4).timeout
	glow.queue_free()
	finish()
