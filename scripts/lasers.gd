extends Node2D

# Spawns lasers. Collision layers decide what each kind can hit (see layers.gd):
# player lasers hit shootables (pipes, enemies); enemy lasers are hazards blocked by solids (pipes).

@export var laser_scene : PackedScene

func reset():
	for c in get_children():
		c.queue_free()

func fire_player(pos: Vector2):
	_fire(pos, Vector2(Config.PLAYER_LASER_SPEED, 0), Layers.PLAYER_BULLET, Layers.SHOOTABLE, Config.PLAYER_LASER_COLOR)
	Audio.play("shoot")

func fire_enemy(pos: Vector2):
	_fire(pos, Vector2(-Config.ENEMY_LASER_SPEED, 0), Layers.HAZARD, Layers.SOLID, Config.ENEMY_LASER_COLOR)
	Audio.play("enemy_shoot")

# Deferred add: lasers are often fired from inside physics callbacks.
func _fire(pos: Vector2, velocity: Vector2, layer: int, mask: int, color: Color):
	var laser = laser_scene.instantiate()
	laser.position = pos
	laser.velocity = velocity
	laser.collision_layer = layer
	laser.collision_mask = mask
	laser.modulate = color
	add_child.call_deferred(laser)
