extends SceneTree
## v3.4.1 Vulkan visual verification: renders ~10 real-GPU frames at 1280x720.
## Usage: Godot --path . --windowed --resolution 1280x720 -s tools/capture_v341.gd
## Output: user-independent folder build/shots_v341/*.png

const OUT := "res://build/shots_v341/"
var _dialog: Node


func _init() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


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


func _leave_room(main: Node) -> void:
	var r: Node = main.room
	r.trigger_focal(0)
	await _frames(3)
	var deadline := Time.get_ticks_msec() + 10000
	while (_dialog.is_open or r.in_choice) and not r.in_minigame and r.is_active and Time.get_ticks_msec() < deadline:
		await _drain_dialog(0)
		await create_timer(0.02).timeout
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
	deadline = Time.get_ticks_msec() + 12000
	while r.is_active and Time.get_ticks_msec() < deadline:
		await _drain_dialog(0)
		await create_timer(0.02).timeout
	deadline = Time.get_ticks_msec() + 6000
	while main.player.is_locked() and Time.get_ticks_msec() < deadline:
		await create_timer(0.02).timeout


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_dialog = root.get_node("Dialog")
	var main: Node = load("res://scenes/world3d/main_3d.tscn").instantiate()
	var intro_done := [false]
	main.intro_finished.connect(func(): intro_done[0] = true)
	root.add_child(main)
	await _frames(4)
	var guard := 0
	while not intro_done[0] and guard < 1500:
		if main.prologue and main.prologue.is_playing:
			main.prologue.advance()
			await _frames(2)
		elif _dialog.is_open:
			await _drain_dialog(0)
		else:
			await process_frame
		guard += 1
	await _wait(1.0)
	await _shot("v341_01_corridor_start")

	# Close-up of the 3D spirit with each expression
	main.player.set_expression(&"surprised")
	await _wait(0.6)
	await _shot("v341_02_hero_surprised")
	main.player.set_expression(&"neutral")

	# Archangel dais
	var angel_pos: Vector3 = main.corridor.angel_pos
	main.player.global_position = angel_pos + Vector3(1.6, 0.0, 3.2)
	main.player.snap_camera()
	await _wait(0.8)
	await _shot("v341_03_archangel")

	# Archangel dialogue: portrait in the dialog box (team drawing, archangel_portrait.png)
	main.player.global_position = angel_pos + Vector3(0.6, 0.0, 2.4)
	main.player.snap_camera()
	main.corridor.trigger_archangel_dialogue(main.player)
	var dg := 0
	while not _dialog.is_open and dg < 120:
		await process_frame
		dg += 1
	await _wait(1.4)
	await _shot("v341_03b_angel_dialog")
	var dd := Time.get_ticks_msec() + 15000
	while (not main.corridor.angel_talked) and Time.get_ticks_msec() < dd:
		await _drain_dialog(0)
		await create_timer(0.02).timeout

	# Under the arches (cutaway) + overhead spirit sight
	main.player.global_position = Vector3(0.0, 0.0, -20.0)
	main.player.snap_camera()
	await _wait(0.8)
	await _shot("v341_04_corridor_arches")
	main.player.set_overhead_view(true)
	await _wait(1.0)
	await _shot("v341_05_overhead")
	main.player.set_overhead_view(false)
	await _wait(0.6)

	var names := ["cat", "letter", "call", "crash"]
	for i in 4:
		await _enter_door(main, i)
		await _wait(1.2)
		await _shot("v341_%02d_room_%s" % [6 + i, names[i]])
		if i == 0:
			# back-wall walk: proves the cutaway camera keeps the spirit visible
			main.player.global_position = Vector3(141.5, 0.0, -2.0)
			await _wait(0.7)
			await _shot("v341_10_room_cat_back")
		await _leave_room(main)
		await _wait(0.4)

	# Final portal / ending
	main.ending.epilogue_seconds = 0.2
	main.player.global_position = Vector3(0.0, 0.0, main.END_Z + 6.0)
	main.player.snap_camera()
	await _wait(0.8)
	await _shot("v341_11_final_portal")
	main.player.global_position = Vector3(0.0, 0.0, main.END_Z)
	await _wait(3.0)
	await _shot("v341_12_ending")
	print("CAPTURE DONE")
	quit(0)
