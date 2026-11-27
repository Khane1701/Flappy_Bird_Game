extends Node2D

# Space-invaders style formation: each wave flies in from the right, holds its slots,
# bobs up and down together and shoots at the bird. Next wave starts when it's cleared.

signal wave_started(number)
signal enemy_killed(pos)
signal fire(pos)
signal bird_hit

@export var enemy_scene : PackedScene
var play_height : float = 768.0   # set by main: top of the ground

# One entry per wave. After the last one it repeats with +1 hp per extra wave.
const WAVES = [
	{rows = 3, cols = 1, hp = 1, fire_delay = 2.0},
	{rows = 4, cols = 2, hp = 1, fire_delay = 1.6},
	{rows = 5, cols = 2, hp = 2, fire_delay = 1.3},
	{rows = 5, cols = 3, hp = 2, fire_delay = 1.0},
]
const ROW_GAP : float = 90.0
const COL_GAP : float = 90.0
const RIGHT_MARGIN : float = 80.0
const BOB : float = 80.0
const BOB_SPEED : float = 1.2
const NEXT_WAVE_DELAY : float = 1.5

var wave : int = 0
var alive : int = 0
var _t : float = 0.0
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

func _process(delta):
	_t += delta
	position.y = sin(_t * BOB_SPEED) * BOB

func reset():
	wave = 0
	alive = 0
	_t = 0.0
	position.y = 0
	_fire_timer.stop()
	_next_timer.stop()
	for c in get_children():
		if c is not Timer:
			c.queue_free()

func start_next_wave():
	var cfg = WAVES[min(wave, WAVES.size() - 1)]
	var extra_hp = max(0, wave - WAVES.size() + 1)
	var width = get_viewport_rect().size.x
	wave += 1
	wave_started.emit(wave)
	for c in cfg.cols:
		for r in cfg.rows:
			var e = enemy_scene.instantiate()
			e.slot = Vector2(width - RIGHT_MARGIN - c * COL_GAP, play_height / 2 + (r - (cfg.rows - 1) / 2.0) * ROW_GAP)
			e.position = e.slot + Vector2(width / 2, 0)
			e.hp = cfg.hp + extra_hp
			e.hit.connect(bird_hit.emit)
			e.killed.connect(_on_enemy_killed)
			add_child.call_deferred(e)
			alive += 1
	_fire_timer.start(cfg.fire_delay)

func _on_enemy_killed(pos: Vector2):
	alive -= 1
	enemy_killed.emit(pos)
	if alive <= 0:
		_fire_timer.stop()
		_next_timer.start(NEXT_WAVE_DELAY)

func _on_fire_timer():
	var shooters = get_children().filter(func(c): return c is not Timer and c.arrived and not c.is_queued_for_deletion())
	if shooters:
		fire.emit(shooters.pick_random().global_position)
