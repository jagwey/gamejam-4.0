extends SceneTree
## v3.6 Vulkan visual verification at 1280x720.
## Usage: Godot --path . --windowed --resolution 1280x720 -s tools/capture_v36.gd
## Output: build/shots_v36/*.png  (end_*.png are clean, HUD-less presentation frames)

const OUT := "res://build/shots_v36/"
const MAIN := "res://scenes/world3d/main_3d.tscn"
var _dialog: Node
var _gs: Node


func _init() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _press(action: String) -> void:
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		Input.parse_input_event(ev)
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("shot ", name, " ", img.get_size())


func _send_action(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await process_frame
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await process_frame


func _drain_dialog(pick_opt: int = 0) -> void:
	var guard := 0
	while _dialog.is_open and guard < 240:
		if _dialog.is_choosing:
			_dialog.pick_choice(pick_opt)
		else:
			await _send_action("skip_dialog")
		await _frames(2)
		guard += 1


func _new_main() -> Node:
	var m: Node = load(MAIN).instantiate()
	m.skip_intro = true
	root.add_child(m)
	await _frames(6)
	return m


func _enter_door(main: Node, idx: int) -> void:
	var d: Node = main.doors[idx]
	main.player.global_position = d.interact_pos()
	await _frames(2)
	main.open_door(d)
	var deadline := Time.get_ticks_msec() + 14000
	while (not main.room.is_active or main.player.is_locked()) and Time.get_ticks_msec() < deadline:
		if main.get("intro_cinematic") != null and main.intro_cinematic.is_playing:
			main.intro_cinematic.skip_all()
		await create_timer(0.03).timeout


func _to_minigame(main: Node, pick: int) -> void:
	var r: Node = main.room
	r.trigger_focal(pick)
	await _frames(3)
	var deadline := Time.get_ticks_msec() + 10000
	while (_dialog.is_open or r.in_choice) and not r.in_minigame and r.is_active and Time.get_ticks_msec() < deadline:
		await _drain_dialog(0)
		await create_timer(0.02).timeout


func _finish_room(main: Node) -> void:
	var r: Node = main.room
	if r.in_minigame:
		match r.active_mg_kind:
			&"cat":
				main.player.global_position = r.mg_bowl_spots[r.mg_bowl_idx]
				await _frames(2)
				await _send_action("interact")
				await _frames(3)
				main.player.global_position = r.mg_cat_pos
				await _frames(2)
				await _send_action("interact")
			&"letter":
				var g := 0
				while r.in_minigame and not r.mg_letter_pieces.is_empty() and g < 200:
					main.player.global_position = r.mg_letter_pieces[0]["pos"]
					await _frames(3)
					g += 1
			&"call":
				main.player.global_position = r.mg_phone_pos
				await _frames(2)
				await _send_action("interact")
			&"crash":
				main.player.global_position = r.mg_car_pos
				await _frames(2)
				for _i in 6:
					await _send_action("interact")
					await _frames(2)
				main.player.global_position = r.mg_road_pos
				await _frames(5)
		await _frames(5)
	var deadline := Time.get_ticks_msec() + 14000
	while r.is_active and Time.get_ticks_msec() < deadline:
		await _drain_dialog(0)
		await create_timer(0.02).timeout
	deadline = Time.get_ticks_msec() + 6000
	while main.player.is_locked() and Time.get_ticks_msec() < deadline:
		await create_timer(0.02).timeout


func _hide_hud(main: Node) -> void:
	if main.hud and is_instance_valid(main.hud):
		main.hud.visible = false


## Plays an ending and shoots clean frames: mid-choreography scene, the quote frame,
## and both epilogue cards.
func _shoot_ending(main: Node, kind: String, yellow: int, black: int) -> void:
	_gs.yellow_count = yellow
	_gs.black_count = black
	main.corridor.angel_talked = true
	main.clear_all()
	var ending: Node = main.ending
	ending.epilogue_seconds = 0.6
	ending.credits_enabled = false
	_hide_hud(main)
	main.player.global_position = Vector3(0.0, 0.0, main.END_Z)
	var t0 := Time.get_ticks_msec()
	var scene_shot := false
	var quote_shot := false
	var cards := {}
	var deadline := t0 + 45000
	while Time.get_ticks_msec() < deadline and not ending.can_restart:
		var el := Time.get_ticks_msec() - t0
		if not scene_shot and el > 2600:
			scene_shot = true
			await _shot("end_%s_scene" % kind)
		if not quote_shot and ending._quote.visible and ending._quote.modulate.a > 0.98:
			quote_shot = true
			await _wait(0.4)
			await _shot("end_%s" % kind)
		var line: String = ending.epilogue_line
		if line != "" and not cards.has(line):
			cards[line] = true
			await _wait(1.15)
			await _shot("end_%s_card%d" % [kind, cards.size()])
		await process_frame
	print("ending ", kind, " done: ", ending.kind)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_dialog = root.get_node("Dialog")
	_gs = root.get_node("GameState")
	var pause_menu: Node = root.get_node("PauseMenu")

	var main: Node = await _new_main()
	await _wait(1.4)
	await _shot("v36_01_health_hud")

	# Damage moment (red vignette + heart shake)
	main.player.take_damage(1, null)
	await _wait(0.09)
	await _shot("v36_02_damage")
	await _wait(1.6)

	# Death: ink veil + "Araf seni geri çekti…"
	main.player._invuln = 0.0
	main.player.hp = 1
	main.player.take_damage(1, null)
	await _wait(1.9)
	await _shot("v36_03_death_veil")
	var dd := Time.get_ticks_msec() + 9000
	while main._dying and Time.get_ticks_msec() < dd:
		await process_frame
	await _wait(0.5)
	await _shot("v36_03b_respawned_full_hp")

	# Angel gate before talking
	var angel_pos: Vector3 = main.corridor.angel_pos
	main.player.global_position = Vector3(0.6, 0.0, angel_pos.z - 5.0)
	await _frames(3)
	main.player.snap_camera()
	await _wait(0.5)
	await _shot("v36_04_angel_gate_hint")

	# Archangel niche: no flickering arch over the angel
	main.player.global_position = angel_pos + Vector3(1.2, 0.0, 2.8)
	main.player.snap_camera()
	await _wait(0.8)
	await _shot("v36_05_angel_niche")
	main.corridor.trigger_archangel_dialogue(main.player)
	var dg := Time.get_ticks_msec() + 15000
	while not main.corridor.angel_talked and Time.get_ticks_msec() < dg:
		await _drain_dialog(0)
		await create_timer(0.02).timeout
	main.clear_all()

	# Pause menu
	main.player.global_position = Vector3(0.0, 0.0, -18.0)
	main.player.snap_camera()
	await _wait(0.6)
	pause_menu.open_pause()
	await _wait(0.4)
	await _shot("v36_06_pause_menu")
	pause_menu.close()
	await _wait(0.3)

	# Four rooms
	var names := ["cat", "letter", "call", "crash"]
	for i in 4:
		await _enter_door(main, i)
		await _wait(1.2)
		await _shot("v36_%02d_room_%s" % [7 + i, names[i]])
		if names[i] == "call":
			await _to_minigame(main, 0)
			main.player.global_position = main.room.STAGE_ORIGIN + Vector3(0.0, 0.0, 1.35)
			await _wait(1.6)
			await _shot("v36_11_bar_shades_close_in")
			main.player.call_esinti()
			await _wait(0.4)
			await _shot("v36_12_bar_esinti_push")
			main.player.cancel_wind()
			await _wait(1.2)
			await _finish_room(main)
		elif names[i] == "crash":
			# The void path at 37: "BENCİLSİN" instead of the events (clean, HUD-less)
			_hide_hud(main)
			# v3.6.1: real keys — the E/SPACE choice, then SPACE passes her by
			main.room.trigger_focal(-1)
			var cd := Time.get_ticks_msec() + 20000
			while not _dialog.is_choosing and Time.get_ticks_msec() < cd:
				await _press("skip_dialog")
				await _frames(2)
			await _wait(0.9)
			await _shot("v361_crash_choice_e_space")
			await _press("skip_dialog")
			var sd := Time.get_ticks_msec() + 20000
			while Time.get_ticks_msec() < sd:
				if _dialog.is_open:
					await _drain_dialog(0)
				var sl = main.room.selfish_layer
				if sl != null and is_instance_valid(sl):
					await _wait(1.9)
					await _shot("end_bencilsin")
					break
				await create_timer(0.02).timeout
			await _finish_room(main)
			main.hud.visible = true
		else:
			await _to_minigame(main, 0)
			await _finish_room(main)
		await _wait(0.4)

	# Void ending (2/2) on this run
	await _shoot_ending(main, "void", 2, 2)
	main.queue_free()
	await _frames(4)

	for spec in [["heaven", 4, 0], ["hell", 0, 4]]:
		_gs.reset()
		var m2: Node = await _new_main()
		await _shoot_ending(m2, spec[0], spec[1], spec[2])
		m2.queue_free()
		await _frames(4)

	# Credits with the team's full names
	var cr: CanvasLayer = load("res://scripts/ui/credits.gd").new()
	cr.start_black = true
	root.add_child(cr)
	await _frames(2)
	cr.roll()
	var target: Label = null
	for ch in cr._box.get_children():
		if ch is Label and ch.text == "Mehmet Aydın Güzel":
			target = ch
	var cd := Time.get_ticks_msec() + 30000
	while target and Time.get_ticks_msec() < cd:
		if target.get_global_rect().get_center().y <= 560.0:
			break
		await process_frame
	await _shot("v36_13_credits_names")
	cr.queue_free()
	print("CAPTURE DONE")
	quit(0)
