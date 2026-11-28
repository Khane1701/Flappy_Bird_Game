extends Area2D

# Moves straight, hits whatever its collision mask allows (set by lasers.gd), then vanishes.

@export var velocity : Vector2 = Vector2(900, 0)

func _physics_process(delta):
	position += velocity * delta
	if not get_viewport_rect().grow(50).has_point(position):
		queue_free()

func _on_area_entered(area):
	area.take_hit()
	queue_free()

# Called by the bird's hurtbox when an enemy bullet touches it.
func consume():
	queue_free()
