extends Node2D

# A pipe pair: two independently breakable halves around a gap, plus a score zone.

signal scored

var number : int = 0   # spawn order this run (set by pipes.gd)
var gap : float = Config.PIPE_GAP   # set before adding to the tree

func _ready():
	set_opening(gap / 2)

# How far each half sits from the middle (the crusher animates this).
func set_opening(half_gap: float):
	for half in [get_node_or_null("lower"), get_node_or_null("upper")]:   # either may be shot off
		if half:
			half.position.y = half_gap if half.name == "lower" else -half_gap

func _on_score_zone_area_entered(_area):
	scored.emit()
