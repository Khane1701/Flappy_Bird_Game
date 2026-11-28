extends Node2D

# Spawns pickups that drift right to left, on a timer and as enemy drops.
# Kinds and looks are in config.gd; effects are applied by main.gd via `collected`.

signal collected(kind)

@export var pickup_scene : PackedScene
var play_height : float = 768.0   # set by main: top of the ground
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

func try_drop(pos: Vector2):
	if randf() < Config.PICKUP_DROP_CHANCE:
		spawn(pos)

func spawn(pos: Vector2):
	var pickup = pickup_scene.instantiate()
	pickup.position = pos
	var kind = _random_kind()
	pickup.setup(kind, Config.PICKUPS[kind].color, Config.PICKUPS[kind].letter)
	pickup.collected.connect(collected.emit)
	add_child.call_deferred(pickup)

# Weighted by each entry's `weight` in Config.PICKUPS.
func _random_kind() -> String:
	var total = 0.0
	for k in Config.PICKUPS:
		total += Config.PICKUPS[k].get("weight", 1.0)
	var r = randf() * total
	for k in Config.PICKUPS:
		r -= Config.PICKUPS[k].get("weight", 1.0)
		if r <= 0.0:
			return k
	return Config.PICKUPS.keys()[0]
