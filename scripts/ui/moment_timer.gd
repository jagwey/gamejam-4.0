extends Control
## The choice moment ("an kaçıyor"). Found by memories via group "moment_timer".
##   show_hint(): while the last regret line is on screen, "[E] Kurtar" is shown and
##                E redeems at once (closes the dialogue). Space still only advances dialogue.
##   start():     "[E] Kurtar    [SPACE] Geç" + ring. E = redeem, Space = refuse (fail),
##                timeout = fail. Space is ignored for SPACE_GRACE seconds so players
##                mashing Space through dialogue don't refuse by accident.

signal resolved(redeemed: bool)

enum Phase { HIDDEN, HINT, CHOICE }

const SPACE_GRACE := 1.0
const E_TEXT := "[E] Kurtar"
const SPACE_TEXT := "[SPACE] Geç"

@onready var ring: TextureProgressBar = $Ring
@onready var key_icon: TextureRect = $Key
@onready var caption_label: Label = $Caption
@onready var e_label: Label = $EPrompt
@onready var space_label: Label = $SpacePrompt
@onready var hint_label: Label = $Hint

var phase: Phase = Phase.HIDDEN
## True only during the choice itself (kept for tests / other scripts).
var is_active := false
## Set when E was pressed during the hint (before the choice started).
var early_redeemed := false

var _duration := 6.0
var _time_left := 0.0
var _grace_left := 0.0


func _ready() -> void:
	add_to_group("moment_timer")
	e_label.text = E_TEXT
	space_label.text = SPACE_TEXT
	_hide_all()


func is_hint() -> bool:
	return phase == Phase.HINT


func is_space_locked() -> bool:
	return phase == Phase.CHOICE and _grace_left > 0.0


func show_hint(prompt: String) -> void:
	early_redeemed = false
	phase = Phase.HINT
	is_active = false
	_hide_all()
	hint_label.text = "%s  —  %s" % [E_TEXT, prompt]
	hint_label.visible = true
	visible = true


func hide_hint() -> void:
	if phase == Phase.HINT:
		phase = Phase.HIDDEN
		_hide_all()


func start(duration: float, prompt: String) -> void:
	_duration = maxf(duration, 0.1)
	_time_left = _duration
	_grace_left = SPACE_GRACE
	phase = Phase.CHOICE
	is_active = true
	_hide_all()
	caption_label.text = "%s — an kaçıyor..." % prompt
	ring.value = 100.0
	ring.tint_progress = Color(1, 0.9, 0.6)
	for n: CanvasItem in [ring, key_icon, caption_label, e_label, space_label]:
		n.visible = true
	space_label.modulate = Color(1, 1, 1, 0.3)
	visible = true


func _hide_all() -> void:
	for n: CanvasItem in [ring, key_icon, caption_label, e_label, space_label, hint_label]:
		n.visible = false
	visible = false


func _process(delta: float) -> void:
	var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.008)
	if phase == Phase.HINT:
		hint_label.modulate.a = pulse
		return
	if phase != Phase.CHOICE:
		return
	_grace_left = maxf(0.0, _grace_left - delta)
	space_label.modulate.a = 0.3 if _grace_left > 0.0 else 1.0
	_time_left -= delta
	var t := clampf(_time_left / _duration, 0.0, 1.0)
	ring.value = t * 100.0
	# warm gold -> red as the moment slips away
	ring.tint_progress = Color(1, 0.9, 0.6).lerp(Color(1, 0.25, 0.2), 1.0 - t)
	caption_label.modulate.a = pulse
	if _time_left <= 0.0:
		_finish(false)


func _unhandled_input(event: InputEvent) -> void:
	if phase == Phase.HIDDEN or event.is_echo():
		return
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		if phase == Phase.HINT:
			early_redeemed = true
			phase = Phase.HIDDEN
			_hide_all()
			resolved.emit(true)
			Dialog.abort()
		else:
			_finish(true)
	elif phase == Phase.CHOICE and event.is_action_pressed("skip_dialog"):
		get_viewport().set_input_as_handled()
		if _grace_left <= 0.0:
			_finish(false)


func _finish(redeemed: bool) -> void:
	phase = Phase.HIDDEN
	is_active = false
	_hide_all()
	resolved.emit(redeemed)
