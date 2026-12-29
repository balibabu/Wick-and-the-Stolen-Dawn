extends Node

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"
const MUSIC_FORMATS := ["ogg", "wav"]
const SFX_POOL_SIZE := 10
const MUSIC_BUS := "Music"
const SFX_BUS := "SFX"
const FADE_TIME := 1.0
const SILENT_DB := -60.0

var _sfx_players: Array[AudioStreamPlayer] = []
var _music_players: Array[AudioStreamPlayer] = []
var _active := 0
var _streams := {}
var _current_track := ""
var _fade: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in SFX_POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = SFX_BUS
		add_child(player)
		_sfx_players.append(player)
	for i in 2:
		var music := AudioStreamPlayer.new()
		music.bus = MUSIC_BUS
		add_child(music)
		_music_players.append(music)
	refresh_settings()


func refresh_settings() -> void:
	_apply_bus(MUSIC_BUS, GameManager.music_on, GameManager.music_volume)
	_apply_bus(SFX_BUS, GameManager.sfx_on, GameManager.sfx_volume)


func _apply_bus(bus_name: String, enabled: bool, volume: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, not enabled)
	AudioServer.set_bus_volume_db(index, linear_to_db(clampf(volume, 0.0, 1.0)))


func _exit_tree() -> void:
	for player in _music_players:
		player.stop()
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


func _load_music(track: String) -> AudioStream:
	for format in MUSIC_FORMATS:
		var stream := _load(MUSIC_DIR + track + "." + format)
		if stream != null:
			_enable_loop(stream)
			return stream
	return null


func _enable_loop(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	elif stream is AudioStreamWAV and stream.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		var bytes_per_frame := 2 if stream.format == AudioStreamWAV.FORMAT_16_BITS else 1
		if stream.stereo:
			bytes_per_frame *= 2
		stream.loop_end = stream.data.size() / bytes_per_frame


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
	if track == _current_track:
		return
	_current_track = track
	if _fade:
		_fade.kill()
	var from := _music_players[_active]
	_active = 1 - _active
	var to := _music_players[_active]
	var stream := _load_music(track)
	var fading := from.playing
	if fading:
		_fade = create_tween().set_parallel()
		_fade_out(from)
	if stream == null:
		return
	to.stream = stream
	to.volume_db = SILENT_DB if fading else 0.0
	to.play()
	if fading:
		_fade_in(to)


func _fade_out(player: AudioStreamPlayer) -> void:
	_fade.tween_method(func(value: float): player.volume_db = linear_to_db(maxf(value, 0.001)), 1.0, 0.0, FADE_TIME)
	_fade.chain().tween_callback(player.stop)


func _fade_in(player: AudioStreamPlayer) -> void:
	_fade.tween_method(func(value: float): player.volume_db = linear_to_db(maxf(value, 0.001)), 0.001, 1.0, FADE_TIME)


func stop_music() -> void:
	play_music("")
