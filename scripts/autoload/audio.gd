extends Node
## Audio manager (autoload "Audio"). Buses: Music, SFX, Ambience.
## Supports persistent volume settings, Music bus low-pass muffling,
## safe tween-tracked crossfades, and soft typewriter voice blips.

const BUSES := [&"Music", &"SFX", &"Ambience"]
const ALL_BUSES := [&"Master", &"Music", &"SFX", &"Ambience"]
const EXTS := ["ogg", "wav", "mp3"]
const SFX_VOICES := 10
const SETTINGS_PATH := "user://settings.cfg"

var _music: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _voice_blip: AudioStreamPlayer
var _sfx: Array[AudioStreamPlayer] = []
var _cache := {}
var _music_name := ""
var _ambience_name := ""
var _music_tween: Tween
var _ambience_tween: Tween
var _muffle_tween: Tween
var _lowpass: AudioEffectLowPassFilter
var _saved_volumes := {
	&"Master": 0.9,
	&"Music": 0.75,
	&"SFX": 0.85,
	&"Ambience": 0.80,
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in BUSES:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus)
			AudioServer.set_bus_send(idx, &"Master")
	var music_idx := AudioServer.get_bus_index(&"Music")
	if music_idx != -1:
		_lowpass = AudioEffectLowPassFilter.new()
		_lowpass.cutoff_hz = 20000.0
		_lowpass.resonance = 0.5
		AudioServer.add_bus_effect(music_idx, _lowpass)
	_music = _make_player(&"Music")
	_ambience = _make_player(&"Ambience")
	_voice_blip = _make_player(&"SFX")
	_music.finished.connect(_music.play)
	_ambience.finished.connect(_ambience.play)
	for i in SFX_VOICES:
		_sfx.append(_make_player(&"SFX"))
	load_settings()


func _make_player(bus: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func find_stream(folder: String, sound_name: String) -> AudioStream:
	var key := folder + "/" + sound_name
	if _cache.has(key):
		return _cache[key]
	var stream: AudioStream = null
	for ext in EXTS:
		var path := "res://assets/audio/%s/%s.%s" % [folder, sound_name, ext]
		if ResourceLoader.exists(path):
			stream = load(path) as AudioStream
			break
	_cache[key] = stream
	return stream


func play_sfx(sound_name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var stream := find_stream("sfx", sound_name)
	if stream == null:
		return
	var voice: AudioStreamPlayer = _sfx[0]
	for p in _sfx:
		if not p.playing:
			voice = p
			break
	voice.stream = stream
	voice.volume_db = volume_db
	voice.pitch_scale = pitch
	voice.play()


## Very soft tick for typewriter speech; uses dedicated player so it never starves SFX.
func play_voice_blip(pitch: float = 1.0) -> void:
	var stream := find_stream("sfx", "ui_select")
	if stream == null:
		return
	_voice_blip.stream = stream
	_voice_blip.volume_db = -24.0
	_voice_blip.pitch_scale = clampf(pitch * randf_range(0.95, 1.06), 0.5, 1.8)
	_voice_blip.play()


func play_music(track: String, fade: float = 1.5) -> void:
	if track == _music_name:
		return
	_music_name = track
	if _music_tween:
		_music_tween.kill()
	_music_tween = await _swap(_music, "music", track, fade, true)


func play_ambience(track: String, fade: float = 1.5) -> void:
	if track == _ambience_name:
		return
	_ambience_name = track
	var folder := "ambience" if find_stream("ambience", track) else "sfx"
	if _ambience_tween:
		_ambience_tween.kill()
	_ambience_tween = await _swap(_ambience, folder, track, fade, false)


func stop_music(fade: float = 1.5) -> void:
	if _music_name == "" and not _music.playing:
		return
	_music_name = ""
	if _music_tween:
		_music_tween.kill()
	_music_tween = await _swap(_music, "music", "", fade, true)


func stop_ambience(fade: float = 1.5) -> void:
	if _ambience_name == "" and not _ambience.playing:
		return
	_ambience_name = ""
	if _ambience_tween:
		_ambience_tween.kill()
	_ambience_tween = await _swap(_ambience, "ambience", "", fade, false)


func set_music_muffled(muffled: bool, duration: float = 0.8) -> void:
	if _lowpass == null:
		return
	if _muffle_tween:
		_muffle_tween.kill()
	var target := 480.0 if muffled else 20000.0
	_muffle_tween = create_tween()
	_muffle_tween.tween_property(_lowpass, "cutoff_hz", target, maxf(0.05, duration)) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func set_bus_linear(bus: StringName, value: float) -> void:
	var v := clampf(value, 0.0, 1.0)
	_saved_volumes[bus] = v
	var idx := AudioServer.get_bus_index(bus)
	if idx == -1:
		return
	AudioServer.set_bus_mute(idx, v <= 0.005)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.0001)))


func get_bus_linear(bus: StringName) -> float:
	if _saved_volumes.has(bus):
		return float(_saved_volumes[bus])
	var idx := AudioServer.get_bus_index(bus)
	if idx == -1 or AudioServer.is_bus_mute(idx):
		return 0.0
	return db_to_linear(AudioServer.get_bus_volume_db(idx))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for b in ALL_BUSES:
		cfg.set_value("audio", String(b), get_bus_linear(b))
	var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN \
		or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	cfg.set_value("display", "fullscreen", fs)
	cfg.save(SETTINGS_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		for b in ALL_BUSES:
			set_bus_linear(b, float(cfg.get_value("audio", String(b), _saved_volumes.get(b, 0.85))))
		if bool(cfg.get_value("display", "fullscreen", false)):
			if DisplayServer.get_name() != "headless":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		for b in ALL_BUSES:
			set_bus_linear(b, float(_saved_volumes.get(b, 0.85)))


func _swap(player: AudioStreamPlayer, folder: String, track: String, fade: float, is_music: bool) -> Tween:
	var stream: AudioStream = find_stream(folder, track) if track != "" else null
	if player.playing:
		var tw_out := create_tween()
		if is_music:
			_music_tween = tw_out
		else:
			_ambience_tween = tw_out
		tw_out.tween_property(player, "volume_db", -40.0, maxf(0.05, fade))
		await tw_out.finished
		if (is_music and _music_name != track) or (not is_music and _ambience_name != track):
			return null
		player.stop()
	if stream == null:
		return null
	if "loop" in stream:
		stream.set("loop", true)
	player.stream = stream
	player.volume_db = -40.0
	player.play()
	var tw_in := create_tween()
	tw_in.tween_property(player, "volume_db", 0.0, maxf(0.05, fade))
	return tw_in
