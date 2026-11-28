extends CharacterBody2D

# Flappy movement + a hurtbox that checks for hazards every tick, so staying inside
# one keeps hurting once invulnerability ends. Main decides what a hurt means.

signal hurt

const GRAVITY : int = 1000
const MAX_VEL : int = 600
const FLAP_SPEED: int = -500
var flying : bool = false
var falling : bool = false
const START_POS = Vector2(100, 400)

func _ready():
	reset()

func reset():
	falling = false
	flying = false
	velocity = Vector2.ZERO
	position = START_POS
	set_rotation(0)
	$lives.reset()
	$gun.reset()

func _physics_process(delta):
	if flying or falling:
		velocity.y += GRAVITY * delta
		#terminal velocity
		if velocity.y > MAX_VEL:
			velocity.y = MAX_VEL
		if flying:
			set_rotation(deg_to_rad(velocity.y * 0.05))
			$AnimatedSprite2D.play()
		elif falling:
			set_rotation(PI/2)
			$AnimatedSprite2D.stop()
		move_and_collide(velocity * delta)
	else:
		$AnimatedSprite2D.stop()
	_check_hazards()

func _check_hazards():
	for area in $hurtbox.get_overlapping_areas():
		if area.has_method("consume"):
			area.consume()
		if not $lives.invulnerable:
			hurt.emit()

func flap():
	velocity.y = FLAP_SPEED
