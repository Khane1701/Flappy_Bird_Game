extends Area2D

signal hit
signal scored

@export var hp : int = 3

func _on_body_entered(_body):
	hit.emit()

func _on_score_zone_body_entered(_body):
	scored.emit()

func take_hit():
	hp -= 1
	if hp <= 0:
		queue_free()
	else:
		modulate = Color.WHITE * 2.0
		create_tween().tween_property(self, "modulate", Color.WHITE, 0.15)
