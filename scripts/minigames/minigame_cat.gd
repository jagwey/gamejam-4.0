extends "res://scripts/minigames/minigame.gd"
## Kedi: three spots glow (bin, shelf, steps); the milk bowl is hidden in one of them.
## Search with E, carry the bowl to the cat, E again. The cat follows weakly while you carry.

const BOWL_PATH := "res://assets/memories/cat/bowl.png"

## Search spots (relative to the memory) and which one hides the bowl.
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
	set_hint("Süt kâsesini bul: parlayan yerlere yaklaş, [E] ile ara")


func _tick(_delta: float) -> void:
	if has_bowl:
		_bowl.position = player_local() + Vector2(0, -210)
		if _cat:  # the cat drags itself after you
			var target_x := clampf(player_local().x + 140.0, -200.0, 760.0)
			_cat.position.x = move_toward(_cat.position.x, target_x, 40.0 * _delta)
			cat_pos = _cat.position


func _on_interact() -> void:
	if has_bowl:
		if near(cat_pos, 150.0):
			_deliver()
		else:
			pop_text("Kediye götür...", player_local() + Vector2(0, -260))
		return
	for i in spots.size():
		if near(spots[i], 130.0) and not searched[i]:
			_search(i)
			return
	pop_text("Burada bir şey yok.", player_local() + Vector2(0, -260))


func _search(i: int) -> void:
	searched[i] = true
	_glows[i].queue_free()
	Audio.play_sfx("paper_flutter", -6.0)
	if i != bowl_index:
		pop_text("Burada yok...", spots[i] + Vector2(0, -120))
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
	make_glow(cat_pos + Vector2(0, -40), Color(1, 0.8, 0.4, 0.6), 0.7)
	set_hint("Kâseyi buldun! Kediye götür ve [E]")


func _deliver() -> void:
	has_bowl = false
	_bowl.position = cat_pos + Vector2(-50, -10)
	Audio.play_sfx("lap_milk")
	pop_text("Mırr...", cat_pos + Vector2(0, -140), Color(1, 0.9, 0.6))
	await get_tree().create_timer(1.0).timeout
	finish()
