extends Area2D

# Player lasers break anything with take_hit(); hostile ones only hurt the bird.
signal hit

@export var velocity : Vector2 = Vector2(900, 0)
@export var hostile : bool = false

func _physics_process(delta):
	position += velocity * delta
	if not get_viewport_rect().grow(50).has_point(position):
		queue_free()

func _on_area_entered(area):
	if not hostile and area.has_method("take_hit"):
		area.take_hit()
		queue_free()

func _on_body_entered(_body):
	if hostile:
		hit.emit()
		queue_free()
