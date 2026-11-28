extends Area2D

# Breakout-style paddle in front of the bird (pickup type "reflector"). Enemy bullets
# that touch it are sent back as bouncing player bullets (laser.gd `reflect`).

var time_left : float
var _cfg : Dictionary
var _shape : RectangleShape2D = RectangleShape2D.new()

func setup(cfg: Dictionary):
	_cfg = cfg
	time_left = cfg.duration
	_shape.size = Vector2(14, cfg.height)
	queue_redraw()

func _ready():
	top_level = true   # stays upright while the bird tilts
	collision_layer = 0
	collision_mask = Layers.HAZARD
	var col = CollisionShape2D.new()
	col.shape = _shape
	add_child(col)
	_follow()
	reset_physics_interpolation()

func _follow():
	global_position = get_parent().global_position + Vector2(_cfg.offset, 0)

func _physics_process(delta):
	_follow()
	time_left -= delta
	if time_left <= 0.0:
		Audio.play("powerup_end")
		queue_free()
		return
	modulate.a = 0.35 + 0.65 * abs(sin(time_left * 8.0)) if time_left < 2.0 else 1.0
	var half = _shape.size.y / 2
	for area in get_overlapping_areas():
		if area.has_method("reflect") and area.velocity.x < 0:
			area.reflect((area.global_position.y - global_position.y) / half, _cfg)

func _draw():
	var r = Rect2(-_shape.size / 2, _shape.size)
	draw_rect(r, Color(_cfg.color, 0.9))
	draw_rect(r, Color(0.1, 0.1, 0.1), false, 2.0)
