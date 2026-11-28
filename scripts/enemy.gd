extends Area2D

# Hazard + shootable (see layers.gd). Flies in to its formation slot, then drifts around it.
# The fly-in eases into the slot, then the drift fades in, so there is never a snap.

signal killed(pos)   # global position

var hp : int = 1
var tint : Color = Color.WHITE
var slot : Vector2
var row : int = 0
var arrived : bool = false
var _t : float = randf() * TAU
var _freq : float = randf_range(1.5, 3.0)
var _wander_weight : float = 0.0

func _ready():
	$Sprite2D.modulate = tint

func _physics_process(delta):
	if not arrived:
		position = position.lerp(slot, 1.0 - exp(-Config.ENEMY_FLY_IN_EASE * delta))
		arrived = position.distance_to(slot) < 1.5
		return
	# drift fades in after arriving, so there is no snap
	_t += delta * _freq
	_wander_weight = min(1.0, _wander_weight + delta)
	position = slot + Vector2(sin(_t), cos(_t * 1.3)) * Config.ENEMY_WANDER * _wander_weight

func take_hit(damage: int = 1):
	hp -= damage
	if hp <= 0:
		Fx.burst(get_parent(), global_position, tint)
		Audio.play("enemy_die")
		killed.emit(global_position)
		queue_free()
	else:
		Audio.play("enemy_hit")
		modulate = Color.WHITE * 2.0
		create_tween().tween_property(self, "modulate", Color.WHITE, 0.15)
