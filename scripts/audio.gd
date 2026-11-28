extends Node

# Autoload "Audio". Sound harness: Audio.play("flap"), Audio.music("shooter").
# Names map to paths in Config.SFX / Config.MUSIC; empty paths are silent.

const VOICES : int = 12   # sounds that can overlap

var _voices : Array[AudioStreamPlayer] = []
var _next : int = 0
var _music : AudioStreamPlayer
var _track : String = ""
var _cache = {}
var _warned = {}

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("Music", Config.MUSIC_VOLUME_DB)
	_ensure_bus("SFX", Config.SFX_VOLUME_DB)
	for i in VOICES:
		var p = AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_voices.append(p)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)

func play(sound: String):
	var stream = _load(Config.SFX, sound)
	if stream == null:
		return
	var p = _voices[_next]
	_next = (_next + 1) % VOICES
	p.stream = stream
	p.pitch_scale = 1.0 + randf_range(-Config.SFX_PITCH_JITTER, Config.SFX_PITCH_JITTER)
	p.play()

# Crossfades to a track; "" fades out. Re-requesting the current track does nothing.
func music(track: String):
	if track == _track:
		return
	_track = track
	var stream = _load(Config.MUSIC, track) if track != "" else null
	if stream and "loop" in stream:
		stream.loop = true
	var t = create_tween()
	if _music.playing:
		t.tween_property(_music, "volume_db", -40.0, Config.MUSIC_FADE)
	t.tween_callback(func():
		_music.stop()
		_music.volume_db = 0.0
		_music.stream = stream
		if stream:
			_music.play())

func _load(table: Dictionary, name: String) -> AudioStream:
	if not table.has(name):
		if not _warned.has(name):
			_warned[name] = true
			push_warning("Audio: '%s' is not listed in config.gd" % name)
		return null
	var path : String = table[name]
	if path == "":
		return null
	if not _cache.has(path):
		_cache[path] = load(path)
	return _cache[path]

func _ensure_bus(bus: String, volume_db: float):
	if AudioServer.get_bus_index(bus) == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), volume_db)
