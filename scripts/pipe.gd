extends Node2D

# A pipe pair: two independently breakable halves around a gap, plus a score zone.

signal scored

func _on_score_zone_area_entered(_area):
	scored.emit()
