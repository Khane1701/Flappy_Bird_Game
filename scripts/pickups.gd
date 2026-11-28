extends Node2D

# Spawns pickups that drift right to left, on a timer and as enemy drops. Effects are applied by whoever
# listens to `collected` (main.gd), so new kinds only need an entry here and a case there.

signal collected(kind)

@export var pickup_scene : PackedScene
@export var spawn_delay : float = 8.0
@export var drop_chance : float = 0.25
const KINDS = {
	"rapid_fire": {color = Color(1, 0.85, 0.2), letter = "R"},
	"extra_life": {color = Color(1, 0.45, 0.6), letter = "+"},
}

var play_height : float = 768.0   # set by main: top of the ground
var _timer : Timer

func _ready():
	_timer = Timer.new()
	_timer.wait_time = spawn_delay
	_timer.timeout.connect(func(): spawn(Vector2(get_viewport_rect().size.x + 30, randf_range(80, play_height - 80))))
	add_child(_timer)

func reset():
	_timer.stop()
	for c in get_children():
		if c is not Timer:
			c.queue_free()

func start():
	_timer.start()

func try_drop(pos: Vector2):
	if randf() < drop_chance:
		spawn(pos)

func spawn(pos: Vector2):
	var pickup = pickup_scene.instantiate()
	pickup.position = pos
	var kind = KINDS.keys().pick_random()
	pickup.setup(kind, KINDS[kind].color, KINDS[kind].letter)
	pickup.collected.connect(collected.emit)
	add_child.call_deferred(pickup)
