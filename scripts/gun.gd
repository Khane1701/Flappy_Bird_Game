extends Marker2D

# Fires automatically (auto_fire) or while "shoot" is held. Emits the muzzle position; something else spawns the laser.

signal fired(pos)

@export var base_delay : float = 0.35
@export var auto_fire : bool = true
const MIN_DELAY : float = 0.08

var enabled : bool = false
var delay : float
var _cooldown : float = 0.0

func reset():
	enabled = false
	delay = base_delay
	_cooldown = 0.0

func speed_up(factor: float):
	delay = max(MIN_DELAY, delay * factor)

func _physics_process(delta):
	_cooldown -= delta
	if enabled and _cooldown <= 0.0 and (auto_fire or Input.is_action_pressed("shoot")):
		_cooldown = delay
		fired.emit(global_position)
