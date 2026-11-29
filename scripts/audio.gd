extends Node

# Autoload "Audio". Sound harness: Audio.play("flap"), Audio.music("shooter").
# Names map to paths in Config.SFX / Config.MUSIC; empty paths are silent.
# An SFX array picks a random variant; a MUSIC [intro, loop] pair plays the intro first.

signal drop   # an [intro, loop] track just moved from its intro into the loop

const VOICES : int = 12   # sounds that can overlap

var _voices : Array[AudioStreamPlayer] = []
var _next : int = 0
var _music : AudioStreamPlayer
var _track : String = ""
var _loop_after_intro : AudioStream = null
var _fade : Tween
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
	_music.finished.connect(_on_music_finished)
	add_child(_music)
	_warm()

# Loads every sound and track up front: a first-time load mid-run stalls a frame on web.
func _warm():
	for table in [Config.SFX, Config.MUSIC]:
		for entry in table.values():
			for path in (entry if entry is Array else [entry]):
				_load_path(path)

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
# A track of [intro, loop] plays the intro once, then the loop.
func music(track: String):
	if track == _track:
		return
	_track = track
	var entry = Config.MUSIC.get(track, "") if track != "" else ""
	var intro : AudioStream = null
	var stream : AudioStream = null
	if entry is Array:
		intro = _load_path(entry[0])
		stream = _load_path(entry[1])
	else:
		stream = _load(Config.MUSIC, track) if track != "" else null
	if stream and "loop" in stream:
		stream.loop = true
	_loop_after_intro = stream if intro else null
	if _fade:
		_fade.kill()   # a newer request wins over a fade still in progress
	_fade = create_tween()
	if _music.playing:
		_fade.tween_property(_music, "volume_db", -40.0, Config.MUSIC_FADE)
	_fade.tween_callback(func():
		_music.stop()
		_music.volume_db = 0.0
		_music.stream = intro if intro else stream
		if _music.stream:
			_music.play())

func _on_music_finished():
	if _loop_after_intro:
		_music.stream = _loop_after_intro
		_loop_after_intro = null
		_music.play()
		drop.emit()

# True while an [intro, loop] track is (about to be) in its intro.
func in_intro() -> bool:
	return _loop_after_intro != null

func _load(table: Dictionary, name: String) -> AudioStream:
	if not table.has(name):
		if not _warned.has(name):
			_warned[name] = true
			push_warning("Audio: '%s' is not listed in config.gd" % name)
		return null
	var path = table[name]
	if path is Array:
		path = path.pick_random() if not path.is_empty() else ""
	return _load_path(path)

func _load_path(path: String) -> AudioStream:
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
