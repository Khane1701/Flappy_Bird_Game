extends Area2D

# Hazard + shootable (see layers.gd). Flies in to its formation slot, then drifts around it.
# The fly-in eases into the slot, then the drift fades in, so there is never a snap.
# Its type (Config.ENEMY_TYPES) can add a gun of its own and/or dives at the bird.

signal killed(pos)               # global position
signal shoot(pos, velocity)

var type : Dictionary = {}
var art : String = ""            # art file name (Sprites.find), set by waves
var hp : int = 1
var slot : Vector2
var row : int = 0
var target : Node2D              # the bird: aimed at by guns, chased by dives
var arrived : bool = false       # in formation (can be picked for formation fire)
var diving : bool = false
var _t : float = randf() * TAU
var _freq : float = randf_range(1.5, 3.0)
var _wander_weight : float = 0.0
var _gun_cd : float = 0.0
var _dive_cd : float = 0.0
var _windup : float = 0.0
var _dive_vel : Vector2

func _ready():
	scale = Vector2.ONE * type.get("scale", 1.0)
	var path = Sprites.find(art)
	if path != "":
		$Sprite2D.texture = load(path)
		$Sprite2D.flip_h = false
		$Sprite2D.scale = Sprites.art_scale(self)
	else:
		$Sprite2D.modulate = type.get("tint", Color.WHITE)
	if type.has("gun"):
		_gun_cd = _roll(type.gun.delay)
	if type.has("dive"):
		_dive_cd = _roll(type.dive.delay)

func _roll(range_: Array) -> float:
	return randf_range(range_[0], range_[1])

func _physics_process(delta):
	if diving:
		_dive(delta)
		return
	if not arrived:
		position = position.lerp(slot, 1.0 - exp(-Config.ENEMY_FLY_IN_EASE * delta))
		arrived = position.distance_to(slot) < 1.5
		return
	# drift fades in after arriving, so there is no snap
	_t += delta * _freq
	_wander_weight = min(1.0, _wander_weight + delta)
	position = slot + Vector2(sin(_t), cos(_t * 1.3)) * Config.ENEMY_WANDER * _wander_weight
	if type.has("gun"):
		_tick_gun(delta)
	if type.has("dive"):
		_tick_dive(delta)

func _tick_gun(delta):
	var gun : Dictionary = type.gun
	_gun_cd -= delta
	if _gun_cd > 0.0:
		return
	_gun_cd = _roll(gun.delay)
	var dir = Vector2.LEFT
	if gun.get("aim", false) and is_instance_valid(target) and target.global_position.x < global_position.x:
		dir = global_position.direction_to(target.global_position)
	for angle in gun.get("shots", [0.0]):
		shoot.emit(global_position, dir.rotated(deg_to_rad(angle)) * gun.get("speed", Config.ENEMY_BULLET.speed))

# Shakes for `windup` seconds as a warning, then leaves the formation.
func _tick_dive(delta):
	_dive_cd -= delta
	if _dive_cd > 0.0:
		return
	if _windup <= 0.0:
		_windup = type.dive.get("windup", 0.4)
	_windup -= delta
	$Sprite2D.position = Vector2(randf_range(-3, 3), randf_range(-3, 3))
	if _windup > 0.0:
		return
	$Sprite2D.position = Vector2.ZERO
	diving = true
	arrived = false
	_dive_vel = Vector2.LEFT * type.dive.speed
	Audio.play("enemy_dive")

# Homes in on the bird until it passes it, then flies straight. Once off screen it
# loops back in from the right and flies to its slot again.
func _dive(delta):
	var d : Dictionary = type.dive
	if is_instance_valid(target) and global_position.x > target.global_position.x + 20:
		var turn = _dive_vel.angle_to(global_position.direction_to(target.global_position))
		_dive_vel = _dive_vel.rotated(clamp(turn, -d.turn * delta, d.turn * delta))
	global_position += _dive_vel * delta
	rotation = _dive_vel.angle() - PI   # sprite faces left
	var screen = get_viewport_rect().size
	var p = global_position
	if p.x < -60 or p.y < -80 or p.y > screen.y + 80:
		diving = false
		rotation = 0.0
		_wander_weight = 0.0
		_dive_cd = _roll(d.delay)
		global_position = Vector2(screen.x + 60, get_parent().to_global(slot).y)
		reset_physics_interpolation()

func take_hit(damage: int = 1):
	if hp <= 0:   # already dying (two hits in one frame)
		return
	hp -= damage
	if hp <= 0:
		Fx.burst(get_parent(), global_position, type.get("tint", Color.WHITE))
		Audio.play("enemy_die")
		killed.emit(global_position)
		queue_free()
	else:
		Audio.play("enemy_hit")
		modulate = Color.WHITE * 2.0
		create_tween().tween_property(self, "modulate", Color.WHITE, 0.15)
