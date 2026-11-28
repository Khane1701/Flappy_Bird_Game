extends Node2D

# Spawns lasers. Collision layers decide what each kind can hit (see layers.gd):
# player lasers hit shootables (pipes, enemies); enemy lasers are hazards blocked by solids (pipes).

@export var laser_scene : PackedScene
@export var player_speed : float = 900.0
@export var enemy_speed : float = 450.0
@export var player_color : Color = Color(1, 0.3, 0.3)
@export var enemy_color : Color = Color(1, 0.75, 0.1)

func reset():
	for c in get_children():
		c.queue_free()

func fire_player(pos: Vector2):
	_fire(pos, Vector2(player_speed, 0), Layers.PLAYER_BULLET, Layers.SHOOTABLE, player_color)

func fire_enemy(pos: Vector2):
	_fire(pos, Vector2(-enemy_speed, 0), Layers.HAZARD, Layers.SOLID, enemy_color)

# Deferred add: lasers are often fired from inside physics callbacks.
func _fire(pos: Vector2, velocity: Vector2, layer: int, mask: int, color: Color):
	var laser = laser_scene.instantiate()
	laser.position = pos
	laser.velocity = velocity
	laser.collision_layer = layer
	laser.collision_mask = mask
	laser.modulate = color
	add_child.call_deferred(laser)
