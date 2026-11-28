extends Area2D

signal hit

func _on_area_entered(_area):
	hit.emit()
