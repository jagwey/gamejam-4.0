class_name Ghost3D
extends Node3D
## 3D Conscience Shadow drifting down Anılar Koridoru.
## Gently whispers regrets and dissolves peacefully into golden dust in 2 Esinti pulses.

const GHOST_TEX := "res://assets/enemies/ghost_float.png"
const TOUCH_RADIUS := 1.15
const CHASE_SPEED := 2.4

const WHISPERS := [
	"Neden sustun?",
	"Geri dönemezsin...",
	"Unuttun mu sanıyorsun?",
	"Sadece kendinden kaçtın.",
]

var hp := 2
var player: Node3D
var _visual: Node3D
var _spr: Sprite3D
var _orb: Node3D
var _lbl: Label3D
var _t := 0.0
var _touch_cd := 0.0
var _whisper_t := 2.4
var _dying := false


func _ready() -> void:
	add_to_group("ghosts")
	_visual = MatLib3D.make_sprite3d(GHOST_TEX, Vector2(256, 320), 1.85, 5.0, false, true)
	add_child(_visual)
	_spr = _visual.get_node("Sprite3D") as Sprite3D
	if _spr:
		_spr.modulate = Color(0.68, 0.56, 0.88, 0.82)

	# Blue/shadow orb visible even from Overhead Spirit-Sight view!
	_orb = MatLib3D.make_spirit_orb(false, 0.22)
	_orb.position = Vector3(0, 2.05, 0)
	add_child(_orb)

	_lbl = Label3D.new()
	_lbl.position = Vector3(0, 2.35, 0)
	_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_lbl.pixel_size = 0.0045
	_lbl.font_size = 32
	_lbl.modulate = Color(0.84, 0.72, 0.96, 0.0)
	_lbl.outline_size = 8
	_lbl.outline_modulate = Color(0.02, 0.02, 0.04, 0.92)
	_lbl.no_depth_test = true
	_lbl.render_priority = 10
	add_child(_lbl)
	Audio.play_sfx("ghost_moan", -16.0)


func _process(delta: float) -> void:
	if _dying:
		return
	var in_wind := bool(player and is_instance_valid(player) and player.get("wind_active"))
	var slow := 0.36 if in_wind else 1.0
	_t += delta
	_touch_cd = maxf(0.0, _touch_cd - delta * slow)
	_whisper_t -= delta * slow

	if _spr:
		_spr.position.y = 0.15 + sin(_t * 2.5) * 0.14
		if _spr.hframes > 1:
			_spr.frame = int(_t * 5.0) % _spr.hframes

	if _whisper_t <= 0.0:
		_whisper_t = randf_range(4.0, 6.5)
		_lbl.text = WHISPERS[randi() % WHISPERS.size()]
		var tw := _lbl.create_tween()
		tw.tween_property(_lbl, "modulate:a", 0.92, 0.35)
		tw.tween_interval(1.9)
		tw.tween_property(_lbl, "modulate:a", 0.0, 0.45)

	if player == null or not is_instance_valid(player):
		return
	if Dialog.is_open or (player.has_method("is_locked") and player.is_locked()):
		return

	var to_p := player.global_position - global_position
	to_p.y = 0.0
	var dist := to_p.length()
	if dist > 0.1:
		var dir := to_p / dist
		global_position += dir * CHASE_SPEED * slow * delta
		if _spr:
			_spr.flip_h = dir.x < 0.0

	if not in_wind and dist <= TOUCH_RADIUS and _touch_cd <= 0.0:
		_touch_cd = 1.4
		Audio.play_sfx("hit", -6.0)
		var push := (-to_p / maxf(dist, 0.1)) * 6.5
		if player.has_method("knockback"):
			player.knockback(Vector2(-push.x, -push.z))
		if player.has_method("set_expression"):
			player.set_expression(&"surprised", 1.1)
		if player.has_method("add_camera_shake"):
			player.add_camera_shake(0.18)


func take_hit(dmg: int, from: Node = null) -> void:
	if _dying:
		return
	hp -= dmg
	Audio.play_sfx("wisp_chime" if hp <= 0 else "hit", -7.0, 1.15 if hp <= 0 else 0.88)
	if from is Node3D:
		var away := global_position - (from as Node3D).global_position
		away.y = 0.0
		if away.length() > 0.05:
			global_position += away.normalized() * 1.15
	if _spr:
		var flash_col := Color(1.0, 0.96, 0.65, 1.0) if hp <= 0 else Color(1.0, 0.95, 0.80, 0.95)
		var tw := _spr.create_tween()
		tw.tween_property(_spr, "modulate", flash_col, 0.10)
		tw.tween_property(_spr, "modulate", Color(0.68, 0.56, 0.88, 0.82), 0.18)
	if _visual and hp > 0:
		var stw := _visual.create_tween()
		stw.tween_property(_visual, "scale", Vector3(1.16, 0.90, 1.16), 0.07)
		stw.tween_property(_visual, "scale", Vector3.ONE, 0.14)
	if hp <= 0:
		vanish()


func vanish() -> void:
	if _dying:
		return
	_dying = true
	remove_from_group("ghosts")
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "position:y", position.y + 1.2, 0.48).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "scale", Vector3.ONE * 0.05, 0.48)
	await tw.finished
	queue_free()
