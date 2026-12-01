extends Node2D
## Archangel (Baş Melek). Breathing idle strip + pulsing glow; when the player reaches the
## trigger it beats its wings (tween + feathers + sfx) and speaks its lines once.

signal talked

const Strip := preload("res://scripts/util/sprite_strip.gd")
const IDLE_PATH := "res://assets/npc/archangel_idle.png"
const IDLE_FRAME := Vector2(512, 768)
const FALLBACK_PATH := "res://assets/npc/archangel.png"
const DISPLAY_SCALE := 0.45
const FEATHER_TEX := preload("res://assets/fx/breeze_particle.png")

@export var speaker := "Baş Melek"
@export var lines: PackedStringArray = PackedStringArray([
	"Korkma. Artık acı yok, ağırlık yok.",
	"Bedenini geride bıraktın. Şimdi geriye sadece yaptıkların kaldı.",
	"Önünde uzun bir yol var. Yol boyunca hayatından anlar göreceksin.",
	"Bazıları seni utandıracak. Bazıları canını yakacak.",
	"Dümdüz ilerle. Bu yolculukta günahlarınla ve kötü ruhlarla karşılaşacaksın.",
	"Onlara dokunma. Geçmişi değiştirmeye kalkma. Sadece yürü.",
	"Esinti sana yolu gösterecek. Yolun sonunda seni ne beklediğini... yaptıkların belirleyecek.",
])

var _done := false
var _t := 0.0
var _base_scale := Vector2.ONE
var _feathers: CPUParticles2D
var _flapping := false

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var glow: Sprite2D = $Glow
@onready var trigger: Area2D = $Trigger


func _ready() -> void:
	if Strip.load_tex(IDLE_PATH):
		Strip.set_strip(sprite, IDLE_PATH, IDLE_FRAME, 4.0, true, DISPLAY_SCALE)
	else:
		var fb := Strip.load_tex(FALLBACK_PATH)
		Strip.set_strip(sprite, FALLBACK_PATH, fb.get_size() if fb else Vector2.ONE, 1.0, true, 1.0)
	_base_scale = sprite.scale
	_feathers = CPUParticles2D.new()
	_feathers.emitting = false
	_feathers.one_shot = true
	_feathers.amount = 28
	_feathers.lifetime = 2.4
	_feathers.explosiveness = 0.85
	_feathers.texture = FEATHER_TEX
	_feathers.position = Vector2(0, -200)
	_feathers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_feathers.emission_rect_extents = Vector2(160, 40)
	_feathers.direction = Vector2(0, -1)
	_feathers.spread = 80.0
	_feathers.initial_velocity_min = 80.0
	_feathers.initial_velocity_max = 220.0
	_feathers.gravity = Vector2(0, 60)
	_feathers.angular_velocity_min = -120.0
	_feathers.angular_velocity_max = 120.0
	_feathers.scale_amount_min = 0.4
	_feathers.scale_amount_max = 0.9
	_feathers.color = Color(1, 0.95, 0.8, 0.9)
	add_child(_feathers)
	trigger.body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_t += delta
	sprite.position.y = -20.0 + sin(_t * 1.2) * 8.0
	var breathe := 1.0 + sin(_t * 1.6) * 0.012
	if not _flapping:
		sprite.scale = Vector2(_base_scale.x, _base_scale.y * breathe)
	glow.modulate.a = 0.4 + sin(_t * 1.3) * 0.12



## Wing beat: horizontal stretch/squash twice, glow burst, feathers, sound.
func flap() -> void:
	_flapping = true
	Audio.play_sfx("wing_flap")
	_feathers.restart()
	_feathers.emitting = true
	var tw := create_tween()
	for i in 2:
		tw.tween_property(sprite, "scale", Vector2(_base_scale.x * 1.12, _base_scale.y * 0.96), 0.18) \
			.set_trans(Tween.TRANS_SINE)
		tw.tween_property(sprite, "scale", _base_scale, 0.28).set_trans(Tween.TRANS_SINE)
	var gt := create_tween()
	gt.tween_property(glow, "scale", glow.scale * 1.35, 0.3)
	gt.tween_property(glow, "scale", glow.scale, 0.8)
	await tw.finished
	_flapping = false


func _on_body_entered(body: Node2D) -> void:
	if _done or not body.is_in_group("player"):
		return
	_done = true
	body.lock()
	Audio.play_music("angel")
	Audio.play_sfx("choir_rise", -4.0)
	flap()
	await Dialog.play(lines.slice(0, 4), speaker)
	flap()
	await Dialog.play(lines.slice(4), speaker)
	Audio.play_music("void")
	body.unlock()
	talked.emit()
