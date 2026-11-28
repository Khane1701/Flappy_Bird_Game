extends Node2D

# Space Invaders, sideways. Each wave flies in from the right into a grid, then the grid
# marches up and down in steps, creeping left at each turn. Only the front enemy of each
# row shoots. Marching and firing speed up as the wave thins out. Next wave on clear.

signal wave_started(number)
signal enemy_killed(pos)
signal fire(pos)

@export var enemy_scene : PackedScene
var play_height : float = 768.0   # set by main: top of the ground

# Enemy types, like the rows in Space Invaders.
const TYPES = [
	{hp = 1, tint = Color(0.4, 1, 0.4)},
	{hp = 2, tint = Color(0.45, 0.65, 1)},
	{hp = 3, tint = Color(0.85, 0.45, 1)},
]
# One entry per wave: `rows` lists the enemy type of each row (top to bottom).
# After the last wave it repeats with +1 hp per extra wave.
const WAVES = [
	{rows = [0, 0, 0], cols = 1, fire_delay = 2.0},
	{rows = [0, 1, 1, 0], cols = 2, fire_delay = 1.6},
	{rows = [1, 0, 2, 0, 1], cols = 2, fire_delay = 1.3},
	{rows = [2, 1, 0, 1, 2], cols = 3, fire_delay = 1.0},
]
const ROW_GAP : float = 90.0
const COL_GAP : float = 90.0
const RIGHT_MARGIN : float = 80.0
const MARCH_STEP : float = 16.0      # px per step
const MARCH_RANGE : float = 80.0     # how far up/down before turning
const ADVANCE : float = 20.0         # px left at each turn
const STEP_TIME : Vector2 = Vector2(0.08, 0.5)   # (wave nearly dead, wave full)
const FIRE_SPEEDUP : float = 0.4     # fire delay multiplier when one enemy is left
const NEXT_WAVE_DELAY : float = 1.5

var wave : int = 0
var alive : int = 0
var _total : int = 0
var _cfg : Dictionary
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
	position = Vector2.ZERO
	_fire_timer.stop()
	_next_timer.stop()
	for c in get_children():
		if c is not Timer:
			c.queue_free()

func start_next_wave():
	_cfg = WAVES[min(wave, WAVES.size() - 1)]
	var extra_hp = max(0, wave - WAVES.size() + 1)
	var width = get_viewport_rect().size.x
	wave += 1
	position = Vector2.ZERO
	_dir = 1.0
	wave_started.emit(wave)
	var rows : Array = _cfg.rows
	for c in _cfg.cols:
		for r in rows.size():
			var type = TYPES[rows[r]]
			var e = enemy_scene.instantiate()
			e.row = r
			e.slot = Vector2(width - RIGHT_MARGIN - c * COL_GAP, play_height / 2 + (r - (rows.size() - 1) / 2.0) * ROW_GAP)
			e.position = e.slot + Vector2(width / 2 + c * COL_GAP, 0)
			e.hp = type.hp + extra_hp
			e.tint = type.tint
			e.killed.connect(_on_enemy_killed)
			add_child.call_deferred(e)
	alive = rows.size() * _cfg.cols
	_total = alive
	_fire_timer.start(_cfg.fire_delay)

func _physics_process(delta):
	if alive <= 0:
		return
	_step_left -= delta
	if _step_left > 0.0:
		return
	_step_left = lerp(STEP_TIME.x, STEP_TIME.y, _strength())
	position.y += _dir * MARCH_STEP
	if abs(position.y) >= MARCH_RANGE:
		_dir = -_dir
		position.x -= ADVANCE

# 1.0 with a full wave, approaching 0.0 as it's cleared.
func _strength() -> float:
	return float(alive - 1) / max(1, _total - 1)

func _on_enemy_killed(pos: Vector2):
	alive -= 1
	enemy_killed.emit(pos)
	if alive <= 0:
		_fire_timer.stop()
		_next_timer.start(NEXT_WAVE_DELAY)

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
	_fire_timer.wait_time = _cfg.fire_delay * lerp(FIRE_SPEEDUP, 1.0, _strength())
