extends "res://scripts/minigames/minigame.gd"
## Kaza: the car is smoking, the truck's headlights come closer and the screen whitens.
## Phase 1: next to the car, hammer E (force the door, open the belt) until the bar is full.
## Phase 2: carry your wife (slow) to the roadside marker on the left. Cannot be lost: the
## white-out stops just short of full.

enum Phase { FORCE, CARRY }

const TRUCK_PATH := "res://assets/memories/crash/truck_lights.png"
const PRESS_GAIN := 0.08
const DECAY := 0.12
const MAX_WHITE := 0.7

var car_pos := Vector2(380, 40)
var road_pos := Vector2(-650, 60)
## 0..1 progress of phase 1.
var progress := 0.0
var phase: Phase = Phase.FORCE

var _white := 0.0
var _overlay: TextureRect
var _whiteout: ColorRect
var _carry: AnimatedSprite2D


func _setup() -> void:
	var car: Node2D = memory.get_actor("car")
	if car:
		car_pos = car.position + Vector2(-40, -20)
	make_glow(car_pos + Vector2(0, -60), Color(1, 0.7, 0.5, 0.45), 0.8)
	# headlights + white-out live on the mini-game HUD layer
	_overlay = TextureRect.new()
	_overlay.texture = Strip.load_tex(TRUCK_PATH)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_overlay.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.modulate.a = 0.0
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_overlay.material = add
	hud.add_child(_overlay)
	hud.move_child(_overlay, 0)
	_whiteout = ColorRect.new()
	_whiteout.color = Color(1, 1, 1, 0)
	_whiteout.size = Vector2(1920, 1080)
	_whiteout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_whiteout)
	hud.move_child(_whiteout, 1)
	bar.visible = true
	Audio.play_sfx("truck_horn", -8.0)
	set_hint("Arabanın yanına git, [E]'ye art arda bas: kapıyı zorla!")


func _tick(delta: float) -> void:
	_white = minf(MAX_WHITE, _white + delta * 0.012)
	_overlay.modulate.a = minf(1.0, _white * 1.4)
	_whiteout.color.a = _white * 0.75
	if phase == Phase.FORCE:
		progress = maxf(0.0, progress - DECAY * delta)
		bar.value = progress
	elif _carry:
		_carry.position = player_local() + Vector2(30, -30)
		if near(road_pos, 130.0):
			_drop()


func _on_interact() -> void:
	if phase != Phase.FORCE:
		return
	if not near(car_pos, 170.0):
		pop_text("Arabaya yaklaş!", player_local() + Vector2(0, -260))
		return
	progress = minf(1.0, progress + PRESS_GAIN)
	bar.value = progress
	Audio.play_sfx("door_force", -6.0, randf_range(0.9, 1.15))
	if progress >= 1.0:
		_start_carry()


func _start_carry() -> void:
	phase = Phase.CARRY
	bar.visible = false
	var wife: Node2D = memory.get_actor("wife")
	if wife:
		wife.hide()
	_carry = make_sprite("res://assets/memories/crash/wife_trapped.png", Vector2(256, 256),
		player_local(), 0.4, 2.0)
	if player.get("speed_mult") != null:
		player.speed_mult = 0.45
	make_glow(road_pos + Vector2(0, -40), Color(0.8, 0.9, 1.0, 0.6), 0.8)
	set_hint("Eşini taşı: yol kenarına (sola) götür!")


func _drop() -> void:
	phase = Phase.FORCE  # stops _tick carry logic
	set_process(false)
	_carry.queue_free()
	if player.get("speed_mult") != null:
		player.speed_mult = 1.0
	get_tree().call_group("screen_flash", "flash", Color.WHITE)
	Audio.play_sfx("car_crash", -4.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_overlay, "modulate:a", 0.0, 1.2)
	tw.tween_property(_whiteout, "color:a", 0.0, 1.2)
	await tw.finished
	finish()
