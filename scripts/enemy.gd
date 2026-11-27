extends Area2D

signal hit           # touched the bird
signal killed(pos)   # destroyed by lasers (global position)

@export var hp : int = 1
@export var speed : float = 300.0

var slot : Vector2      # formation position it flies in to and holds
var arrived : bool = false

func _physics_process(delta):
	if not arrived:
		position = position.move_toward(slot, speed * delta)
		arrived = position == slot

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
