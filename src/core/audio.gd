extends Node
## Plays sound by name. A missing file is silently skipped, so scenes can be built before audio.

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"

var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var _track := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Music", "SFX"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for i in 12:
		var voice := AudioStreamPlayer.new()
		voice.bus = "SFX"
		add_child(voice)
		_voices.append(voice)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)
	apply_volumes()


func _exit_tree() -> void:
	_music.stop()
	for voice in _voices:
		voice.stop()


## A hidden browser tab stops running the game but would keep playing its music.
func _notification(what: int) -> void:
	if OS.has_feature("web"):
		if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			AudioServer.set_bus_mute(0, true)
		elif what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
			AudioServer.set_bus_mute(0, false)


func apply_volumes() -> void:
	for pair in [["Music", "music"], ["SFX", "sfx"]]:
		var volume := float(Game.settings[pair[1]])
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(pair[0]), linear_to_db(maxf(volume, 0.0001)))


func play(sound: String, pitch_spread := 0.05) -> void:
	var stream := _find(SFX_DIR + sound)
	if stream == null:
		return
	var voice := _voices[_next]
	_next = (_next + 1) % _voices.size()
	voice.stream = stream
	voice.pitch_scale = randf_range(1.0 - pitch_spread, 1.0 + pitch_spread)
	voice.play()


func music(track: String) -> void:
	if track == _track:
		return
	_track = track
	_music.stop()
	var stream := _find(MUSIC_DIR + track)
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	_music.stream = stream
	_music.play()


func _find(path: String) -> AudioStream:
	for extension in [".ogg", ".wav"]:
		if ResourceLoader.exists(path + extension):
			return load(path + extension)
	return null
