extends Node2D

# Spawns pickups that drift right to left, on a timer and as enemy drops.
# Kinds and looks are in config.gd; effects are applied by main.gd via `collected`.

signal collected(kind)

@export var pickup_scene : PackedScene
var play_height : float = 768.0   # set by main: top of the ground
var lives : int = 0                # set by main: bird lives, for `last_life_mult`
var _timer : Timer

func _ready():
	_timer = Timer.new()
	_timer.wait_time = Config.PICKUP_SPAWN_DELAY
	_timer.timeout.connect(func(): spawn(Vector2(get_viewport_rect().size.x + 30, randf_range(80, play_height - 80))))
	add_child(_timer)

func reset():
	_timer.stop()
	for c in get_children():
		if c is not Timer:
			c.queue_free()

func start():
	_timer.start()

# Each pickup rolls its own `chance`, in random order; at most one drops per kill.
func try_drop(pos: Vector2):
	var kinds = Config.PICKUPS.keys()
	kinds.shuffle()
	for k in kinds:
		if randf() < _chance(k):
			spawn(pos, k)
			return

func spawn(pos: Vector2, kind: String = _random_kind()):
	var pickup = pickup_scene.instantiate()
	pickup.position = pos
	pickup.setup(kind)
	pickup.collected.connect(collected.emit)
	add_child.call_deferred(pickup)

# Timed spawns: weighted by each entry's `chance`.
func _random_kind() -> String:
	var total = 0.0
	for k in Config.PICKUPS:
		total += _chance(k)
	var r = randf() * total
	for k in Config.PICKUPS:
		r -= _chance(k)
		if r <= 0.0:
			return k
	return Config.PICKUPS.keys()[0]

func _chance(kind: String) -> float:
	var cfg : Dictionary = Config.PICKUPS[kind]
	var c : float = cfg.get("chance", 0.0)
	return c * cfg.get("last_life_mult", 1.0) if lives == 1 else c
