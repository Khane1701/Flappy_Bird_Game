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
		Fx.burst(get_parent(), global_position + Vector2(0, -60 if flipped else 60), Color(0.45, 0.75, 0.25), 24)
		Audio.play("pipe_break")
		queue_free()
	else:
		Audio.play("pipe_hit")
		modulate = Color.WHITE * 2.0
		create_tween().tween_property(self, "modulate", Color.WHITE, 0.15)
