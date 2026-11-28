extends Area2D

# Boss laser beam (boss.gd "beam" attack). Built in code, no .tscn.
# A thin flashing warning line for `warn` seconds (harmless), then a thick hazard beam
# for `time` seconds. It runs from its origin (the boss's mouth) left to x = 0, and is
# a child of the boss, so it follows the boss up and down.
# No consume(): the bird can't absorb it, only dodge it (a shield takes contact damage).

var cfg : Dictionary
var length : float = 800.0   # px to the left edge, set by the boss
var _t : float = 0.0
var _firing : bool = false
var _shape := RectangleShape2D.new()
var _col := CollisionShape2D.new()

func _ready():
	collision_layer = Layers.HAZARD
	collision_mask = 0
	_col.shape = _shape
	_col.disabled = true   # harmless while warning (toggling the shape re-checks overlaps)
	add_child(_col)
	_shape.size = Vector2(length, cfg.width * 0.7)   # a little forgiving
	_col.position = Vector2(-length / 2, 0)

func _physics_process(delta):
	_t += delta
	if not _firing and _t >= cfg.warn:
		_firing = true
		_col.set_deferred("disabled", false)
		Audio.play("beam")
	if _t >= cfg.warn + cfg.time:
		queue_free()
	queue_redraw()

func _draw():
	var c : Color = cfg.color
	if not _firing:
		var a = 0.35 + 0.35 * sin(_t * 30.0)
		draw_line(Vector2.ZERO, Vector2(-length, 0), Color(c, a), 3.0)
		return
	var left = 1.0 - (_t - cfg.warn) / cfg.time   # shrinks out at the end
	var h = cfg.width * (0.4 + 0.6 * min(1.0, left * 4.0))
	draw_rect(Rect2(-length, -h / 2, length, h), Color(c, 0.85))
	draw_rect(Rect2(-length, -h / 4, length, h / 2), Color(1, 1, 1, 0.9))
