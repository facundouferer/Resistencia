extends Node
## Plays music, ambience and effects. Press M to mute everything.

## Emitted for every effect, so tests can check what was heard.
signal effect_played(id: String)

const FOLDER := "res://audio/%s.wav"
const VOICES := 10
const FADE_SECONDS := 0.7
const SILENT_DB := -50.0
const MUSIC_DB := -9.0
const AMBIENCE_DB := -14.0

var song := ""

var _streams := {}
var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _music := AudioStreamPlayer.new()
var _ambience := AudioStreamPlayer.new()
var _fade: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music)
	add_child(_ambience)
	_ambience.volume_db = AMBIENCE_DB
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.volume_db = -4.0
		add_child(voice)
		_voices.append(voice)


func _exit_tree() -> void:
	for player: AudioStreamPlayer in _voices + [_music, _ambience]:
		player.stop()
		player.stream = null


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_M:
		toggle_mute()


func toggle_mute() -> void:
	AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))


## A small pitch change keeps repeated effects from sounding mechanical.
func play(id: String, pitch_range := 0.06) -> void:
	var voice := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	voice.stream = _load(id, false)
	voice.pitch_scale = randf_range(1.0 - pitch_range, 1.0 + pitch_range)
	voice.play()
	effect_played.emit(id)


## Changes the song with a fade. Asking for the current one keeps it playing.
func play_music(id: String) -> void:
	if id == song:
		return
	song = id
	if _fade:
		_fade.kill()
	_fade = create_tween()
	if _music.playing:
		_fade.tween_property(_music, "volume_db", SILENT_DB, FADE_SECONDS)
	_fade.tween_callback(_start_song)


func play_ambience(enabled: bool) -> void:
	if enabled and not _ambience.playing:
		_ambience.stream = _load("ambience", true)
		_ambience.play()
	elif not enabled:
		_ambience.stop()


func _start_song() -> void:
	_music.stream = _load(song, true)
	_music.volume_db = MUSIC_DB
	_music.play()


func _load(id: String, looped: bool) -> AudioStreamWAV:
	if not _streams.has(id):
		var stream: AudioStreamWAV = load(FOLDER % id)
		if looped:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
		_streams[id] = stream
	return _streams[id]
