extends Node2D

# Spawns, scrolls and recycles pipe pairs (pipe.tscn).

signal scored

@export var pipe_scene : PackedScene
const SPAWN_OFFSET : int = 100

var center_y : float = 384.0   # set by main: middle of the play area
var _timer : Timer

func _ready():
	_timer = Timer.new()
	_timer.wait_time = Config.PIPE_SPAWN_DELAY
	_timer.timeout.connect(spawn)
	add_child(_timer)

func reset():
	_timer.stop()
	for c in get_children():
		if c is not Timer:
			c.queue_free()

func start():
	_timer.start()

func spawn():
	var pipe = pipe_scene.instantiate()
	pipe.position = Vector2(get_viewport_rect().size.x + SPAWN_OFFSET, center_y + randi_range(-Config.PIPE_GAP_RANGE, Config.PIPE_GAP_RANGE))
	pipe.scored.connect(scored.emit)
	add_child(pipe)

# The leftmost pipe the bird hasn't scored yet, or null.
func next_pipe() -> Node2D:
	var best : Node2D = null
	for p in get_children():
		if p is Timer or p.is_queued_for_deletion() or p.passed:
			continue
		if best == null or p.position.x < best.position.x:
			best = p
	return best

func _physics_process(_delta):
	if _timer.is_stopped():
		return
	for p in get_children():
		if p is Timer:
			continue
		p.position.x -= Config.SCROLL_SPEED
		if p.position.x < -100:
			p.queue_free()
