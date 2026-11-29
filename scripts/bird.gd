extends CharacterBody2D

# Flappy movement + a hurtbox that checks for hazards every tick, so staying inside
# one keeps hurting once invulnerability ends. Main decides what a hurt means.

signal hurt

var flying : bool = false
var falling : bool = false
var hovering : bool = false   # title / ready screen: bob in place, wings flapping
var gravity_scale : float = 1.0
var _hover_t : float = 0.0

func _ready():
	reset()

func reset():
	falling = false
	flying = false
	gravity_scale = 1.0
	hovering = false
	_hover_t = 0.0
	velocity = Vector2.ZERO
	position = Config.BIRD_START
	rotation = 0
	reset_physics_interpolation()
	$lives.reset()
	$gun.reset()
	$powerups.reset()

func _physics_process(delta):
	if flying or falling:
		velocity.y = min(velocity.y + Config.GRAVITY * gravity_scale * delta, Config.MAX_FALL_SPEED)
		if flying:
			rotation = deg_to_rad(velocity.y * 0.05)
			$AnimatedSprite2D.play()
		else:
			rotation = PI / 2
			$AnimatedSprite2D.stop()
		move_and_collide(velocity * delta)
	elif hovering:
		_hover_t += delta * Config.HOVER_SPEED
		position.y = Config.BIRD_START.y + sin(_hover_t) * Config.HOVER_RANGE
		$AnimatedSprite2D.play()
	else:
		$AnimatedSprite2D.stop()
	_check_hazards()

func _check_hazards():
	for area in $hurtbox.get_overlapping_areas():
		if area.has_method("consume"):
			area.consume()
		if not is_protected():
			hurt.emit()

# Blinking after a hit, a shield, or invincibility.
func is_protected() -> bool:
	return $lives.invulnerable or $powerups.protected()

func flap():
	velocity.y = Config.FLAP_SPEED
	Audio.play("flap")
