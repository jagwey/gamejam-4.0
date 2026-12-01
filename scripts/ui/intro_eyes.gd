extends CanvasLayer
## Opening "eyes opening" effect: black hold -> half-open -> blink -> fully open.
## Usage: await $IntroEyes.play()

signal finished

const SCREEN := Vector2(1920, 1080)
const LID_H := 700.0
const OVERLAP := 70.0  # feathered edges overlap at screen centre when closed

@onready var black: ColorRect = $Black
@onready var lid_top: TextureRect = $LidTop
@onready var lid_bottom: TextureRect = $LidBottom


func _ready() -> void:
	for lid in [lid_top, lid_bottom]:
		lid.size = Vector2(SCREEN.x, LID_H)
	_set_open(0.0)
	black.modulate.a = 1.0
	visible = true


## 0 = closed, 1 = fully open
func _set_open(amount: float) -> void:
	var closed_top := SCREEN.y * 0.5 - LID_H + OVERLAP
	var closed_bottom := SCREEN.y * 0.5 - OVERLAP
	lid_top.position = Vector2(0, lerpf(closed_top, -LID_H, amount))
	lid_bottom.position = Vector2(0, lerpf(closed_bottom, SCREEN.y, amount))


func play() -> void:
	var tw := create_tween()
	tw.tween_interval(1.2)
	tw.tween_property(black, "modulate:a", 0.0, 0.5)
	tw.tween_method(_set_open, 0.0, 0.22, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.3)
	tw.tween_method(_set_open, 0.22, 0.0, 0.25)
	tw.tween_interval(0.45)
	tw.tween_method(_set_open, 0.0, 1.0, 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw.finished
	visible = false
	finished.emit()
