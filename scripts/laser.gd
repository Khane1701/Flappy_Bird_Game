extends Area2D

# One projectile, configured by lasers.gd. Collision layers decide what it can hit.
# Optional behaviours: pierce (pass through targets), wave (sideways wobble),
# bounce (ricochet off the top/bottom of the play area, used by reflected bullets).

var velocity : Vector2 = Vector2.ZERO
var damage : int = 1
var pierce : int = 0
var wave_amp : float = 0.0
var wave_freq : float = 0.0
var bounce : bool = false
var play_height : float = 768.0

var _base : Vector2   # position without the wave wobble
var _t : float = 0.0

func _ready():
	_base = position
	rotation = velocity.angle()

func _physics_process(delta):
	_t += delta
	_base += velocity * delta
	if bounce and ((_base.y < 0 and velocity.y < 0) or (_base.y > play_height and velocity.y > 0)):
		velocity.y = -velocity.y
		rotation = velocity.angle()
	position = _base + Vector2(0, sin(_t * wave_freq * TAU) * wave_amp)
	var screen = get_viewport_rect().size
	if _base.x < -60 or _base.x > screen.x + 60 or _base.y < -100 or _base.y > screen.y + 100:
		queue_free()

func _on_area_entered(area):
	area.take_hit(damage)
	pierce -= 1
	if pierce < 0:
		queue_free()

# Enemy bullet touched the bird or its shield.
func consume():
	queue_free()

# Enemy bullet hit the reflector paddle: becomes a bouncing player bullet. Like Breakout,
# the angle depends on where it hit the paddle (`offset` -1 top .. 1 bottom).
func reflect(offset: float, cfg: Dictionary):
	velocity = Vector2.RIGHT.rotated(deg_to_rad(cfg.max_angle) * clamp(offset, -1.0, 1.0)) * cfg.speed
	rotation = velocity.angle()
	collision_layer = Layers.PLAYER_BULLET
	collision_mask = Layers.ENEMY
	damage = cfg.damage
	bounce = true
	modulate = cfg.bullet_color
	Audio.play("reflect")
