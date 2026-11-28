extends Marker2D

# Fires the current weapon (Config.WEAPONS) automatically (Config.AUTO_FIRE) or while
# "shoot" is held. Emits muzzle position + weapon; lasers.gd spawns the bullets.

signal fired(pos, weapon)

var enabled : bool = false
var delay : float                 # base delay, lowered by rapid_fire
var weapon : String = "single"
var weapon_left : float = 0.0     # seconds until back to "single"; 0 = keep
var _cooldown : float = 0.0

func reset():
	enabled = false
	delay = Config.FIRE_DELAY
	weapon = "single"
	weapon_left = 0.0
	_cooldown = 0.0

func speed_up(factor: float):
	delay = max(Config.MIN_FIRE_DELAY, delay * factor)

func set_weapon(new_weapon: String, duration: float):
	weapon = new_weapon
	weapon_left = duration

func _physics_process(delta):
	if weapon_left > 0.0:
		weapon_left -= delta
		if weapon_left <= 0.0:
			weapon = "single"
			Audio.play("powerup_end")
	_cooldown -= delta
	if enabled and _cooldown <= 0.0 and (Config.AUTO_FIRE or Input.is_action_pressed("shoot")):
		_cooldown = delay * Config.WEAPONS[weapon].delay
		fired.emit(global_position, weapon)
