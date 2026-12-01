extends "res://scripts/minigames/minigame.gd"
## Kedi: find the milk bowl across three warm spots, carry it to the kitten
## while it weakly follows, and pour gently with cozy sunset bloom.

const BOWL_PATH := "res://assets/memories/cat/bowl.png"
const MISS_NOTES := [
	"Yalnızca eski gazeteler...",
	"Burada kırık bir saksı var.",
	"Boş bir konserve kutusu...",
]

var spots: Array[Vector2] = [Vector2(-430, 10), Vector2(80, 130), Vector2(760, 30)]
var bowl_index := 0
var searched: Array[bool] = [false, false, false]
var has_bowl := false
var cat_pos := Vector2(420, 70)

var _glows: Array[Sprite2D] = []
var _bowl: Sprite2D
var _cat: AnimatedSprite2D


func _setup() -> void:
	bowl_index = randi() % spots.size()
	_cat = memory.get_actor("cat")
	if _cat:
		cat_pos = _cat.position
	for p in spots:
		_glows.append(make_glow(p + Vector2(0, -40), Color(1, 0.85, 0.5, 0.55), 0.6))
	set_hint("Süt kâsesini bul: parlayan yerlere yaklaş ve [E] ile ara")


func _tick(_delta: float) -> void:
	if has_bowl:
		_bowl.position = player_local() + Vector2(0, -210)
		if _cat:
			var target_x := clampf(player_local().x + 140.0, -200.0, 760.0)
			_cat.position.x = move_toward(_cat.position.x, target_x, 42.0 * _delta)
			cat_pos = _cat.position


func _on_interact() -> void:
	if has_bowl:
		if near(cat_pos, 150.0):
			_deliver()
		else:
			SpeechBubble.say(player, Vector2(0, -210), "Kediye götürmeliyim...", SpeechBubble.Style.SPIRIT, 2.0)
		return
	for i in spots.size():
		if near(spots[i], 130.0) and not searched[i]:
			_search(i)
			return
	SpeechBubble.say(player, Vector2(0, -210), "Parlayan noktaların yanına bakayım.", SpeechBubble.Style.SPIRIT, 1.8)


func _search(i: int) -> void:
	searched[i] = true
	_glows[i].queue_free()
	Audio.play_sfx("paper_flutter", -6.0)
	if i != bowl_index:
		SpeechBubble.say(player, Vector2(0, -210), MISS_NOTES[i % MISS_NOTES.size()], SpeechBubble.Style.SPIRIT, 2.2)
		return
	has_bowl = true
	_bowl = Sprite2D.new()
	var tex := Strip.load_tex(BOWL_PATH)
	_bowl.texture = tex if tex else GLOW_TEX
	_bowl.scale = Vector2.ONE * 0.6
	_bowl.z_index = 3
	add_child(_bowl)
	for g in _glows:
		if is_instance_valid(g):
			g.queue_free()
	make_glow(cat_pos + Vector2(0, -40), Color(1, 0.82, 0.42, 0.65), 0.75)
	SpeechBubble.say(player, Vector2(0, -210), "İşte burada... hâlâ biraz süt kalmış.", SpeechBubble.Style.SPIRIT, 2.5)
	set_hint("Kâseyi kediye götür ve [E] ile önüne bırak")


func _deliver() -> void:
	has_bowl = false
	_bowl.position = cat_pos + Vector2(-50, -10)
	Audio.play_sfx("lap_milk")
	if _cat:
		SpeechBubble.say(_cat, Vector2(0, -110), "Mırr...", SpeechBubble.Style.WARM, 2.6)
	var atm := get_node_or_null("/root/Atmosphere")
	if atm:
		atm.set_mood(Color(1.12, 0.98, 0.82, 1.0), 0.34, 1.0)
	await get_tree().create_timer(1.2).timeout
	finish()
