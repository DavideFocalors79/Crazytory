extends Node
## Audio centrale. La musica è opzionale; gli effetti inclusi continuano a funzionare senza di essa.

const SETTINGS := "user://audio_settings.cfg"
const MUSIC_DIR := "res://audio/music"
const MUSIC_MANIFEST := "res://audio/music/playlist.txt"
const SFX_PATH := "res://audio/sfx/"
const SFX_VOLUME_DB := -5.0

var music_enabled := true
var music_volume := 0.65
var sfx_enabled := true
var sfx_volume := 0.75
var music_available := false
var tracks: Array[String] = []
var selected_track := ""
var unlocked := false
var music_player: AudioStreamPlayer
var players: Array[AudioStreamPlayer] = []
var streams: Dictionary = {}


func _ready() -> void:
	_load_settings()
	music_player = AudioStreamPlayer.new()
	music_player.name = "Music"
	add_child(music_player)
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.name = "SFX%d" % i
		add_child(p)
		players.append(p)
	_load_music()
	_apply_music_volume()


## I browser consentono l'audio solo dopo la prima interazione dell'utente.
func _input(event: InputEvent) -> void:
	var pressed := bool(event is InputEventMouseButton and event.pressed)
	pressed = pressed or (event is InputEventScreenTouch and event.pressed)
	if pressed and not unlocked:
		unlocked = true
		play_music()


func play_music() -> void:
	if not unlocked or not music_enabled or not music_available:
		return
	if music_player.playing:
		return
	music_player.play()


func stop_music() -> void:
	music_player.stop()


func set_music_enabled(enabled: bool) -> void:
	music_enabled = enabled
	_apply_music_volume()
	_save_settings()
	if enabled:
		play_music()
	else:
		stop_music()


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	_apply_music_volume()
	_save_settings()


func set_track(index: int) -> void:
	if tracks.is_empty():
		return
	index = clampi(index, 0, tracks.size() - 1)
	_load_track(tracks[index])
	_save_settings()
	if unlocked and music_enabled:
		play_music()


func track_index() -> int:
	return maxi(0, tracks.find(selected_track))


func track_name(path: String) -> String:
	var base := path.get_file().get_basename()
	base = base.replace("_", " ").replace("-", " ")
	if base.is_empty():
		return "Brano"
	return base.capitalize()


func set_sfx_enabled(enabled: bool) -> void:
	sfx_enabled = enabled
	_save_settings()
	if not enabled:
		for p in players:
			p.stop()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	_save_settings()


func play_sfx(name: String, pitch: float = 1.0, volume_db: float = SFX_VOLUME_DB) -> void:
	if not sfx_enabled or sfx_volume <= 0.001 or players.is_empty():
		return
	var stream: AudioStream = _stream(name)
	if stream == null:
		return
	for p in players:
		if not p.playing:
			p.stream = stream
			p.pitch_scale = pitch
			p.volume_db = volume_db + linear_to_db(sfx_volume)
			p.play()
			return
	# Con molte azioni rapide ricicliamo il player meno evidente.
	players[0].stream = stream
	players[0].pitch_scale = pitch
	players[0].volume_db = volume_db + linear_to_db(sfx_volume)
	players[0].play()


func _stream(name: String) -> AudioStream:
	if streams.has(name):
		return streams[name]
	var path := SFX_PATH + name + ".wav"
	if not ResourceLoader.exists(path):
		return null
	var value := load(path) as AudioStream
	streams[name] = value
	return value


func _load_music() -> void:
	tracks = _find_tracks()
	music_available = not tracks.is_empty()
	if tracks.is_empty():
		selected_track = ""
		music_player.stream = null
		return
	if not tracks.has(selected_track):
		selected_track = tracks[0]
	_load_track(selected_track, false)


func _find_tracks() -> Array[String]:
	var found: Dictionary = {}
	# Nei PCK Web il directory listing non è affidabile (soprattutto Safari/iOS).
	# Il manifest esplicito garantisce che tutti i brani siano trovati anche nel browser.
	var manifest := FileAccess.open(MUSIC_MANIFEST, FileAccess.READ)
	if manifest != null:
		for line in manifest.get_as_text().split("\n"):
			var name := line.strip_edges()
			if name == "" or name.begins_with("#"):
				continue
			var path := MUSIC_DIR.path_join(name)
			if ResourceLoader.exists(path):
				found[path] = true
	var dir := DirAccess.open(MUSIC_DIR)
	if dir != null:
		dir.list_dir_begin()
		var name := dir.get_next()
		while name != "":
			if not dir.current_is_dir() and not name.begins_with("."):
				var lower := name.to_lower()
				if lower.ends_with(".ogg") or lower.ends_with(".mp3") or lower.ends_with(".wav"):
					var path := MUSIC_DIR.path_join(name)
					if ResourceLoader.exists(path):
						found[path] = true
			name = dir.get_next()
		dir.list_dir_end()
	# Fallback utile nei build che non espongono la lista PCK.
	for filename in ["background.ogg", "background.mp3", "background.wav", "DemonShot.ogg", "DemonShot.mp3", "DemonShot.wav"]:
		var path := MUSIC_DIR.path_join(filename)
		if ResourceLoader.exists(path):
			found[path] = true
	var result: Array[String] = []
	for path in found:
		result.append(path)
	result.sort()
	return result


func _load_track(path: String, resume: bool = true) -> void:
	var was_playing := music_player.playing
	music_player.stop()
	var stream := load(path) as AudioStream
	_loop(stream)
	music_player.stream = stream
	selected_track = path
	if resume and was_playing and music_enabled:
		music_player.play()


func _loop(stream: AudioStream) -> void:
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		# Godot lascia loop_end a 0 con alcuni WAV a 48 kHz; in quel caso la traccia
		# finisce nello stesso istante in cui parte.
		wav.loop_end = maxi(0, int(wav.get_length() * wav.mix_rate))
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true


func _apply_music_volume() -> void:
	music_player.volume_db = linear_to_db(music_volume) if music_volume > 0.001 else -80.0


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS) != OK:
		return
	music_enabled = bool(cfg.get_value("audio", "music_enabled", true))
	music_volume = clampf(float(cfg.get_value("audio", "music_volume", 0.65)), 0.0, 1.0)
	sfx_enabled = bool(cfg.get_value("audio", "sfx_enabled", true))
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", 0.75)), 0.0, 1.0)
	selected_track = str(cfg.get_value("audio", "selected_track", ""))


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music_enabled", music_enabled)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "sfx_enabled", sfx_enabled)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "selected_track", selected_track)
	cfg.save(SETTINGS)
