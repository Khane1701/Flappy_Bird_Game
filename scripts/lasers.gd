extends Node2D

# Spawns bullets. Player weapons are data in Config.WEAPONS.
# Layers decide hits (see layers.gd): player bullets hit shootables (pipes, enemies);
# enemy bullets are hazards blocked by solids (pipes).

@export var laser_scene : PackedScene
var play_height : float = 768.0   # set by main: top of the ground

func reset():
	for c in get_children():
		c.queue_free()

func fire_player(pos: Vector2, weapon: String):
	var w = Config.WEAPONS[weapon]
	for angle in w.shots:
		var laser = _make(pos, Vector2.RIGHT.rotated(deg_to_rad(angle)) * w.speed, Layers.PLAYER_BULLET, Layers.SHOOTABLE, w.color)
		laser.damage = w.damage
		laser.pierce = w.get("pierce", 0)
		laser.scale = Vector2.ONE * w.get("size", 1.0)
		laser.wave_amp = w.get("wave_amp", 0.0)
		laser.wave_freq = w.get("wave_freq", 0.0)
		add_child.call_deferred(laser)
	Audio.play("shoot")

func fire_enemy(pos: Vector2):
	add_child.call_deferred(_make(pos, Vector2(-Config.ENEMY_LASER_SPEED, 0), Layers.HAZARD, Layers.SOLID, Config.ENEMY_LASER_COLOR))
	Audio.play("enemy_shoot")

func _make(pos: Vector2, velocity: Vector2, layer: int, mask: int, color: Color) -> Node:
	var laser = laser_scene.instantiate()
	laser.position = pos
	laser.velocity = velocity
	laser.collision_layer = layer
	laser.collision_mask = mask
	laser.modulate = color
	laser.play_height = play_height
	return laser
