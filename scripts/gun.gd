extends Marker2D

# Fires automatically (Config.AUTO_FIRE) or while "shoot" is held.
# Emits the muzzle position; lasers.gd spawns the laser.

signal fired(pos)

var enabled : bool = false
var delay : float
var _cooldown : float = 0.0

func reset():
	enabled = false
	delay = Config.FIRE_DELAY
	_cooldown = 0.0

func speed_up(factor: float):
	delay = max(Config.MIN_FIRE_DELAY, delay * factor)

func _physics_process(delta):
	_cooldown -= delta
	if enabled and _cooldown <= 0.0 and (Config.AUTO_FIRE or Input.is_action_pressed("shoot")):
		_cooldown = delay
		fired.emit(global_position)
