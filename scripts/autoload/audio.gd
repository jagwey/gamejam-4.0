extends Node
## Audio hooks (autoload "Audio"). Buses Music / SFX / Ambience are created at runtime.
## Files are looked up by name, so sound designers only drop files in:
##   res://assets/audio/sfx/<name>.(ogg|wav|mp3)
##   res://assets/audio/music/<name>.(ogg|wav|mp3)
##   res://assets/audio/ambience/<name>.(ogg|wav|mp3)
## A missing file is silently ignored (the game stays playable without any audio).
## Hook names used in code: see README "Ses hook'ları".

const BUSES := [&"Music", &"SFX", &"Ambience"]
const EXTS := ["ogg", "wav", "mp3"]
const SFX_VOICES := 8

var _music: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _sfx: Array[AudioStreamPlayer] = []
var _cache := {}
var _music_name := ""
var _ambience_name := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in BUSES:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus)
			AudioServer.set_bus_send(idx, &"Master")
	_music = _make_player(&"Music")
	_ambience = _make_player(&"Ambience")
	_music.finished.connect(_music.play)  # loop whatever format was dropped in
	_ambience.finished.connect(_ambience.play)
	for i in SFX_VOICES:
		_sfx.append(_make_player(&"SFX"))


func _make_player(bus: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


## Returns the stream for <folder>/<name>.* or null (cached, also misses).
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


func play_music(track: String, fade: float = 1.5) -> void:
	_music_name = await _swap(_music, "music", track, _music_name, fade)


## Ambience loops live in assets/audio/ambience/ or, like wind_loop, in sfx/.
func play_ambience(track: String, fade: float = 1.5) -> void:
	var folder := "ambience" if find_stream("ambience", track) else "sfx"
	_ambience_name = await _swap(_ambience, folder, track, _ambience_name, fade)


func stop_music(fade: float = 1.5) -> void:
	_music_name = await _swap(_music, "music", "", _music_name, fade)


func stop_ambience(fade: float = 1.5) -> void:
	_ambience_name = await _swap(_ambience, "ambience", "", _ambience_name, fade)


func _swap(player: AudioStreamPlayer, folder: String, track: String, current: String, fade: float) -> String:
	if track == current:
		return current
	var stream: AudioStream = find_stream(folder, track) if track != "" else null
	if player.playing:
		var tw := create_tween()
		tw.tween_property(player, "volume_db", -40.0, fade)
		await tw.finished
		player.stop()
	if stream == null:
		return track
	if "loop" in stream:
		stream.set("loop", true)  # music/ambience always loop
	player.stream = stream
	player.volume_db = -40.0
	player.play()
	create_tween().tween_property(player, "volume_db", 0.0, fade)
	return track
