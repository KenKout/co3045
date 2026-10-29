extends Node
## Sound effects pool and music player. All streams live in res://assets/audio.

const SFX := ["ui_click", "pickup", "deliver", "spill", "honk", "whistle", "caught", "bonk",
	"tick", "order", "tray_drop", "hide", "win", "lose"]
const POOL_SIZE := 10

var _streams := {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var _music_name := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("Music")
	_ensure_bus("SFX")
	for n in SFX:
		_streams[n] = load("res://assets/audio/%s.wav" % n)
	for _i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)
	apply_volumes()


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) == -1:
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")


func apply_volumes() -> void:
	_set_bus_linear("Master", Save.setting("master"))
	_set_bus_linear("Music", Save.setting("music"))
	_set_bus_linear("SFX", Save.setting("sfx"))


func _set_bus_linear(bus_name: String, v: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(idx, v <= 0.001)


func play(sfx_name: String, pitch_jitter := 0.06, volume_db := 0.0) -> void:
	if not _streams.has(sfx_name):
		push_warning("unknown sfx " + sfx_name)
		return
	var p := _pool[_next]
	_next = (_next + 1) % POOL_SIZE
	p.stream = _streams[sfx_name]
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.volume_db = volume_db
	p.play()


func music(track: String) -> void:
	if track == _music_name and _music.playing:
		return
	_music_name = track
	var s: AudioStreamWAV = load("res://assets/audio/%s.wav" % track)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(s.get_length() * s.mix_rate)
	_music.stream = s
	_music.volume_db = -4.0
	_music.play()


func stop_music() -> void:
	_music_name = ""
	_music.stop()
