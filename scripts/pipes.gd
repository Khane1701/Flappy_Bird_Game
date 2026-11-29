extends Node2D

# Spawns, scrolls and recycles pipe pairs (pipe.tscn).

signal scored

@export var pipe_scene : PackedScene
const SPAWN_OFFSET : int = 100

var center_y : float = 384.0   # set by main: middle of the play area
var layout : Array = []   # fixed gap offsets for the first pipes (set by main); random after
var spacing : Dictionary = {}   # pipe number -> spawn delay scale (set by main)
var _count : int = 0
var _timer : Timer

func _ready():
	_timer = Timer.new()
	_timer.wait_time = Config.PIPE_SPAWN_DELAY
	_timer.timeout.connect(spawn)
	add_child(_timer)

func reset():
	_timer.stop()
	_count = 0
	for c in get_children():
		if c is not Timer:
			c.queue_free()

func start():
	_timer.start()

func spawn():
	var pipe = pipe_scene.instantiate()
	var offset = layout[_count] if _count < layout.size() else randi_range(-Config.PIPE_GAP_RANGE, Config.PIPE_GAP_RANGE)
	_count += 1
	if not _timer.is_stopped():   # delay until the next pipe
		_timer.start(Config.PIPE_SPAWN_DELAY * spacing.get(_count + 1, 1.0))
	pipe.position = Vector2(get_viewport_rect().size.x + SPAWN_OFFSET, center_y + offset)
	pipe.scored.connect(scored.emit)
	add_child(pipe)

func _physics_process(_delta):
	if _timer.is_stopped():
		return
	for p in get_children():
		if p is Timer:
			continue
		p.position.x -= Config.SCROLL_SPEED
		if p.position.x < -100:
			p.queue_free()
