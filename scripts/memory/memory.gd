extends Node2D
## A memory (anı) on the path. From afar it is a small glowing thumbnail; when the player
## reaches it the camera centres on it and the live stage (bg + animated actors) fades in.
## Flow:
##   intro panels (Cutscene "<id>_intro") -> live lines -> regret lines ([E] on the last one)
##   -> choice:  E = redeem, Space (after 1 s grace) or timeout = fail
##   redeem: shout -> mini game (scripts/minigames/) -> stage "redeemed" -> result panel
##           "<id>_redeem" with redeem_lines -> yellow wisp (ghosts come afterwards)
##   fail:   stage "failed" -> result panel "<id>_fail" with fail_lines -> black wisp
## Line tags ([Konuşan], [EKRAN], [EFEKT], [HUZME]) are documented in memory_data.gd.
## Stage layout: res://data/stages.gd. Panels: res://data/cutscenes.gd. Results -> GameState.

signal resolved(memory_id: StringName, redeemed: bool)

enum State { IDLE, INTRO, CHOICE, MINIGAME, OUTCOME, DONE }

const Stages := preload("res://data/stages.gd")
const Cutscenes := preload("res://data/cutscenes.gd")
const Strip := preload("res://scripts/util/sprite_strip.gd")
const SOUL_SPEAKER := "Ruh"
const PAPER_TEX := preload("res://assets/fx/paper_piece.png")
const SMOKE_TEX := preload("res://assets/fx/smoke_particle.png")
## Where the player stands when the memory starts (relative to the memory).
const ENTRY_POS := Vector2(-700, 70)
## Mini-game walls (relative x).
const BOUNDS := Vector2(-860, 860)
const THUMB_WIDTH := 520.0
const SCREEN_CENTER_Y := -150.0

@export var data: MemoryData
## Tests can turn the mini game off (redeem then goes straight to the result panel).
@export var minigame_enabled := true

var state: State = State.IDLE
## The running mini game (tests drive it through its exposed targets).
var active_minigame: Node
var stage: Node2D

var _wisp_spawned := false
var _redeemed := false
var _stage_cfg: Dictionary = {}
var _stage_bg: Sprite2D
var _actors := {}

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
	var thumb := Strip.load_tex(_stage_cfg.get("bg", ""))
	_set_thumb(thumb if thumb else data.scene_texture)
	age_label.text = data.age_label
	island.modulate = Color(1, 1, 1, 0.45)
	trigger.body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if state != State.IDLE or data == null or not body.is_in_group("player"):
		return
	_run(body)


func get_actor(actor_name: String) -> AnimatedSprite2D:
	return _actors.get(actor_name)


func _run(player: Node2D) -> void:
	state = State.INTRO
	player.lock()
	get_tree().set_group("ghost_spawner", "enabled", false)
	get_tree().call_group("ghosts", "vanish")
	get_tree().call_group("camera_focus", "set_focus", global_position.x)
	Audio.play_sfx("whisper")
	var walk := create_tween()
	walk.tween_property(player, "global_position", global_position + ENTRY_POS, 0.7)
	_show_stage(true)

	await Cutscene.play(StringName("%s_intro" % data.id))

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
		# [E] is already offered while the last regret line is on screen.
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
	GameState.record_memory(data.id, redeemed)
	resolved.emit(data.id, redeemed)

	var result_key := StringName("%s_%s" % [data.id, "redeem" if redeemed else "fail"])
	if redeemed:
		await Dialog.play(PackedStringArray([data.redeem_shout]), SOUL_SPEAKER)
		await _run_minigame(player)
		state = State.OUTCOME
		_apply_stage("redeemed")
		if data.redeem_flash:
			get_tree().call_group("screen_flash", "flash", Color.WHITE)
		await _play_world_tags(data.redeem_lines)
		await Cutscene.play(result_key, data.redeem_lines)
	else:
		_apply_stage("failed")
		await _play_world_tags(data.fail_lines)
		await Cutscene.play(result_key, data.fail_lines)
	_spawn_wisp()

	_show_stage(false)
	var result_tex := _result_thumb(result_key)
	_set_thumb(result_tex)
	if not redeemed:
		glow.modulate = Color(0.4, 0.2, 0.5, 0.35)
	get_tree().call_group("camera_focus", "clear_focus")
	Audio.play_music("void", 2.0)
	get_tree().set_group("ghost_spawner", "enabled", true)
	if redeemed and data.ghosts_on_redeem > 0:
		get_tree().call_group("ghost_spawner", "queue_ghosts", data.ghosts_on_redeem)
	state = State.DONE
	player.unlock()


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
	player.lock()
	active_minigame = null
	mg.queue_free()


# ------------------------------------------------------------------ stage
func _build_stage() -> void:
	stage = Node2D.new()
	stage.name = "Stage"
	stage.visible = false
	stage.modulate.a = 0.0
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


func _show_stage(on: bool) -> void:
	var tw := create_tween().set_parallel(true)
	if on:
		stage.show()
		tw.tween_property(stage, "modulate:a", 1.0, 0.9)
		tw.tween_property(island, "modulate:a", 0.0, 0.5)
		tw.tween_property(age_label, "modulate:a", 0.0, 0.5)
	else:
		tw.tween_property(stage, "modulate:a", 0.0, 1.0)
		tw.tween_property(island, "modulate:a", 0.85, 1.0)
		tw.tween_property(age_label, "modulate:a", 1.0, 1.0)
		tw.chain().tween_callback(stage.hide)


func _set_thumb(tex: Texture2D) -> void:
	if tex == null:
		return
	island.texture = tex
	island.scale = Vector2.ONE * (THUMB_WIDTH / tex.get_width())


func _result_thumb(key: StringName) -> Texture2D:
	var panels: Array = Cutscenes.get_panels(key)
	if not panels.is_empty():
		var tex := Strip.load_tex(panels[0].get("img", ""))
		if tex:
			return tex
	return data.redeemed_texture if _redeemed else data.failed_texture


# ------------------------------------------------------------------ world-side tags
## Runs the [EFEKT] tags of a line list in the live scene (captions go to the panel).
func _play_world_tags(lines: PackedStringArray) -> void:
	for line in lines:
		if _tag_of(line) == "EFEKT":
			await _play_effect(line.substr(line.find("]") + 1).strip_edges())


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
	get_tree().call_group("wisp_trail", "add_wisp", _redeemed, global_position + Vector2(0, -260))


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


## Torn letter pieces fly back together, then a soft flash.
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


## Bar lights go out, only the phone's warm light remains.
func _fx_warm_light() -> void:
	var tw := create_tween().set_parallel(true)
	if _stage_bg:
		tw.tween_property(_stage_bg, "modulate", Color(0.45, 0.33, 0.28), 1.2)
	tw.tween_property(light_pool, "modulate", Color(1, 0.7, 0.35, 0.3), 1.2)
	tw.tween_property(glow, "modulate", Color(1, 0.65, 0.3, 0.55), 1.2)
	await tw.finished


## Black smoke rises from the scene (cat fail).
func _fx_smoke() -> void:
	var p := CPUParticles2D.new()
	p.texture = SMOKE_TEX
	p.one_shot = true
	p.explosiveness = 0.6
	p.amount = 40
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
