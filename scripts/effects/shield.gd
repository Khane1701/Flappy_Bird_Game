extends Area2D

# Bubble around the bird (pickup type "shield"). While it exists the bird takes no damage.
# Bullets cost 1 hp each; touching enemies/pipes costs 1 hp per contact_cooldown.
# Gone when hp or time runs out.

var hp : int
var time_left : float
var _cfg : Dictionary
var _contact_cd : float = 0.0
var _shape : CircleShape2D = CircleShape2D.new()

func setup(cfg: Dictionary):
	_cfg = cfg
	hp = cfg.hp
	time_left = cfg.duration
	_shape.radius = cfg.radius
	queue_redraw()

func _ready():
	collision_layer = 0
	collision_mask = Layers.HAZARD
	var col = CollisionShape2D.new()
	col.shape = _shape
	add_child(col)

func _physics_process(delta):
	time_left -= delta
	_contact_cd -= delta
	if time_left <= 0.0:
		Audio.play("powerup_end")
		queue_free()
		return
	modulate.a = 0.35 + 0.65 * abs(sin(time_left * 8.0)) if time_left < 2.0 else 1.0
	for area in get_overlapping_areas():
		if area.has_method("consume"):
			area.consume()
			_damage()
		elif _contact_cd <= 0.0:
			_contact_cd = _cfg.contact_cooldown
			_damage()

func _damage():
	if hp <= 0:
		return
	hp -= 1
	queue_redraw()
	if hp <= 0:
		Audio.play("shield_break")
		Fx.burst(get_parent().get_parent(), global_position, _cfg.color, 20)
		queue_free()
	else:
		Audio.play("shield_hit")

func _draw():
	var c : Color = _cfg.get("color", Color(0.45, 0.8, 1))
	draw_circle(Vector2.ZERO, _shape.radius, Color(c, 0.18))
	draw_arc(Vector2.ZERO, _shape.radius, 0, TAU, 48, Color(c, 0.9), 2.0 + hp)
