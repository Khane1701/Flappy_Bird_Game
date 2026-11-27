extends Node2D

# Spawns lasers. Player lasers break pipes and enemies; enemy lasers hit the bird and pipes.

signal bird_hit

@export var laser_scene : PackedScene
@export var player_speed : float = 900.0
@export var enemy_speed : float = 450.0
@export var enemy_color : Color = Color(0.5, 1, 0.4)

func reset():
	for c in get_children():
		c.queue_free()

func fire_player(pos: Vector2):
	_fire(pos, Vector2(player_speed, 0), false)

func fire_enemy(pos: Vector2):
	var laser = _fire(pos, Vector2(-enemy_speed, 0), true)
	laser.modulate = enemy_color
	laser.hit.connect(bird_hit.emit)

# Deferred add: lasers are often fired from inside physics callbacks.
func _fire(pos: Vector2, velocity: Vector2, hostile: bool) -> Node:
	var laser = laser_scene.instantiate()
	laser.position = pos
	laser.velocity = velocity
	laser.hostile = hostile
	add_child.call_deferred(laser)
	return laser
