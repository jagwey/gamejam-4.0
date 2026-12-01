extends Node2D
## Archangel (Baş Melek). Breathing idle strip + pulsing glow + interactive philosophical Q&A.

signal talked

const Strip := preload("res://scripts/util/sprite_strip.gd")
const IDLE_PATH := "res://assets/npc/archangel_idle.png"
const IDLE_FRAME := Vector2(512, 768)
const FALLBACK_PATH := "res://assets/npc/archangel.png"
const DISPLAY_SCALE := 0.45
const FEATHER_TEX := preload("res://assets/fx/breeze_particle.png")

@export var speaker := "Baş Melek"
@export var lines: PackedStringArray = PackedStringArray([
	"Korkma. Artık bedeninin ağırlığı yok, acı da geride kaldı.",
	"Yalnızca yaptıkların ve yapmadıkların seninle yürümeye devam ediyor.",
	"Önünde uzun bir koridor var. Kapıların ardında hayatının kırılma anlarını göreceksin.",
	"Bazıları göğsünü sıkıştıracak. Bazılarından başını çevirmek isteyeceksin.",
	"Dümdüz ilerle. Kendi geçmişine dokunma; gölge ruhlar seni durdurmaya çalışacaktır.",
	"Esinti sana yolu gösterecek. Sonunda seni yukarı mı, aşağı mı taşıyacağını seçimlerin belirleyecek.",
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
	get_tree().call_group("camera_focus", "set_camera_zoom", Vector2(1.07, 1.07), 0.8)
	Audio.play_music("angel")
	Audio.play_sfx("choir_rise", -4.0)
	flap()
	await Dialog.play(lines.slice(0, 4), speaker)
	flap()
	await Dialog.play(lines.slice(4), speaker)

	# Interactive philosophical Q&A before entering the Memory Corridor
	var questions := [
		["Burası neresi?", PackedStringArray([
			"Nefes ile hesabın arasındaki eşik. Zaman burada çizgi değil, bir koridordur.",
			"Yürüdükçe kendi gölgene değil, başkalarının hayatında bıraktığın izlere rastlarsın.",
		])],
		["Neden kendi adımı hatırlamıyorum?", PackedStringArray([
			"İsimler geride kalanların birbirini çağırmak için kullandığı taşlardır.",
			"Burada seni adın değil; kurtardıkların ya da sırtını döndüklerin tanımlar.",
		])],
	]
	while not questions.is_empty():
		var opts: Array = []
		for q in questions:
			opts.append(q[0])
		opts.append("Hazırım, ilerleyeceğim.")
		var pick: int = await Dialog.ask_choice("Gitmeden önce sormak istediğin bir şey var mı?", opts, speaker)
		if pick < 0 or pick >= questions.size():
			break
		var answer: PackedStringArray = questions[pick][1]
		questions.remove_at(pick)
		flap()
		await Dialog.play(answer, speaker)

	await Dialog.play(PackedStringArray(["Öyleyse yürü. Esinti arkanda olsun."]), speaker)
	get_tree().call_group("camera_focus", "set_camera_zoom", Vector2.ONE, 0.8)
	Audio.play_music("void")
	body.unlock()
	talked.emit()
