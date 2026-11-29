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
		var laser = _make(pos, Vector2.RIGHT.rotated(deg_to_rad(angle)) * w.speed, Layers.PLAYER_BULLET, Layers.SHOOTABLE, w, "bullet_" + weapon)
		laser.damage = w.damage
		laser.pierce = w.get("pierce", 0)
		laser.wave_amp = w.get("wave_amp", 0.0)
		laser.wave_freq = w.get("wave_freq", 0.0)
		add_child.call_deferred(laser)
	Audio.play("shoot")

# `velocity` defaults to straight left at Config.ENEMY_BULLET.speed.
func fire_enemy(pos: Vector2, velocity: Vector2 = Vector2.ZERO):
	if velocity == Vector2.ZERO:
		velocity = Vector2.LEFT * Config.ENEMY_BULLET.speed
	add_child.call_deferred(_make(pos, velocity, Layers.HAZARD, Layers.SOLID, Config.ENEMY_BULLET, "bullet_enemy"))
	Audio.play("enemy_shoot")

# `look` is a config entry with color and size; `art` names its drawn sprite (Sprites.find).
func _make(pos: Vector2, velocity: Vector2, layer: int, mask: int, look: Dictionary, art: String) -> Node:
	var laser = laser_scene.instantiate()
	laser.position = pos
	laser.velocity = velocity
	laser.collision_layer = layer
	laser.collision_mask = mask
	laser.modulate = look.color
	laser.scale = Vector2.ONE * look.get("size", 1.0)
	laser.play_height = play_height
	if Sprites.use(laser, art, [laser.get_node("ColorRect")]):
		laser.modulate = Color.WHITE   # drawn art keeps its own colors
	return laser
