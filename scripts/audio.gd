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
var _in_intro : bool = false   # an [intro, loop] track is playing its intro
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
	add_child(_music)
	_warm()

# Sounds and music are WAV (QOA): starting an Ogg Vorbis stream costs 5-200 ms on web, every play.
# Looping music loops through its import settings (edit/loop_mode).
# Loads every sound and track up front, and plays each sound once silently: a first-time
# load or play mid-run stalls a frame on web.
func _warm():
	var p = AudioStreamPlayer.new()
	p.volume_db = -80.0
	add_child(p)
	for entry in Config.SFX.values():
		for path in (entry if entry is Array else [entry]):
			if path != "":
				p.stream = _load_path(path)
				p.play()
	p.queue_free()
	for table in [Config.SFX, Config.MUSIC]:
		for entry in table.values():
			if table == Config.MUSIC:
				if entry is Array:
					_interactive(entry[0], entry[1])
				elif entry != "":
					_interactive("", entry)
			else:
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
# A track of [intro, loop] plays the intro once, then the loop, with no gap at the drop.
func music(track: String):
	if track == _track:
		return
	_track = track
	var entry = Config.MUSIC.get(track, "") if track != "" else ""
	var stream : AudioStream = null
	if entry is Array:
		stream = _interactive(entry[0], entry[1])
	elif entry != "":
		stream = _interactive("", entry)
	_in_intro = entry is Array
	if _fade:
		_fade.kill()   # a newer request wins over a fade still in progress
	_fade = create_tween()
	if _music.playing:
		_fade.tween_property(_music, "volume_db", -40.0, Config.MUSIC_FADE)
	_fade.tween_callback(func():
		_music.stop()
		_music.volume_db = 0.0
		_music.stream = stream
		if _music.stream:
			_music.play())

# Emits `drop` once the intro has handed over to the loop.
func _process(_delta):
	if _in_intro and _music.playing and _music.stream is AudioStreamInteractive \
			and _music.get_stream_playback().get_current_clip_index() == 1:
		_in_intro = false
		drop.emit()

# Every track plays as an AudioStreamInteractive: [intro ->] loop. On web, starting a plain
# looping stream stalls ~150 ms; this starts at once and hands over to the loop seamlessly.
func _interactive(intro_path: String, loop_path: String) -> AudioStream:
	var key = intro_path + "|" + loop_path
	if _cache.has(key):
		return _cache[key]
	var clips = [_load_path(intro_path), _load_path(loop_path)].filter(func(c): return c != null)
	if clips.is_empty():
		return null
	var s = AudioStreamInteractive.new()
	s.clip_count = clips.size()
	for i in clips.size():
		s.set_clip_stream(i, clips[i])
	if clips.size() == 2:
		s.set_clip_auto_advance(0, AudioStreamInteractive.AUTO_ADVANCE_ENABLED)
		s.set_clip_auto_advance_next_clip(0, 1)
	s.initial_clip = 0
	_cache[key] = s
	return s

# True while an [intro, loop] track is (about to be) in its intro.
func in_intro() -> bool:
	return _in_intro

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
