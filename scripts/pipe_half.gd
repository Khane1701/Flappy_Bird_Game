extends Area2D

# One half of a pipe pair. Built pointing down from the gap; `flipped` points it up.

@export var flipped : bool = false
var hp : int = Config.PIPE_HP

func _ready():
	if flipped:
		for c in get_children():
			c.position.y = -c.position.y
		$Sprite2D.flip_v = true

func take_hit(damage: int = 1):
	hp -= damage
	if hp <= 0:
		_splash()
		Audio.play("pipe_break")
		queue_free()
	else:
		Audio.play("pipe_hit")
		modulate = Color.WHITE * 2.0
		create_tween().tween_property(self, "modulate", Color.WHITE, 0.15)

# Particles over the whole half (sprite area), plus a few big chunks.
func _splash():
	var center = $Sprite2D.global_position
	var extents = $Sprite2D.texture.get_size() / 2
	Fx.burst(get_parent(), center, Config.PIPE_COLOR, Config.PIPE_BREAK_PARTICLES, extents)
	Fx.burst(get_parent(), center, Config.PIPE_COLOR.darkened(0.35), Config.PIPE_BREAK_PARTICLES / 5, extents * Vector2(1, 0.6), 2.5)
	Fx.burst(get_parent(), global_position, Color.WHITE, 12)
