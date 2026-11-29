extends Node2D

# Spawns, scrolls and recycles pipe pairs (pipe.tscn). Bosses can add their own (spawn_at).

signal scored

@export var pipe_scene : PackedScene
const SPAWN_OFFSET : int = 100

var center_y : float = 384.0   # set by main: middle of the play area
var layout : Array = []   # fixed gap offsets for the first pipes (set by main); random after
var _count : int = 0
var auto_spawn : bool = true   # off during boss fights (set by main)
var _timer : Timer

func _ready():
	_timer = Timer.new()
	_timer.wait_time = Config.PIPE_SPAWN_DELAY
	_timer.timeout.connect(func(): if auto_spawn: spawn())
	add_child(_timer)

func reset():
	_timer.stop()
	_count = 0
	auto_spawn = true
	for c in get_children():
		if c is not Timer:
			c.queue_free()

func start():
	_timer.start()

func spawn():
	var pipe = pipe_scene.instantiate()
	var offset = layout[_count] if _count < layout.size() else randi_range(-Config.PIPE_GAP_RANGE, Config.PIPE_GAP_RANGE)
	_count += 1
	pipe.number = _count
	pipe.position = Vector2(get_viewport_rect().size.x + SPAWN_OFFSET, center_y + offset)
	pipe.scored.connect(scored.emit)
	add_child(pipe)

# A pipe pair at x, its gap centred on y, fading in over `fade` s. Scrolls like the rest.
func spawn_at(x: float, y: float, gap: float, fade: float):
	var pipe = pipe_scene.instantiate()
	pipe.gap = gap
	pipe.position = Vector2(x, y)
	pipe.scored.connect(scored.emit)
	add_child(pipe)
	pipe.fade_in(fade)

# Pipe number n (1 = first this run), or null if not on screen.
func get_pipe(n: int) -> Node2D:
	for p in get_children():
		if p is not Timer and p.number == n and not p.is_queued_for_deletion():
			return p
	return null

func _physics_process(_delta):
	if _timer.is_stopped():
		return
	for p in get_children():
		if p is Timer:
			continue
		p.position.x -= Config.SCROLL_SPEED
		if p.position.x < -100:
			p.queue_free()
