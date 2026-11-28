extends Area2D

# Hazard + shootable (see layers.gd). Flies in to its formation slot, then drifts around it.
# It always chases slot + drift, so there's no snap when it arrives.

signal killed(pos)   # global position

var hp : int = 1
var tint : Color = Color.WHITE
var slot : Vector2
var row : int = 0
var arrived : bool = false
var _t : float = randf() * TAU
var _freq : float = randf_range(1.5, 3.0)

func _ready():
	$Sprite2D.modulate = tint

func _physics_process(delta):
	_t += delta * _freq
	var target = slot + Vector2(sin(_t), cos(_t * 1.3)) * Config.ENEMY_WANDER
	if arrived:
		position = target
		return
	position = position.move_toward(target, Config.ENEMY_FLY_IN_SPEED * delta)
	arrived = position.distance_to(target) < 2.0

func take_hit():
	hp -= 1
	if hp <= 0:
		Fx.burst(get_parent(), global_position, tint)
		Audio.play("enemy_die")
		killed.emit(global_position)
		queue_free()
	else:
		Audio.play("enemy_hit")
		modulate = Color.WHITE * 2.0
		create_tween().tween_property(self, "modulate", Color.WHITE, 0.15)
