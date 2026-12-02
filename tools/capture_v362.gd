extends SceneTree
## v3.6.2 preview frames at 1280x720 (crash seat, endings, mirror, credits, intro).
## Usage: Godot --path . --windowed --resolution 1280x720 -s tools/capture_v362.gd
## Output: build/shots_v362_preview/*.png

const OUT := "res://build/shots_v362_preview/"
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


func _wait_until(cond: Callable, sec: float) -> bool:
	var dl := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < dl:
		if cond.call():
			return true
		await process_frame
	return false


## Plays an ending; shoots each choreography phase, the quote frame and the mirror.
func _shoot_ending(main: Node, kind: String, yellow: int, black: int) -> void:
	_gs.yellow_count = yellow
	_gs.black_count = black
	main.corridor.angel_talked = true
	main.clear_all()
	var ending: Node = main.ending
	ending.epilogue_seconds = 4.0
	ending.credits_enabled = false
	_hide_hud(main)
	main.player.global_position = Vector3(0.0, 0.0, main.END_Z)
	var t0 := Time.get_ticks_msec()
	var phases := {}
	var quote_shot := false
	var mirror_shot := false
	var deadline := t0 + 60000
	while Time.get_ticks_msec() < deadline and not ending.can_restart:
		var ph: String = ending.stage_phase
		if ph != "" and not phases.has(ph):
			phases[ph] = true
			var delay := {"flash": 0.3, "wings": 1.2, "orbs": 1.6, "heaven": 1.6, "wisps": 1.1, "rope": 0.65, "resist": 0.32, "pull": 0.85, "void": 0.9}
			await _wait(float(delay.get(ph, 0.8)))
			await _shot("end_%s_%d_%s" % [kind, phases.size(), ph])
		if not quote_shot and ending._quote.visible and ending._quote.modulate.a > 0.98:
			quote_shot = true
			await _wait(0.5)
			await _shot("end_%s" % kind)
		if not mirror_shot and ending.mirror_sheen_active and ending._sheen_x > 0.45:
			mirror_shot = true
			await _shot("end_mirror" if kind == "heaven" else "end_mirror_%s" % kind)
		await process_frame
	print("ending ", kind, " done: ", ending.kind, " wings=", ending.wing_source)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_dialog = root.get_node("Dialog")
	_gs = root.get_node("GameState")
	var only := OS.get_environment("CAP_ONLY")
	if only == "v363":
		# 1) New 2D Title Screen
		var title: Node = load("res://scenes/title.tscn").instantiate()
		root.add_child(title)
		await _wait(1.3)
		await _shot("v363_title")
		title.queue_free()
		await _frames(4)
		_gs.reset()

		# 2) Prologue Panels 1, 2, 3, 6 + Corridor Start
		var m0: Node = load(MAIN).instantiate()
		m0.skip_intro = false
		root.add_child(m0)
		await _wait(3.2)
		await _shot("v363_prologue_1")
		m0.prologue.advance()
		await _wait(2.8)
		await _shot("v363_prologue_2")
		m0.prologue.advance()
		await _wait(2.6)
		await _shot("v363_prologue_3")
		m0.prologue.advance()
		await _wait(1.2)
		m0.prologue.advance()
		await _wait(1.2)
		m0.prologue.advance()
		await _wait(3.2)
		await _shot("v363_prologue_6")
		m0.prologue.skip_all()
		await _wait_until(func(): return not m0.prologue.is_playing, 10.0)
		await _wait(0.8)
		m0.player.global_position = Vector3(0.0, 0.0, -8.5)
		m0.player.snap_camera()
		await _wait(0.4)
		await _shot("v363_corridor")
		m0.queue_free()
		await _frames(4)

		# 3) Heaven, Fiery Chained Hell & Void Endings
		for spec in [["heaven", 4, 0], ["hell", 0, 4], ["void", 2, 2]]:
			_gs.reset()
			var me: Node = await _new_main()
			await _shoot_ending(me, spec[0], spec[1], spec[2])
			me.queue_free()
			await _frames(4)
		print("CAPTURE DONE")
		quit(0)
		return
	if only == "heaven" or only == "hell" or only == "endings":
		for spec in [["heaven", 4, 0], ["hell", 0, 4]]:
			if only != "endings" and only != spec[0]:
				continue
			_gs.reset()
			var me: Node = await _new_main()
			await _shoot_ending(me, spec[0], spec[1], spec[2])
			me.queue_free()
			await _frames(4)
		print("CAPTURE DONE")
		quit(0)
		return

	# --- Opening: prologue panel 1 + 6 (cover source, no ghost wing), eyes opening, corridor start
	var m0: Node = load(MAIN).instantiate()
	m0.skip_intro = false
	root.add_child(m0)
	await _wait(3.2)
	await _shot("wings_prologue")
	m0.prologue.advance()
	await _wait(2.6)
	await _shot("wings_prologue_p2")
	for _i in 4:
		m0.prologue.advance()
		await _wait(1.8)
	await _wait(1.6)
	await _shot("intro_panel6")
	m0.prologue.skip_all()
	var eyes: Node = null
	await _wait_until(func(): return m0.prologue.get_node_or_null("IntroEyes") != null or m0.prologue.find_children("*", "CanvasLayer", false, false).size() > 0, 6.0)
	for c in m0.prologue.get_children():
		if c is CanvasLayer and c.has_method("play"):
			eyes = c
	await _wait(4.35)
	await _shot("intro_eyes_opening")
	await _wait_until(func(): return not m0.prologue.is_playing, 8.0)
	await _wait(1.2)
	await _shot("intro_corridor_start")
	m0.queue_free()
	await _frames(4)
	_gs.reset()

	# --- 37-year crash, E path: wife inside the car -> forced door -> standing beside the car
	var main: Node = await _new_main()
	await _enter_door(main, 3)
	await _wait(1.3)
	await _shot("crash_fixed")
	var r: Node = main.room
	await _to_minigame(main, 0)
	main.player.global_position = r.mg_car_pos
	await _wait(0.8)
	await _shot("crash_minigame_door")
	for _i in 6:
		await _send_action("interact")
		await _frames(2)
	await _wait(0.4)
	await _shot("crash_pulled_out")
	main.player.global_position = r.mg_road_pos
	await _wait_until(func(): return r.mg_done, 6.0)
	await _wait(1.4)
	await _shot("crash_rescued")
	_hide_hud(main)
	await _wait(0.2)
	await _shot("crash_rescued_clean")
	main.queue_free()
	await _frames(4)
	_gs.reset()

	# --- crash, SPACE path: she stays inside, then BENCİLSİN
	var ms: Node = await _new_main()
	await _enter_door(ms, 3)
	await _wait(1.0)
	_hide_hud(ms)
	ms.room.trigger_focal(-1)
	var cd := Time.get_ticks_msec() + 20000
	while not _dialog.is_choosing and Time.get_ticks_msec() < cd:
		await _press("skip_dialog")
		await _frames(2)
	await _press("skip_dialog")
	var sd := Time.get_ticks_msec() + 20000
	var shot_inside := false
	while Time.get_ticks_msec() < sd:
		var sl = ms.room.selfish_layer
		if sl != null and is_instance_valid(sl):
			await _wait(1.9)
			await _shot("crash_space_bencilsin")
			break
		if not shot_inside and not _dialog.is_choosing:
			shot_inside = true
			await _wait(0.3)
			await _shot("crash_space_stays_inside")
		if _dialog.is_open and not _dialog.is_choosing:
			await _send_action("skip_dialog")
		await create_timer(0.02).timeout
	ms.queue_free()
	await _frames(4)

	# --- Endings
	for spec in [["heaven", 4, 0], ["hell", 0, 4]]:
		_gs.reset()
		var m2: Node = await _new_main()
		await _shoot_ending(m2, spec[0], spec[1], spec[2])
		m2.queue_free()
		await _frames(4)

	# --- Credits: whole team on screen, title not cut
	var cr: CanvasLayer = load("res://scripts/ui/credits.gd").new()
	cr.start_black = true
	root.add_child(cr)
	await _frames(2)
	cr.roll()
	var title: Label = null
	var last: Label = null
	for ch in cr._box.get_children():
		if ch is Label and ch.text == "E S İ N T İ":
			title = ch
		if ch is Label and ch.text == "Eda Zeynep Alaçam":
			last = ch
	var cl := Time.get_ticks_msec() + 30000
	while title and last and Time.get_ticks_msec() < cl:
		if last.get_global_rect().end.y <= 1000.0:
			break
		await process_frame
	print("credits title top=", title.get_global_rect().position.y, " last bottom=", last.get_global_rect().end.y)
	await _shot("credits")
	cr.queue_free()
	print("CAPTURE DONE")
	quit(0)
