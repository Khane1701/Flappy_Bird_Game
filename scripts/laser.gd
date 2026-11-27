extends Area2D

signal hit   # hostile laser touched the bird

@export var velocity : Vector2 = Vector2(900, 0)
@export var hostile : bool = false

func _physics_process(delta):
	position += velocity * delta
	if not get_viewport_rect().grow(50).has_point(position):
		queue_free()

# Anything with take_hit() absorbs the laser; enemies ignore their own fire.
func _on_area_entered(area):
	if not area.has_method("take_hit") or (hostile and area.is_in_group("enemies")):
		return
	area.take_hit()
	queue_free()

func _on_body_entered(_body):
	if hostile:
		hit.emit()
		queue_free()
