extends Node

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"
const SFX_POOL_SIZE := 10

var _sfx_players: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer
var _streams := {}
var _current_track := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in SFX_POOL_SIZE:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_sfx_players.append(player)
	_music_player = AudioStreamPlayer.new()
	add_child(_music_player)
	refresh_settings()


func refresh_settings() -> void:
	_music_player.volume_db = 0.0 if GameManager.music_on else -80.0


func _exit_tree() -> void:
	_music_player.stop()
	for player in _sfx_players:
		player.stop()
	_streams.clear()


func _load(path: String) -> AudioStream:
	if _streams.has(path):
		return _streams[path]
	if not ResourceLoader.exists(path):
		_streams[path] = null
		return null
	var stream: AudioStream = load(path)
	_streams[path] = stream
	return stream


func play_sfx(sfx_name: String, volume_db := 0.0, pitch := 1.0) -> void:
	if not GameManager.sfx_on:
		return
	var stream := _load(SFX_DIR + sfx_name + ".wav")
	if stream == null:
		return
	for player in _sfx_players:
		if not player.playing:
			player.stream = stream
			player.volume_db = volume_db
			player.pitch_scale = pitch
			player.play()
			return


func play_music(track: String) -> void:
	if track == _current_track and _music_player.playing:
		return
	_current_track = track
	if track.is_empty():
		_music_player.stop()
		return
	var stream := _load(MUSIC_DIR + track + ".wav")
	if stream == null:
		return
	if stream is AudioStreamWAV and stream.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		var bytes_per_frame := 1
		if stream.format == AudioStreamWAV.FORMAT_16_BITS:
			bytes_per_frame = 2
		if stream.stereo:
			bytes_per_frame *= 2
		stream.loop_end = stream.data.size() / bytes_per_frame
	_music_player.stream = stream
	_music_player.play()


func stop_music() -> void:
	play_music("")
