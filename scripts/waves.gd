extends Node2D

# Space Invaders, sideways. Each wave flies in from the right into a grid, then the grid
# marches up and down in steps (glided, not snapped), creeping left at each turn. Only the
# front enemy of each row shoots. Marching and firing speed up as the wave thins out.
# Wave layouts and tuning live in config.gd.

signal wave_started(number)
signal enemy_killed(pos)
signal fire(pos)

@export var enemy_scene : PackedScene
var play_height : float = 768.0   # set by main: top of the ground

const GLIDE : float = 12.0   # how quickly the formation slides to each new step

var wave : int = 0
var alive : int = 0
var _total : int = 0
var _cfg : Dictionary
var _march : Vector2 = Vector2.ZERO   # stepped target; position glides toward it
var _dir : float = 1.0
var _step_left : float = 0.0
var _fire_timer : Timer
var _next_timer : Timer

func _ready():
	_fire_timer = _make_timer(_on_fire_timer)
	_next_timer = _make_timer(start_next_wave)
	_next_timer.one_shot = true

func _make_timer(cb: Callable) -> Timer:
	var t = Timer.new()
	t.timeout.connect(cb)
	add_child(t)
	return t

func reset():
	wave = 0
	alive = 0
	_fire_timer.stop()
	_next_timer.stop()
	_snap_to_origin()
	for c in get_children():
		if c is not Timer:
			c.queue_free()

func _snap_to_origin():
	_march = Vector2.ZERO
	_dir = 1.0
	position = Vector2.ZERO
	reset_physics_interpolation()

func start_next_wave():
	_cfg = Config.WAVES[min(wave, Config.WAVES.size() - 1)]
	var extra_hp = max(0, wave - Config.WAVES.size() + 1)
	var width = get_viewport_rect().size.x
	var rows : Array = _cfg.rows
	wave += 1
	_snap_to_origin()
	wave_started.emit(wave)
	Audio.play("wave")
	for c in _cfg.cols:
		for r in rows.size():
			var type = Config.ENEMY_TYPES[rows[r]]
			var e = enemy_scene.instantiate()
			e.row = r
			e.slot = Vector2(width - Config.RIGHT_MARGIN - c * Config.COL_GAP, play_height / 2 + (r - (rows.size() - 1) / 2.0) * Config.ROW_GAP)
			e.position = e.slot + Vector2(width / 2 + c * Config.COL_GAP, 0)
			e.hp = type.hp + extra_hp
			e.tint = type.tint
			e.killed.connect(_on_enemy_killed)
			add_child.call_deferred(e)
	alive = rows.size() * _cfg.cols
	_total = alive
	_fire_timer.start(_cfg.fire_delay)

func _physics_process(delta):
	position = position.lerp(_march, 1.0 - exp(-GLIDE * delta))
	if alive <= 0:
		return
	_step_left -= delta
	if _step_left > 0.0:
		return
	_step_left = lerp(Config.STEP_TIME.x, Config.STEP_TIME.y, _strength())
	_march.y += _dir * Config.MARCH_STEP
	if abs(_march.y) >= Config.MARCH_RANGE:
		_dir = -_dir
		_march.x -= Config.ADVANCE

# 1.0 with a full wave, approaching 0.0 as it's cleared.
func _strength() -> float:
	return float(alive - 1) / max(1, _total - 1)

func _on_enemy_killed(pos: Vector2):
	alive -= 1
	enemy_killed.emit(pos)
	if alive <= 0:
		_fire_timer.stop()
		_next_timer.start(Config.NEXT_WAVE_DELAY)

# Like the bottom row in Space Invaders: only the front (leftmost) enemy of each row fires.
func _on_fire_timer():
	var front = {}
	for e in get_children():
		if e is not Area2D or not e.arrived or e.is_queued_for_deletion():   # skip timers, fx
			continue
		if not front.has(e.row) or e.position.x < front[e.row].position.x:
			front[e.row] = e
	if front:
		fire.emit(front.values().pick_random().global_position)
	_fire_timer.wait_time = _cfg.fire_delay * lerp(Config.FIRE_SPEEDUP, 1.0, _strength())
