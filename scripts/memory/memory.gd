extends Node2D
## A Symbolic Memory Door on Anılar Koridoru -> opens into a full playable 2D Memory Room.
## Flow:
##   Corridor (State.IDLE): Door stands on the floor; player walks up and presses E
##     (gentle breeze barrier prevents skipping past an unresolved door).
##   Room Exploration (State.EXPLORE): Free movement in full-screen Memory Room,
##     periodic ambient NPC SpeechBubbles, 3 InspectSpots + 1 FocalSpot ([E] Yaklaş).
##   Turning Point & Choice (State.CHOICE): Camera zooms in, literary Dialog + MomentTimer.
##   Redeem (State.MINIGAME) -> unique resolve line -> MiniGame -> live room redeemed outcome -> yellow wisp.
##   Fail (State.OUTCOME) -> live room failed outcome ([EFEKT] / [EKRAN]) -> black wisp.
##   Return cleanly to Corridor with updated Door state (glowing ajar gold vs dark smoky).

signal resolved(memory_id: StringName, redeemed: bool)

enum State { IDLE, EXPLORE, INTRO, CHOICE, MINIGAME, OUTCOME, DONE }

const Stages := preload("res://data/stages.gd")
const Strip := preload("res://scripts/util/sprite_strip.gd")
const UI := preload("res://scripts/ui/ui_theme.gd")
const SOUL_SPEAKER := "Ruh"
const PAPER_TEX := preload("res://assets/fx/paper_piece.png")
const SMOKE_TEX := preload("res://assets/fx/smoke_particle.png")
const DOT_TEX := preload("res://assets/fx/breeze_particle.png")
const GLOW_TEX := preload("res://assets/fx/glow_soft.png")

const ENTRY_POS := Vector2(-700, 70)
const BOUNDS := Vector2(-860, 860)
const SCREEN_CENTER_Y := -150.0

@export var data: MemoryData
@export var minigame_enabled := true

var state: State = State.IDLE
var active_minigame: Node
var stage: Node2D
var inspect_spots: Array = []

var _wisp_spawned := false
var _redeemed := false
var _stage_cfg: Dictionary = {}
var _stage_bg: Sprite2D
var _actors := {}
var _door_prompt: InteractPrompt
var _player_near: Node2D
var _entering := false
var _barrier_cd := 0.0
var _t := 0.0
var _bubble_t := 2.0
var _bubble_idx := 0

var _room_fx: Node2D
var _focal_pos := Vector2.ZERO
var _focal_prompt: InteractPrompt
var _focal_glow: Sprite2D
var _rain_tex: Texture2D
var _leak_played := false

@onready var island: Sprite2D = $Island
@onready var glow: Sprite2D = $Glow
@onready var light_pool: Sprite2D = $LightPool
@onready var age_label: Label = $AgeLabel
@onready var trigger: Area2D = $Trigger


func _ready() -> void:
	if data == null:
		push_error("Memory '%s' has no MemoryData" % name)
		return
	_stage_cfg = Stages.get_stage(data.id)
	_build_stage()
	_setup_door()
	trigger.body_entered.connect(_on_body_entered)
	trigger.body_exited.connect(_on_body_exited)


func _setup_door() -> void:
	var door_tex := Strip.load_tex(_stage_cfg.get("door_tex", ""))
	if door_tex:
		island.texture = door_tex
		var sc := 460.0 / float(door_tex.get_height())
		island.scale = Vector2.ONE * sc
		island.position = Vector2(0, -door_tex.get_height() * sc * 0.5 + 78.0)
	island.modulate = Color(1, 1, 1, 0.96)

	var dcol: Color = _stage_cfg.get("door_color", Color(1.0, 0.85, 0.55, 0.42))
	glow.modulate = dcol
	light_pool.modulate = Color(dcol.r, dcol.g, dcol.b, 0.28)

	age_label.text = String(_stage_cfg.get("door_title", data.age_label))
	age_label.add_theme_font_override("font", UI.serif_bold())
	age_label.add_theme_font_size_override("font_size", 30)
	age_label.add_theme_constant_override("outline_size", 6)
	age_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))

	_door_prompt = InteractPrompt.new("Kapıyı Aç")
	_door_prompt.position = Vector2(0, -345)
	add_child(_door_prompt)


func get_actor(actor_name: String) -> AnimatedSprite2D:
	return _actors.get(actor_name)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_near = body
		if state == State.IDLE and not _leak_played:
			_leak_played = true
			Audio.play_sfx("whisper", -14.0)


func _on_body_exited(body: Node2D) -> void:
	if body == _player_near:
		_player_near = null
		if _door_prompt:
			_door_prompt.set_active(false)


func _process(delta: float) -> void:
	_t += delta
	_barrier_cd = maxf(0.0, _barrier_cd - delta)

	if state == State.IDLE:
		glow.scale = Vector2(2.5 + sin(_t * 1.5) * 0.15, 2.9 + sin(_t * 1.5) * 0.15)
		var can_open: bool = (
			visible
			and _player_near != null
			and not _entering
			and not Dialog.is_open
			and not (_player_near.has_method("is_locked") and _player_near.is_locked())
		)
		_door_prompt.set_active(can_open)

		# Gentle barrier so player doesn't walk right past an unresolved memory door
		if visible:
			var p := get_tree().get_first_node_in_group("player") as Node2D
			if p and not _entering and not (p.has_method("is_locked") and p.is_locked()):
				var dx: float = p.global_position.x - global_position.x
				if dx > 145.0 and dx < 520.0:
					p.global_position.x = global_position.x + 145.0
					if _barrier_cd <= 0.0:
						_barrier_cd = 3.2
						SpeechBubble.say(p, Vector2(0, -210),
							"Bu kapının ardında yarım kalan bir şey var...", SpeechBubble.Style.SPIRIT, 3.0)
	elif state == State.EXPLORE:
		_tick_explore(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_action_pressed("interact"):
		return
	if Dialog.is_open:
		return
	if state == State.IDLE and _player_near != null and not _entering:
		if not (_player_near.has_method("is_locked") and _player_near.is_locked()):
			get_viewport().set_input_as_handled()
			open_door(_player_near)
	elif state == State.EXPLORE:
		var p := get_tree().get_first_node_in_group("player") as Node2D
		if p == null or (p.has_method("is_locked") and p.is_locked()):
			return
		var local_p := p.global_position - global_position
		# Check focal spot first
		if local_p.distance_to(_focal_pos) <= 165.0:
			get_viewport().set_input_as_handled()
			trigger_focal_point()
			return
		# Check inspect spots
		for sp in inspect_spots:
			if local_p.distance_to(sp["pos"]) <= 135.0:
				get_viewport().set_input_as_handled()
				_inspect_spot(p, sp)
				return


## Enters the playable Memory Room cleanly. Exposed so smoke_test.gd can trigger directly.
func open_door(player: Node2D = null) -> void:
	if state != State.IDLE or _entering or data == null:
		return
	_entering = true
	var p := player if player else get_tree().get_first_node_in_group("player") as Node2D
	if p == null:
		_entering = false
		return

	_door_prompt.set_active(false)
	p.lock()
	get_tree().set_group("ghost_spawner", "enabled", false)
	get_tree().call_group("ghosts", "vanish")
	Audio.play_sfx("whisper", -8.0)

	var atm := get_node_or_null("/root/Atmosphere")
	if atm:
		await atm.fade_out(0.45, Color(0.02, 0.02, 0.04, 1.0))

	var main := get_tree().current_scene
	if main and main.has_method("set_corridor_visible"):
		main.set_corridor_visible(false, self)

	p.global_position = global_position + ENTRY_POS
	p.velocity = Vector2.ZERO
	if p.get("bounds_min_x") != null:
		p.bounds_min_x = global_position.x + BOUNDS.x
		p.bounds_max_x = global_position.x + BOUNDS.y

	get_tree().call_group("camera_focus", "set_focus", global_position.x)
	island.visible = false
	age_label.visible = false
	glow.visible = false
	light_pool.visible = false
	stage.show()
	stage.modulate.a = 1.0

	_build_room_exploration()

	if atm:
		atm.set_mood(_stage_cfg.get("mood_tint", Color.WHITE), 0.48, 0.8)
	var music_name: String = _stage_cfg.get("music", "")
	if music_name != "":
		Audio.play_music(music_name, 1.4)

	if atm:
		await atm.fade_in(0.55)

	_entering = false
	state = State.EXPLORE
	_bubble_t = 1.6
	p.unlock()

	var enter_msg := "İçeri adım attın. Etraftaki izlere bak veya yüzleşmek için yaklaş."
	SpeechBubble.say(p, Vector2(0, -210), enter_msg, SpeechBubble.Style.SPIRIT, 3.6)


func _build_room_exploration() -> void:
	_clear_room_exploration()
	_room_fx = Node2D.new()
	_room_fx.name = "RoomExploration"
	add_child(_room_fx)

	# Weather layer inside room
	var w_kind := String(_stage_cfg.get("weather", "dust"))
	var wp := _make_room_weather(w_kind)
	if wp:
		_room_fx.add_child(wp)

	# Inspect spots
	inspect_spots.clear()
	for raw_sp in _stage_cfg.get("inspect_spots", []):
		var pos: Vector2 = raw_sp["pos"]
		var gl := _make_spot_glow(pos + Vector2(0, -35), Color(0.75, 0.86, 1.0, 0.45), 0.55)
		_room_fx.add_child(gl)
		var pr := InteractPrompt.new(String(raw_sp["prompt"]))
		pr.position = pos + Vector2(0, -145)
		_room_fx.add_child(pr)
		inspect_spots.append({
			"pos": pos,
			"prompt_text": String(raw_sp["prompt"]),
			"lines": raw_sp["lines"],
			"glow": gl,
			"prompt": pr,
			"done": false,
		})

	# Focal hotspot (the turning point)
	_focal_pos = _stage_cfg.get("focal_pos", Vector2(200, 60))
	_focal_glow = _make_spot_glow(_focal_pos + Vector2(0, -55), Color(1.0, 0.82, 0.42, 0.72), 0.95)
	_room_fx.add_child(_focal_glow)
	_focal_prompt = InteractPrompt.new(String(_stage_cfg.get("focal_prompt", "Yaklaş")))
	_focal_prompt.position = _focal_pos + Vector2(0, -185)
	_room_fx.add_child(_focal_prompt)


func _tick_explore(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null:
		return
	var locked: bool = Dialog.is_open or (p.has_method("is_locked") and p.is_locked())
	var local_p := p.global_position - global_position

	if _focal_prompt:
		_focal_prompt.set_active(not locked and local_p.distance_to(_focal_pos) <= 165.0)
	for sp in inspect_spots:
		var pr: InteractPrompt = sp["prompt"]
		pr.set_active(not locked and local_p.distance_to(sp["pos"]) <= 135.0)

	# Periodic ambient speech bubbles above living NPCs
	if not locked:
		_bubble_t -= delta
		if _bubble_t <= 0.0:
			_bubble_t = 4.6
			var bubbles: Array = _stage_cfg.get("ambient_bubbles", [])
			if not bubbles.is_empty():
				var b: Array = bubbles[_bubble_idx % bubbles.size()]
				_bubble_idx += 1
				var actor := get_actor(String(b[0]))
				if actor and actor.visible:
					var st := SpeechBubble.Style.WARM if bool(b[2]) else SpeechBubble.Style.SPIRIT
					SpeechBubble.say(actor, Vector2(0, float(b[3])), String(b[1]), st, 3.2)


func _inspect_spot(p: Node2D, sp: Dictionary) -> void:
	p.lock()
	sp["prompt"].set_active(false)
	Audio.play_sfx("paper_flutter", -12.0)
	get_tree().call_group("camera_focus", "set_camera_zoom", Vector2(1.06, 1.06), 0.45)
	await Dialog.play(PackedStringArray(sp["lines"]), SOUL_SPEAKER)
	get_tree().call_group("camera_focus", "set_camera_zoom", Vector2.ONE, 0.45)
	if not sp["done"]:
		sp["done"] = true
		var gl: Sprite2D = sp["glow"]
		if is_instance_valid(gl):
			gl.modulate = Color(0.55, 0.65, 0.80, 0.20)
	p.unlock()


## Starts the turning point confrontation & choice. Exposed for smoke_test.gd.
func trigger_focal_point() -> void:
	if state != State.EXPLORE:
		return
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null:
		return
	state = State.INTRO
	p.lock()
	if _focal_prompt:
		_focal_prompt.set_active(false)
	for sp in inspect_spots:
		sp["prompt"].set_active(false)

	var focal_x := global_position.x + _focal_pos.x * 0.35
	get_tree().call_group("camera_focus", "set_focus", focal_x)
	get_tree().call_group("camera_focus", "set_camera_zoom", Vector2(1.12, 1.12), 0.7)

	var timer := get_tree().get_first_node_in_group("moment_timer")
	var regret := data.regret_lines.duplicate()
	var last_regret := ""
	if not regret.is_empty():
		last_regret = regret[regret.size() - 1]
		regret.remove_at(regret.size() - 1)

	await Dialog.play(data.intro_lines, data.age_label)
	await Dialog.play(regret, SOUL_SPEAKER)

	state = State.CHOICE
	var redeemed := false
	var decided := false
	if timer and last_regret != "":
		timer.show_hint(data.action_prompt)
		await Dialog.play(PackedStringArray([last_regret]), SOUL_SPEAKER)
		if timer.early_redeemed:
			redeemed = true
			decided = true
		else:
			timer.hide_hint()
	if not decided:
		if timer:
			timer.start(data.choice_seconds, data.action_prompt)
			redeemed = await timer.resolved
		else:
			push_error("No node in group 'moment_timer'; memory auto-fails")

	state = State.OUTCOME
	_redeemed = redeemed
	_wisp_spawned = false
	_clear_room_exploration()
	GameState.record_memory(data.id, redeemed)
	resolved.emit(data.id, redeemed)

	if redeemed:
		await Dialog.play(PackedStringArray([data.redeem_shout]), SOUL_SPEAKER)
		get_tree().call_group("camera_focus", "set_focus", global_position.x)
		get_tree().call_group("camera_focus", "set_camera_zoom", Vector2.ONE, 0.5)
		await _run_minigame(p)
		state = State.OUTCOME
		_apply_stage("redeemed")
		if data.redeem_flash:
			get_tree().call_group("screen_flash", "flash", Color.WHITE)
		get_tree().call_group("camera_focus", "set_camera_zoom", Vector2(1.08, 1.08), 0.6)
		await _play_room_lines(data.redeem_lines, Color(0.96, 0.90, 0.78))
	else:
		_apply_stage("failed")
		var big_col := Color(0.95, 0.16, 0.14) if data.id == &"crash" else Color(0.90, 0.86, 0.88)
		await _play_room_lines(data.fail_lines, big_col)

	_spawn_wisp()
	await get_tree().create_timer(0.6).timeout
	await _exit_room(p)


func _exit_room(p: Node2D) -> void:
	var atm := get_node_or_null("/root/Atmosphere")
	if atm:
		await atm.fade_out(0.55, Color(0.02, 0.02, 0.04, 1.0))

	Audio.set_music_muffled(false, 0.25)
	if p.has_method("reset_limits"):
		p.reset_limits()

	stage.hide()
	var main := get_tree().current_scene
	if main and main.has_method("set_corridor_visible"):
		main.set_corridor_visible(true, self)

	# Door stays visible in corridor with updated post-memory state
	island.visible = true
	age_label.visible = true
	glow.visible = true
	light_pool.visible = true
	if _redeemed:
		glow.modulate = Color(1.0, 0.85, 0.42, 0.62)
		light_pool.modulate = Color(1.0, 0.82, 0.40, 0.36)
		island.modulate = Color(1.06, 1.02, 0.95, 0.98)
	else:
		glow.modulate = Color(0.36, 0.20, 0.48, 0.36)
		light_pool.modulate = Color(0.30, 0.18, 0.42, 0.18)
		island.modulate = Color(0.62, 0.58, 0.68, 0.82)

	p.global_position = global_position + Vector2(115.0, 70.0)
	p.velocity = Vector2.ZERO
	get_tree().call_group("camera_focus", "clear_focus")
	if atm:
		atm.reset_mood(0.8)
	Audio.play_music("void", 1.8)
	get_tree().set_group("ghost_spawner", "enabled", true)
	if _redeemed and data.ghosts_on_redeem > 0:
		get_tree().call_group("ghost_spawner", "queue_ghosts", data.ghosts_on_redeem)

	if atm:
		await atm.fade_in(0.6)

	state = State.DONE
	p.unlock()


# ------------------------------------------------------------------ mini game
func _run_minigame(player: Node2D) -> void:
	var path: String = _stage_cfg.get("minigame", "")
	if not minigame_enabled or path == "" or not ResourceLoader.exists(path):
		return
	state = State.MINIGAME
	var mg: Node = load(path).new()
	mg.name = "Minigame"
	add_child(mg)
	active_minigame = mg
	player.unlock()
	player.bounds_min_x = global_position.x + BOUNDS.x
	player.bounds_max_x = global_position.x + BOUNDS.y
	await mg.run(player, self)
	player.reset_limits()
	player.bounds_min_x = global_position.x + BOUNDS.x
	player.bounds_max_x = global_position.x + BOUNDS.y
	player.lock()
	active_minigame = null
	mg.queue_free()


# ------------------------------------------------------------------ stage & exploration helpers
func _build_stage() -> void:
	stage = Node2D.new()
	stage.name = "Stage"
	stage.visible = false
	stage.modulate.a = 1.0
	add_child(stage)
	move_child(stage, 0)
	var bg_tex := Strip.load_tex(_stage_cfg.get("bg", ""))
	if bg_tex:
		_stage_bg = Sprite2D.new()
		_stage_bg.texture = bg_tex
		_stage_bg.position = Vector2(0, SCREEN_CENTER_Y)
		_stage_bg.scale = Vector2.ONE * (1920.0 / bg_tex.get_width())
		_stage_bg.z_index = -1
		stage.add_child(_stage_bg)
	var actors: Dictionary = _stage_cfg.get("actors", {})
	for actor_name in actors:
		_set_actor(actor_name, actors[actor_name])


func _set_actor(actor_name: String, cfg) -> void:
	var spr: AnimatedSprite2D = _actors.get(actor_name)
	if cfg == null:
		if spr:
			var tw := create_tween()
			tw.tween_property(spr, "modulate:a", 0.0, 0.5)
			tw.tween_callback(spr.hide)
		return
	if spr == null:
		spr = AnimatedSprite2D.new()
		spr.name = actor_name
		stage.add_child(spr)
		_actors[actor_name] = spr
	spr.show()
	spr.modulate.a = 1.0
	Strip.set_strip(spr, cfg["tex"], cfg["frame"], cfg.get("fps", 5.0), cfg.get("loop", true),
		Stages.ACTOR_SCALE * cfg.get("scale", 1.0), cfg.get("indices", []))
	spr.position = cfg["pos"]
	spr.flip_h = cfg.get("flip", false)
	spr.z_index = cfg.get("z", 0)


func _apply_stage(which: String) -> void:
	var overrides: Dictionary = _stage_cfg.get(which, {})
	for actor_name in overrides:
		_set_actor(actor_name, overrides[actor_name])


func _clear_room_exploration() -> void:
	inspect_spots.clear()
	_focal_prompt = null
	_focal_glow = null
	if _room_fx and is_instance_valid(_room_fx):
		_room_fx.queue_free()
	_room_fx = null


func _make_spot_glow(pos: Vector2, col: Color, sc: float) -> Sprite2D:
	var g := Sprite2D.new()
	g.texture = GLOW_TEX
	g.position = pos
	g.scale = Vector2.ONE * sc
	g.modulate = col
	var add_m := CanvasItemMaterial.new()
	add_m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	g.material = add_m
	var tw := g.create_tween().set_loops()
	tw.tween_property(g, "modulate:a", col.a * 0.45, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(g, "modulate:a", col.a, 0.9).set_trans(Tween.TRANS_SINE)
	return g


func _make_room_weather(kind: String) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = Vector2(0, -150)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(960, 540)
	match kind:
		"rain", "storm":
			if _rain_tex == null:
				var img := Image.create(2, 24, false, Image.FORMAT_RGBA8)
				img.fill(Color(0.78, 0.85, 1.0, 0.45))
				_rain_tex = ImageTexture.create_from_image(img)
			p.texture = _rain_tex
			p.amount = 180 if kind == "storm" else 90
			p.lifetime = 0.85
			p.position = Vector2(0, -720)
			p.emission_rect_extents = Vector2(1050, 20)
			p.direction = Vector2(-0.22, 1.0)
			p.spread = 3.0
			p.gravity = Vector2.ZERO
			p.initial_velocity_min = 1200.0
			p.initial_velocity_max = 1550.0
			p.particle_flag_align_y = true
			p.color = Color(0.76, 0.84, 1.0, 0.36 if kind == "rain" else 0.52)
		"haze":
			p.texture = SMOKE_TEX
			p.amount = 30
			p.lifetime = 6.0
			p.direction = Vector2(1.0, -0.1)
			p.spread = 45.0
			p.gravity = Vector2.ZERO
			p.initial_velocity_min = 12.0
			p.initial_velocity_max = 28.0
			p.scale_amount_min = 1.6
			p.scale_amount_max = 3.4
			p.color = Color(0.65, 0.25, 0.55, 0.12)
		_:
			p.texture = DOT_TEX
			p.amount = 45
			p.lifetime = 7.0
			p.direction = Vector2(1.0, -0.3)
			p.spread = 50.0
			p.gravity = Vector2.ZERO
			p.initial_velocity_min = 8.0
			p.initial_velocity_max = 22.0
			p.scale_amount_min = 0.14
			p.scale_amount_max = 0.35
			p.color = Color(1.0, 0.88, 0.65, 0.35)
	p.preprocess = p.lifetime * 0.5
	p.emitting = true
	return p


# ------------------------------------------------------------------ live room line & tag runner
func _play_room_lines(lines: PackedStringArray, big_color: Color) -> void:
	var batch := PackedStringArray()
	for raw in lines:
		var line := String(raw)
		var tag := _tag_of(line)
		if tag in ["EFEKT", "HUZME", "EKRAN"]:
			if not batch.is_empty():
				await Dialog.play(batch, SOUL_SPEAKER)
				batch.clear()
			var body := line.substr(line.find("]") + 1).strip_edges()
			match tag:
				"EFEKT":
					await _play_effect(body)
				"HUZME":
					_spawn_wisp()
				"EKRAN":
					Audio.play_sfx("black_wisp", -4.0)
					var st := get_tree().get_first_node_in_group("screen_text")
					if st and st.has_method("show_big_text"):
						await st.show_big_text(body, 2.3, big_color)
		else:
			batch.append(line)
	if not batch.is_empty():
		await Dialog.play(batch, SOUL_SPEAKER)


func _tag_of(line: String) -> String:
	if not line.begins_with("["):
		return ""
	var close := line.find("]")
	return line.substr(1, close - 1) if close > 0 else ""


func _spawn_wisp() -> void:
	if _wisp_spawned:
		return
	_wisp_spawned = true
	Audio.play_sfx("wisp_chime" if _redeemed else "black_wisp")
	get_tree().call_group("wisp_trail", "add_wisp", _redeemed, global_position + Vector2(0, -180))


func _play_effect(effect: String) -> void:
	match effect:
		"mektup":
			await _fx_mend_pieces()
		"sicak_isik":
			await _fx_warm_light()
		"duman":
			await _fx_smoke()
		_:
			push_warning("Memory '%s': unknown effect '%s'" % [data.id, effect])


func _fx_mend_pieces() -> void:
	var center := Vector2(0, -60)
	var tw := create_tween().set_parallel(true)
	var pieces: Array[Sprite2D] = []
	for i in 8:
		var p := Sprite2D.new()
		p.texture = PAPER_TEX
		var ang := TAU * i / 8.0 + randf() * 0.4
		p.position = center + Vector2(cos(ang), sin(ang)) * randf_range(180.0, 260.0)
		p.rotation = randf() * TAU
		p.z_index = 2
		add_child(p)
		pieces.append(p)
		var slot := center + Vector2((i % 4 - 1.5) * 18.0, (floori(i / 4.0) - 0.5) * 14.0)
		tw.tween_property(p, "position", slot, 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "rotation", 0.0, 1.0)
	await tw.finished
	for p in pieces:
		create_tween().tween_property(p, "modulate:a", 0.0, 0.6)
	await get_tree().create_timer(0.6).timeout
	for p in pieces:
		p.queue_free()


func _fx_warm_light() -> void:
	var tw := create_tween().set_parallel(true)
	if _stage_bg:
		tw.tween_property(_stage_bg, "modulate", Color(0.55, 0.42, 0.34), 1.2)
	await tw.finished


func _fx_smoke() -> void:
	var p := CPUParticles2D.new()
	p.texture = SMOKE_TEX
	p.one_shot = true
	p.explosiveness = 0.6
	p.amount = 42
	p.lifetime = 2.2
	var cat := get_actor("cat")
	p.position = (cat.position if cat else Vector2.ZERO) + Vector2(0, -40)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 30.0
	p.direction = Vector2.UP
	p.spread = 30.0
	p.gravity = Vector2(0, -60)
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 90.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.5
	p.color = Color(0.08, 0.05, 0.1, 0.9)
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	p.z_index = 2
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	await get_tree().create_timer(1.0).timeout
