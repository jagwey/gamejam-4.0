extends "res://scripts/minigames/minigame.gd"
## Telefon: push through the swaying chibi bar silhouettes while bar music muffles;
## answering the phone silences the bar into a single warm spotlight.

const CROWD_PATH := "res://assets/memories/call/crowd.png"
const CROWD_FRAME := Vector2(256, 384)
const RING_EVERY := 4.5
const SHOVE := 520.0
const TOUCH := 75.0
const CROWD_LINES := ["Nereye gidiyorsun?!", "Bir kadeh daha!", "Telefonu boş ver!"]

var phone_pos := Vector2(690, 30)
var crowd: Array[AnimatedSprite2D] = []
var rings := 1

var _base: Array[Vector2] = []
var _t := 0.0
var _ring_t := 0.0
var _shove_cd := 0.0
var _msg_i := 0


func _setup() -> void:
	var phone: Node2D = memory.get_actor("phone")
	if phone:
		phone_pos = phone.position + Vector2(0, 10)
	var xs := [-380.0, -170.0, 40.0, 250.0, 450.0]
	for i in xs.size():
		var pos := Vector2(xs[i], 20.0 + (i % 3) * 50.0)
		var d := make_sprite(CROWD_PATH, CROWD_FRAME, pos, 0.5, randf_range(4.0, 6.5))
		d.modulate = Color(0.88, 0.82, 0.94, 0.92)
		d.flip_h = i % 2 == 0
		crowd.append(d)
		_base.append(pos)
	make_glow(phone_pos + Vector2(0, -20), Color(1, 0.8, 0.45, 0.7), 0.55)
	Audio.set_music_muffled(true, 0.6)
	Audio.play_sfx("phone_vibrate")
	Audio.play_sfx("crowd_laugh", -6.0)
	_update_hint()


func _tick(delta: float) -> void:
	_t += delta
	_shove_cd = maxf(0.0, _shove_cd - delta)
	if rings < 3:
		_ring_t += delta
		if _ring_t >= RING_EVERY:
			_ring_t = 0.0
			rings += 1
			Audio.play_sfx("phone_vibrate")
			_update_hint()
	var me := player_local()
	for i in crowd.size():
		var d := crowd[i]
		d.position = _base[i] + Vector2(sin(_t * 1.4 + i * 1.7) * 70.0, sin(_t * 0.9 + i) * 55.0)
		d.position.y = clampf(d.position.y, 0.0, 140.0)
		if _shove_cd <= 0.0 and absf(d.position.x - me.x) < TOUCH and absf(d.position.y - me.y) < 45.0:
			_shove_cd = 0.65
			if player.has_method("knockback"):
				player.knockback(Vector2(-SHOVE, randf_range(-120, 120)))
			SpeechBubble.say(d, Vector2(0, -195), CROWD_LINES[_msg_i % CROWD_LINES.size()],
				SpeechBubble.Style.SPIRIT, 2.0)
			_msg_i += 1


func _on_interact() -> void:
	if near(phone_pos, 125.0):
		Audio.play_sfx("ui_select")
		Audio.set_music_muffled(false, 0.2)
		Audio.stop_music(0.45)
		set_hint("Telefonu açtın...")
		await get_tree().create_timer(0.6).timeout
		finish()
	else:
		SpeechBubble.say(player, Vector2(0, -210), "Masadaki telefona yetişmeliyim!", SpeechBubble.Style.SPIRIT, 2.0)


func _update_hint() -> void:
	bar.visible = true
	bar.value = float(rings) / 3.0
	set_hint("Kalabalığı yar, telefona ulaş ve [E] ile aç   (Çalıyor %d/3)" % rings)
