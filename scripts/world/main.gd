extends Node2D
## Main scene flow: eyes open -> breeze appears -> archangel -> memories -> ending (docs/STORY.md).
## Memories/archangel are placed in main.tscn; their X positions define the path.

signal intro_finished

const CAMERA_Y := -150.0
## Where the breeze stops after the archangel (path end).
const END_X := 37000.0

## Skip the eye-opening intro (handy while testing).
@export var skip_intro := false

@onready var player: CharacterBody2D = $Entities/Player
@onready var archangel: Node2D = $Entities/Archangel
@onready var breeze: Node2D = $Breeze
@onready var wisp_trail: Node2D = $WispTrail
@onready var camera: Camera2D = $Camera
@onready var intro: CanvasLayer = $IntroEyes
@onready var flash_rect: ColorRect = $HUD/Flash
@onready var big_bg: ColorRect = $HUD/BigBG
@onready var big_text: Label = $HUD/BigText
@onready var ghost_spawner: Node = $GhostSpawner
@onready var ending: Node = $Ending
@onready var end_trigger: Area2D = $EndTrigger

var _ended := false
## World x the camera is pinned to while a memory plays (NAN = follow the player).
var _focus_x := NAN


func _ready() -> void:
	add_to_group("screen_flash")
	add_to_group("screen_text")
	add_to_group("camera_focus")
	wisp_trail.anchor = player.get_node("WispAnchor")
	ghost_spawner.player = player
	ghost_spawner.container = $Entities
	ending.main = self
	ending.player = player
	archangel.talked.connect(_on_archangel_talked)
	end_trigger.body_entered.connect(_on_end_reached)
	camera.global_position = Vector2(player.global_position.x, CAMERA_Y)
	camera.reset_smoothing()

	player.lock()
	if skip_intro:
		intro.visible = false
	else:
		await Cutscene.play(&"intro")
		await intro.play()
	player.unlock()
	Audio.play_music("void", 2.0)
	Audio.play_ambience("wind_loop", 2.0)
	breeze.max_x = archangel.global_position.x - 260.0
	breeze.appear(player.global_position + Vector2(260, -140), player)
	intro_finished.emit()


func _process(_delta: float) -> void:
	var x := player.global_position.x if is_nan(_focus_x) else _focus_x
	camera.global_position = Vector2(x, CAMERA_Y)


## Group "camera_focus": memories pin the camera on their stage while they play.
func set_focus(x: float) -> void:
	_focus_x = x


func clear_focus() -> void:
	_focus_x = NAN


func _on_archangel_talked() -> void:
	breeze.max_x = END_X + 300.0


## Called through group "screen_flash" (e.g. crash memory redeem).
func flash(color: Color = Color.WHITE) -> void:
	flash_rect.color = color
	flash_rect.color.a = 1.0
	create_tween().tween_property(flash_rect, "color:a", 0.0, 1.4).set_ease(Tween.EASE_IN)


## Called through group "screen_flash" by ghosts on touch: short dark double flicker.
func dark_flicker() -> void:
	flash_rect.color = Color(0, 0, 0, 0.75)
	var tw := create_tween()
	tw.tween_property(flash_rect, "color:a", 0.1, 0.07)
	tw.tween_property(flash_rect, "color:a", 0.6, 0.06)
	tw.tween_property(flash_rect, "color:a", 0.0, 0.3)


## Called through group "screen_text" by memories ([EKRAN] lines): big centered text.
func show_big_text(text: String, seconds: float = 2.2) -> void:
	big_text.text = text
	big_text.modulate.a = 0.0
	big_bg.modulate.a = 0.0
	big_text.visible = true
	big_bg.visible = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(big_text, "modulate:a", 1.0, 0.25)
	tw.tween_property(big_bg, "modulate:a", 1.0, 0.25)
	await tw.finished
	await get_tree().create_timer(seconds).timeout
	tw = create_tween().set_parallel(true)
	tw.tween_property(big_text, "modulate:a", 0.0, 0.4)
	tw.tween_property(big_bg, "modulate:a", 0.0, 0.4)
	await tw.finished
	big_text.visible = false
	big_bg.visible = false


## End of the path: ending decided by counts (ending.gd).
func _on_end_reached(body: Node2D) -> void:
	if _ended or not body.is_in_group("player"):
		return
	_ended = true
	print("END reached: yellow=%d black=%d results=%s" % [
		GameState.yellow_count, GameState.black_count, GameState.memory_results])
	ending.play()
