class_name CorridorEcho3D
extends Node3D
## Interactive Multi-Tiered Stone Keepsake Pedestal along Anılar Koridoru.
## Displays the hand-drawn keepsake Sprite3D, a delicate blue shader spirit wisp,
## glowing floor ring, and a 2-option psychological Undertale reflection choice.

signal inspected_done(echo_id: StringName)

var echo_id: StringName = &""
var prompt_text := "Yaklaş"
var prop_path := ""
var sfx_name := "paper_flutter"
var lines: PackedStringArray = PackedStringArray()
var choice_question := ""
var choice_options: Array = []
var choice_replies: Array = []
var conditional_memory_id: StringName = &""
var alt_fail_lines: PackedStringArray = PackedStringArray()

var inspected := false
var _prop: Node3D
var _spirit: Node3D
var _marker: Node3D
var _t := 0.0
var _busy := false


func setup(spec: Dictionary) -> void:
	echo_id = spec["id"]
	prompt_text = String(spec["prompt"])
	prop_path = String(spec.get("prop", ""))
	sfx_name = String(spec.get("sfx", "paper_flutter"))
	lines = spec["lines"]
	choice_question = String(spec.get("question", ""))
	choice_options = spec.get("options", [])
	choice_replies = spec.get("replies", [])
	conditional_memory_id = spec.get("cond", &"")
	if spec.has("fail_lines"):
		alt_fail_lines = spec["fail_lines"]
	_build()


func _build() -> void:
	var stone := MatLib3D.stone_arch_mat()
	var trim := MatLib3D.brass_mat()

	# Tiered sculpted stone pedestal (plinth + slim shaft + carved cap)
	var base := MatLib3D.make_ink_box(Vector3(1.12, 0.16, 1.12), stone, 0.0)
	base.position = Vector3(0, 0.08, 0)
	add_child(base)

	var col := MatLib3D.make_ink_box(Vector3(0.62, 0.68, 0.62), stone, 0.0)
	col.position = Vector3(0, 0.50, 0)
	add_child(col)

	var cap := MatLib3D.make_ink_box(Vector3(0.96, 0.14, 0.96), stone, 0.0)
	cap.position = Vector3(0, 0.91, 0)
	add_child(cap)

	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.68
	tm.outer_radius = 0.74
	rim.mesh = tm
	rim.position = Vector3(0, 0.02, 0)
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rim.material_override = trim
	add_child(rim)

	var blocker := StaticBody3D.new()
	blocker.name = "PedestalBlocker"
	var blocker_cs := CollisionShape3D.new()
	var blocker_box := BoxShape3D.new()
	blocker_box.size = Vector3(1.24, 2.8, 1.24)
	blocker_cs.shape = blocker_box
	blocker_cs.position = Vector3(0, 1.4, 0)
	blocker.add_child(blocker_cs)
	add_child(blocker)

	if prop_path != "" and ResourceLoader.exists(prop_path):
		var tex := load(prop_path) as Texture2D
		var frame_w := float(tex.get_width()) if tex else 256.0
		var frame_h := float(tex.get_height()) if tex else 256.0
		if "cat_hungry" in prop_path:
			frame_w = 256.0
			frame_h = 192.0
		_prop = MatLib3D.make_sprite3d(prop_path, Vector2(frame_w, frame_h), 0.92, 4.0, false, false)
		_prop.position = Vector3(0, 1.04, 0)
		add_child(_prop)

	_spirit = MatLib3D.make_spirit_orb(false, 0.14)
	_spirit.position = Vector3(0.58, 1.42, 0.2)
	add_child(_spirit)

	_marker = MatLib3D.make_sparkle_marker("[E] " + prompt_text, Color(0.62, 0.88, 1.0))
	_marker.position = Vector3(0, 2.25, 0)
	_marker.visible = false
	add_child(_marker)


func is_player_near(player: Node3D) -> bool:
	if player == null or inspected:
		return false
	return player.global_position.distance_to(global_position) <= 2.5


func set_prompt_visible(on: bool) -> void:
	if _marker:
		_marker.visible = on and not inspected and not _busy


func _process(delta: float) -> void:
	_t += delta
	if _prop:
		_prop.position.y = 1.04 + sin(_t * 1.9) * 0.06
	if _spirit:
		_spirit.position = Vector3(cos(_t * 1.4) * 0.62, 1.42 + sin(_t * 2.1) * 0.12, sin(_t * 1.4) * 0.62)


func interact_now(player: Node3D) -> void:
	if _busy or inspected:
		return
	_busy = true
	if _marker:
		_marker.visible = false
	if player.has_method("lock"):
		player.lock()
	if sfx_name != "":
		Audio.play_sfx(sfx_name, -8.0)

	var play_lines := lines
	if conditional_memory_id != &"" and GameState.memory_results.get(conditional_memory_id, true) == false and not alt_fail_lines.is_empty():
		play_lines = alt_fail_lines
	if echo_id in [&"photo", &"cat_trace", &"watch"]:
		Dialog.set_hero_mood(&"sad", true)
	await Dialog.play(play_lines, "Ruh")

	if choice_question != "" and not choice_options.is_empty():
		var pick: int = await Dialog.ask_choice(choice_question, choice_options, "Ruh")
		if pick >= 0 and pick < choice_replies.size():
			await Dialog.play(PackedStringArray([String(choice_replies[pick])]), "Ruh")

	inspected = true
	if _spirit and is_instance_valid(_spirit):
		create_tween().tween_property(_spirit, "scale", Vector3.ONE * 0.45, 0.5)
	if player.has_method("unlock"):
		player.unlock()
	_busy = false
	inspected_done.emit(echo_id)
