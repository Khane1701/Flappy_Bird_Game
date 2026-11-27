extends Area2D

signal hit           # touched the bird
signal killed(pos)   # destroyed by lasers (global position)

@export var hp : int = 1
@export var speed : float = 300.0              # fly-in speed
@export var wander : Vector2 = Vector2(14, 10) # idle drift around its slot

var slot : Vector2   # formation position it flies in to and holds
var row : int = 0
var arrived : bool = false
var _t : float = randf() * TAU
var _freq : float = randf_range(1.5, 3.0)

func _ready():
	add_to_group("enemies")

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
		killed.emit(global_position)
		queue_free()
	else:
		modulate = Color.WHITE * 2.0
		create_tween().tween_property(self, "modulate", Color.WHITE, 0.15)

func _on_body_entered(_body):
	hit.emit()
