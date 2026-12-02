class_name Ghost3D
extends Node3D
## 3D Conscience Shadow drifting down Anılar Koridoru.
## Features:
##   - Hand-drawn ghost_float.png + subtle dark shadow aura (no generic blue egg orb!)
##   - RubikGlitch-Regular whisper text with synchronized espresso outline & Dialog fade-out
##   - Overhead Spirit-Sight clue_ring target reticle
##   - Telegraph shudder before dash lunge + ink smoke_puff & ink_spark_star vanish burst

const UI := preload("res://scripts/ui/ui_theme.gd")
const GHOST_TEX := "res://assets/enemies/ghost_float.png"
const RING_TEX := "res://assets/fx/clue_ring.png"
const AURA_TEX := "res://assets/fx/glow_soft.png"
const SMOKE_TEX := "res://assets/fx/smoke_puff.png"
const SPARK_TEX := "res://assets/fx/ink_spark_star.png"

const TOUCH_RADIUS := 1.15
const CHASE_SPEED := 2.4
const BASE_TINT := Color(0.68, 0.56, 0.88, 0.86)
const TELEGRAPH_TINT := Color(0.95, 0.62, 0.78, 0.96)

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
var _aura: Sprite3D
var _target_ring: Sprite3D
var _lbl: Label3D
var _whisper_tween: Tween
var _t := 0.0
var _touch_cd := 0.0
var _whisper_t := 2.4
var _dash_cd := 2.8
var _telegraph_t := 0.0
var _dash_t := 0.0
var _dash_dir := Vector3.ZERO
var _dying := false


func _ready() -> void:
	add_to_group("ghosts")
	_visual = MatLib3D.make_sprite3d(GHOST_TEX, Vector2(256, 320), 1.85, 5.0, false, true)
	add_child(_visual)
	_spr = _visual.get_node("Sprite3D") as Sprite3D
	if _spr:
		_spr.modulate = BASE_TINT

	# Subtle dark plum aura under the spirit silhouette (zero glowing blue egg orb!)
	var aura_tex := MatLib3D._tex(AURA_TEX)
	if aura_tex:
		_aura = Sprite3D.new()
		_aura.name = "DarkAura"
		_aura.texture = aura_tex
		_aura.pixel_size = 0.0085
		_aura.position = Vector3(0.0, 0.95, -0.05)
		_aura.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		_aura.shaded = false
		_aura.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_aura.modulate = Color(0.16, 0.10, 0.24, 0.42)
		_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_aura.render_priority = -1
		_visual.add_child(_aura)

	# Overhead Spirit-Sight target ring (hidden in normal 3rd-person view)
	_target_ring = Sprite3D.new()
	_target_ring.name = "OverheadTargetRing"
	var ring_tex := MatLib3D._tex(RING_TEX)
	if ring_tex:
		_target_ring.texture = ring_tex
	_target_ring.pixel_size = 0.011
	_target_ring.position = Vector3(0.0, 0.08, 0.0)
	_target_ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_target_ring.modulate = Color(0.86, 0.62, 0.96, 0.88)
	_target_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_target_ring.no_depth_test = false
	_target_ring.render_priority = 3
	_target_ring.visible = false
	add_child(_target_ring)

	_lbl = Label3D.new()
	_lbl.position = Vector3(0.0, 2.35, 0.0)
	_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_lbl.pixel_size = 0.0045
	_lbl.font = UI.glitch()
	_lbl.font_size = 30
	_lbl.outline_size = 8
	_lbl.no_depth_test = true
	_lbl.render_priority = 10
	add_child(_lbl)
	_set_whisper_alpha(0.0)

	Audio.play_sfx("ghost_moan", -16.0)


func _set_whisper_alpha(a: float) -> void:
	if _lbl == null:
		return
	var clamped := clampf(a, 0.0, 1.0)
	_lbl.modulate = Color(0.95, 0.78, 0.84, clamped)
	_lbl.outline_modulate = Color(0.141, 0.094, 0.086, clamped * 0.94)
	_lbl.visible = clamped > 0.015


func _kill_whisper() -> void:
	if _whisper_tween and _whisper_tween.is_valid():
		_whisper_tween.kill()
	_whisper_tween = null
	_set_whisper_alpha(0.0)


func _process(delta: float) -> void:
	if _dying:
		return

	if Dialog.is_open:
		_kill_whisper()

	var in_wind := bool(player and is_instance_valid(player) and player.get("wind_active"))
	var overhead_on := bool(player and is_instance_valid(player) and player.get("overhead_active"))
	var slow := 0.36 if in_wind else 1.0
	_t += delta
	_touch_cd = maxf(0.0, _touch_cd - delta * slow)
	_dash_cd = maxf(0.0, _dash_cd - delta * slow)

	if _target_ring:
		_target_ring.visible = overhead_on and not _dying
		if _target_ring.visible:
			_target_ring.rotation.y = _t * 1.4
			var r_pulse := 1.0 + sin(_t * 4.2) * 0.08
			_target_ring.scale = Vector3.ONE * r_pulse

	if _spr:
		_spr.position.y = 0.15 + sin(_t * 2.5) * 0.14
		if _spr.hframes > 1:
			_spr.frame = int(_t * 5.0) % _spr.hframes

	var locked_ui: bool = bool(Dialog.is_open) or (player != null and is_instance_valid(player) and player.has_method("is_locked") and bool(player.is_locked()))
	if not locked_ui:
		_whisper_t -= delta * slow
		if _whisper_t <= 0.0:
			_whisper_t = randf_range(4.0, 6.5)
			if _whisper_tween and _whisper_tween.is_valid():
				_whisper_tween.kill()
			_lbl.text = WHISPERS[randi() % WHISPERS.size()]
			_whisper_tween = create_tween()
			_whisper_tween.tween_method(_set_whisper_alpha, 0.0, 0.94, 0.35)
			_whisper_tween.tween_interval(1.9)
			_whisper_tween.tween_method(_set_whisper_alpha, 0.94, 0.0, 0.45)

	if player == null or not is_instance_valid(player) or locked_ui:
		return

	var to_p := player.global_position - global_position
	to_p.y = 0.0
	var dist := to_p.length()

	if _telegraph_t > 0.0:
		_telegraph_t -= delta * slow
		if _visual:
			_visual.position.x = sin(_t * 58.0) * 0.09
		if _spr:
			_spr.modulate = TELEGRAPH_TINT
		if _telegraph_t <= 0.0:
			_dash_t = 0.24
			_dash_cd = randf_range(3.2, 4.6)
			if _visual:
				_visual.position.x = 0.0
	elif _dash_t > 0.0:
		_dash_t -= delta * slow
		global_position += _dash_dir * (CHASE_SPEED * 2.45) * slow * delta
		global_position.x = clampf(global_position.x, -4.35, 4.35)
		if _spr:
			_spr.modulate = _spr.modulate.lerp(BASE_TINT, delta * 8.0)
	else:
		if _visual:
			_visual.position.x = lerpf(_visual.position.x, 0.0, delta * 14.0)
		if _spr:
			_spr.modulate = _spr.modulate.lerp(BASE_TINT, delta * 6.0)
		if dist > 0.1:
			var dir := to_p / dist
			if not in_wind and _dash_cd <= 0.0 and dist > 1.75 and dist < 5.4:
				_telegraph_t = 0.42
				_dash_dir = dir
				if _spr:
					_spr.flip_h = dir.x < 0.0
			else:
				global_position += dir * CHASE_SPEED * slow * delta
				global_position.x = clampf(global_position.x, -4.35, 4.35)
				if _spr:
					_spr.flip_h = dir.x < 0.0

	if not in_wind and dist <= TOUCH_RADIUS and _touch_cd <= 0.0:
		_touch_cd = 1.4
		# v3.6: touching a shade costs one spirit spark (player handles i-frames/flash/shake)
		var landed: bool = player.has_method("take_damage") and player.take_damage(1, self)
		if not landed:
			var push := (-to_p / maxf(dist, 0.1)) * 4.0
			if player.has_method("knockback"):
				player.knockback(Vector2(-push.x, -push.z))


## v3.6: Esinti's call bursts shades away from the spirit (defence, no damage).
func repel(from_pos: Vector3, dist_push: float = 2.6) -> void:
	if _dying:
		return
	var away := global_position - from_pos
	away.y = 0.0
	if away.length() < 0.05:
		away = Vector3(randf_range(-1.0, 1.0), 0.0, -1.0)
	_telegraph_t = 0.0
	_dash_t = 0.0
	_dash_cd = maxf(_dash_cd, 1.6)
	_touch_cd = maxf(_touch_cd, 0.9)
	var target := global_position + away.normalized() * dist_push
	target.x = clampf(target.x, -4.35, 4.35)
	var tw := create_tween()
	tw.tween_property(self, "global_position", target, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _spr:
		var ft := _spr.create_tween()
		ft.tween_property(_spr, "modulate", Color(0.85, 0.92, 1.0, 0.6), 0.1)
		ft.tween_property(_spr, "modulate", BASE_TINT, 0.3)


func take_hit(dmg: int, from: Node = null) -> void:
	if _dying:
		return
	hp -= dmg
	_telegraph_t = 0.0
	_dash_t = 0.0
	if _visual:
		_visual.position.x = 0.0
	Audio.play_sfx("wisp_chime" if hp <= 0 else "hit", -7.0, 1.15 if hp <= 0 else 0.88)
	if from is Node3D:
		var away := global_position - (from as Node3D).global_position
		away.y = 0.0
		if away.length() > 0.05:
			global_position += away.normalized() * 1.15
			global_position.x = clampf(global_position.x, -4.35, 4.35)
	if _spr:
		var flash_col := Color(1.0, 0.96, 0.65, 1.0) if hp <= 0 else Color(1.0, 0.95, 0.80, 0.95)
		var tw := _spr.create_tween()
		tw.tween_property(_spr, "modulate", flash_col, 0.10)
		tw.tween_property(_spr, "modulate", BASE_TINT, 0.18)
	if _visual and hp > 0:
		var stw := _visual.create_tween()
		stw.tween_property(_visual, "scale", Vector3(1.16, 0.90, 1.16), 0.07)
		stw.tween_property(_visual, "scale", Vector3.ONE, 0.14)
	if hp <= 0:
		vanish()


func _spawn_vanish_puff(tex_path: String, quad_size: float, tint: Color, count: int, speed_max: float, grav_y: float) -> void:
	var host := get_parent() if get_parent() else self
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = count
	p.lifetime = 0.55
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.34
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 170.0
	p.gravity = Vector3(0.0, grav_y, 0.0)
	p.initial_velocity_min = speed_max * 0.45
	p.initial_velocity_max = speed_max
	var qm := QuadMesh.new()
	qm.size = Vector2(quad_size, quad_size)
	p.mesh = qm
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.material_override = MatLib3D.make_ink_particle_mat(tex_path, tint)
	host.add_child(p)
	p.global_position = global_position + Vector3(0.0, 1.05, 0.0)
	p.emitting = true
	var tw := p.create_tween()
	tw.tween_interval(0.75)
	tw.tween_callback(p.queue_free)


func vanish() -> void:
	if _dying:
		return
	_dying = true
	remove_from_group("ghosts")
	_kill_whisper()
	if _target_ring:
		_target_ring.visible = false
	_spawn_vanish_puff(SMOKE_TEX, 0.44, Color(0.76, 0.72, 0.84, 0.82), 10, 1.9, 0.35)
	_spawn_vanish_puff(SPARK_TEX, 0.22, Color(1.0, 0.90, 0.52, 0.96), 12, 3.4, -0.8)

	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "position:y", position.y + 1.2, 0.48).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "scale", Vector3.ONE * 0.05, 0.48)
	if _spr:
		tw.tween_property(_spr, "modulate:a", 0.0, 0.42)
	await tw.finished
	queue_free()
