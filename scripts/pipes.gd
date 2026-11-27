extends Node2D

# Spawns, scrolls and recycles pipes. Pipes block lasers and break after a few hits (pipe.gd).

signal hit
signal scored

@export var pipe_scene : PackedScene
@export var spawn_delay : float = 1.5
@export var scroll_speed : int = 4   # px per physics tick
const SPAWN_OFFSET : int = 100
const GAP_RANGE : int = 200

var center_y : float = 384.0   # set by main: middle of the play area
var _timer : Timer

func _ready():
	_timer = Timer.new()
	_timer.wait_time = spawn_delay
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
	pipe.position = Vector2(get_viewport_rect().size.x + SPAWN_OFFSET, center_y + randi_range(-GAP_RANGE, GAP_RANGE))
	pipe.hit.connect(hit.emit)
	pipe.scored.connect(scored.emit)
	add_child(pipe)

func _physics_process(_delta):
	if _timer.is_stopped():
		return
	for p in get_children():
		if p is Timer:
			continue
		p.position.x -= scroll_speed
		if p.position.x < -100:
			p.queue_free()
