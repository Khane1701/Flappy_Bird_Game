extends Node2D

# A pipe pair: two independently breakable halves around a gap, plus a score zone.

signal scored

var number : int = 0   # spawn order this run (set by pipes.gd)
var gap : float = Config.PIPE_GAP   # set before adding to the tree

func _ready():
	set_opening(gap / 2)

# Harmless (and unshootable) while not solid. Toggles the shapes, which re-checks overlaps.
func set_solid(on: bool):
	for half in [get_node_or_null("lower"), get_node_or_null("upper")]:
		if half:
			for c in half.get_children():
				if c is CollisionShape2D:
					c.set_deferred("disabled", not on)

# Boss pipes: a faint, harmless ghost for `duration` s (the warning), then solid.
func fade_in(duration: float) -> Tween:
	set_solid(false)
	modulate.a = 0.0
	var t = create_tween()
	t.tween_property(self, "modulate:a", 0.45, duration)
	t.tween_property(self, "modulate:a", 1.0, 0.08)
	t.tween_callback(set_solid.bind(true))
	return t

# How far each half sits from the middle (the crusher animates this).
func set_opening(half_gap: float):
	for half in [get_node_or_null("lower"), get_node_or_null("upper")]:   # either may be shot off
		if half:
			half.position.y = half_gap if half.name == "lower" else -half_gap

func _on_score_zone_area_entered(_area):
	scored.emit()
