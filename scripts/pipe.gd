extends Node2D

# A pipe pair: two independently breakable halves around a gap, plus a score zone.

signal scored

func _ready():
	$lower.position.y = Config.PIPE_GAP / 2
	$upper.position.y = -Config.PIPE_GAP / 2

func _on_score_zone_area_entered(_area):
	scored.emit()
	Audio.play("score")
