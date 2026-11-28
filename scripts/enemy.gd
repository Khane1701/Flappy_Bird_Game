extends Area2D

# Hazard + shootable (see layers.gd). Flies in to its formation slot, then drifts around it.

signal killed(pos)   # global position

@export var hp : int = 1
@export var tint : Color = Color(0.4, 1, 0.4)
@export var speed : float = 300.0              # fly-in speed
@export var wander : Vector2 = Vector2(14, 10) # idle drift around its slot

var slot : Vector2
var row : int = 0
var arrived : bool = false
var _t : float = randf() * TAU
var _freq : float = randf_range(1.5, 3.0)

func _ready():
	$Sprite2D.modulate = tint

func _physics_process(delta):
	if not arrived:
		position = position.move_toward(slot, speed * delta)
		arrived = position == slot
		return
	_t += delta * _freq
	position = slot + Vector2(sin(_t), cos(_t * 1.3)) * wander

func take_hit():
	hp -= 1
	if hp <= 0:
		Fx.burst(get_parent(), global_position, tint)
		killed.emit(global_position)
		queue_free()
	else:
		modulate = Color.WHITE * 2.0
		create_tween().tween_property(self, "modulate", Color.WHITE, 0.15)
