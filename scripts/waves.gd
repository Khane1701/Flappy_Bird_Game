extends Node2D

# Space Invaders, sideways. Each wave flies in from the right into a grid, then the grid
# sways up and down while creeping left. Only the front enemy of each row shoots.
# Swaying, creeping and firing all speed up as the wave thins out.
# Enemy types can also fire on their own or dive at the bird (see enemy.gd).
# The first waves come from Config.WAVES, later ones are generated (Config.WAVE_GEN) and
# get harder; every Config.BOSS_EVERY-th wave is a boss (boss.gd) instead of a grid,
# picked from shuffled laps of Config.BOSS_POOL.

signal wave_started(number, boss_name)   # boss_name is "" for normal waves
signal enemy_killed(pos, type)           # type: the ENEMY_TYPES / BOSSES entry
signal boss_hp(boss_name, hp, max_hp)
signal boss_progress(fraction, boss_name)   # 0..1 toward the next boss wave
signal fire(pos, velocity)
signal pipe(x, y, gap, fade)   # a boss spits out a pipe pair (main hands it to pipes.gd)

const BOSS_SCRIPT = preload("res://scripts/boss.gd")

@export var enemy_scene : PackedScene
var play_height : float = 768.0   # set by main: top of the ground
var target : Node2D               # set by main: the bird

var wave : int = 0
var _boss_picks : Array = []   # this run's bosses in order, drawn a lap at a time
var alive : int = 0
var _total : int = 0
var _cfg : Dictionary
var _phase : float = 0.0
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
	wave = Config.BOSS_EVERY - 1 if Config.DEBUG_BOSS != "" else 0
	_boss_picks.clear()
	alive = 0
	_fire_timer.stop()
	_next_timer.stop()
	_snap_to_origin()
	for c in get_children():
		if c is not Timer:
			c.queue_free()
	_emit_progress()

func _snap_to_origin():
	_phase = 0.0
	position = Vector2.ZERO
	reset_physics_interpolation()

func start_next_wave():
	wave += 1
	_cfg = wave_config(wave)
	_snap_to_origin()
	alive = 0
	if _cfg.has("boss"):
		_spawn_boss()
	else:
		_spawn_grid()
	_total = alive
	_emit_progress()
	wave_started.emit(wave, _cfg.boss.name if _cfg.has("boss") else "")
	Audio.play("wave")

# What wave `n` looks like:
#   {boss = BOSSES entry, repeat = times it came before}, or
#   {rows, cols, fire_delay, hp = extra hp, bullet = enemy bullet speed multiplier}
func wave_config(n: int) -> Dictionary:
	if n % Config.BOSS_EVERY == 0:
		var i = n / Config.BOSS_EVERY - 1
		var lap = i / Config.BOSS_POOL.size()
		var key = _boss_pick(i)
		var boss = _boss_for_lap(Config.BOSSES[key], lap)
		boss.art = key
		return {boss = boss, repeat = lap, bullet = pow(Config.BOSS_LOOP.bullet_speed, lap)}
	if n <= Config.WAVES.size():
		return Config.WAVES[n - 1].merged({hp = 0, bullet = 1.0})
	var g : Dictionary = Config.WAVE_GEN
	var level = n - Config.WAVES.size()
	return {
		rows = _random_rows(min(g.rows[1], g.rows[0] + (level - 1) / g.rows_every)),
		cols = min(g.cols[1], g.cols[0] + (level - 1) / g.cols_every),
		fire_delay = max(g.fire_delay[1], g.fire_delay[0] * pow(g.fire_decay, level - 1)),
		hp = (level - 1) / g.hp_every,
		bullet = min(g.bullet_max, 1.0 + g.bullet_speedup * level),
	}

# The i-th boss of this run (0 = first). Laps are shuffled copies of BOSS_POOL; a lap
# never starts with the boss that ended the last one.
func _boss_pick(i: int) -> String:
	if Config.DEBUG_BOSS != "":
		return Config.DEBUG_BOSS
	while _boss_picks.size() <= i:
		var lap = Config.BOSS_POOL.duplicate()
		lap.shuffle()
		if lap.size() > 1 and not _boss_picks.is_empty() and lap[0] == _boss_picks.back():
			lap.reverse()
		_boss_picks.append_array(lap)
	return _boss_picks[i]

# A boss entry scaled for its lap through BOSS_POOL (0 = first time). Bullet speed is
# scaled through the wave's `bullet` multiplier instead.
static func _boss_for_lap(b: Dictionary, lap: int) -> Dictionary:
	var s = b.duplicate()
	var k = Config.BOSS_LOOP
	s.hp = int(b.hp * pow(b.hp_growth, lap))
	s.points = int(b.points * pow(k.points, lap))
	s.sweep_speed = b.sweep_speed * pow(k.sweep_speed, lap)
	s.pause = [b.pause[0] * pow(k.pause, lap), b.pause[1] * pow(k.pause, lap)]
	return s

# Rolls the top half by weight and mirrors it, so formations look designed.
static func _random_rows(count: int) -> Array:
	var half = []
	for i in ceili(count / 2.0):
		half.append(_weighted(Config.WAVE_GEN.types))
	var rows = half.duplicate()
	for i in range(count / 2 - 1, -1, -1):
		rows.append(half[i])
	return rows

static func _weighted(weights: Dictionary) -> String:
	var total = 0.0
	for k in weights:
		total += weights[k]
	var r = randf() * total
	for k in weights:
		r -= weights[k]
		if r <= 0.0:
			return k
	return weights.keys()[0]

func _spawn_grid():
	var width = get_viewport_rect().size.x
	var rows : Array = _cfg.rows
	for c in _cfg.cols:
		for r in rows.size():
			var type : Dictionary = Config.ENEMY_TYPES[rows[r]]
			var slot = Vector2(width - Config.RIGHT_MARGIN - c * Config.COL_GAP, play_height / 2 + (r - (rows.size() - 1) / 2.0) * Config.ROW_GAP)
			var e = _spawn(rows[r], slot, slot + Vector2(width / 2 + c * Config.COL_GAP, 0), type.hp + _cfg.hp)
			e.row = r
	_fire_timer.start(_cfg.fire_delay)

func _spawn_boss():
	var b : Dictionary = _cfg.boss
	var width = get_viewport_rect().size.x
	var slot = Vector2(width - Config.RIGHT_MARGIN - 40, play_height / 2)
	var e = enemy_scene.instantiate()
	e.set_script(BOSS_SCRIPT)
	_setup(e, b, b.art, slot, slot + Vector2(width / 2, 0), b.hp)
	e.hp_changed.connect(func(hp, max_hp): boss_hp.emit(b.name, hp, max_hp))
	e.summon.connect(_on_summon.bind(b.get("max_minions", 4)))
	e.pipe.connect(pipe.emit)
	boss_hp.emit(b.name, e.hp, e.hp)

func _on_summon(type_name: String, count: int, from: Vector2, max_minions: int):
	var width = get_viewport_rect().size.x
	for i in min(count, max_minions - (alive - 1)):
		var slot = Vector2(width - Config.RIGHT_MARGIN - Config.COL_GAP * randi_range(2, 3), randf_range(100, play_height - 100))
		var type : Dictionary = Config.ENEMY_TYPES[type_name]
		_spawn(type_name, slot, to_local(from), type.hp)

func _spawn(type_name: String, slot: Vector2, from: Vector2, hp: int) -> Node:
	var e = enemy_scene.instantiate()
	_setup(e, Config.ENEMY_TYPES[type_name], type_name, slot, from, hp)
	return e

func _setup(e: Node, type: Dictionary, art: String, slot: Vector2, from: Vector2, hp: int):
	e.type = type
	e.art = art
	e.target = target
	e.slot = slot
	e.position = from
	e.hp = hp
	e.killed.connect(_on_enemy_killed.bind(type))
	e.shoot.connect(func(pos, vel): fire.emit(pos, vel * _cfg.get("bullet", 1.0)))
	add_child.call_deferred(e)
	alive += 1

func _physics_process(delta):
	if alive <= 0 or _cfg.has("boss"):   # bosses move on their own
		return
	var speed = lerp(Config.MARCH_SPEED.x, Config.MARCH_SPEED.y, _strength())
	_phase += speed * delta
	position.y = sin(_phase) * Config.MARCH_RANGE
	position.x -= Config.ADVANCE_SPEED * (speed / Config.MARCH_SPEED.y) * delta

# Waves cleared since the last boss (plus how much of the current one is cleared), out of
# the normal waves before the next boss. During a boss fight it counts toward the one after.
func _emit_progress():
	var n = Config.BOSS_EVERY
	var done = 0.0
	if wave % n != 0:   # wave 0 (not started) and boss waves count as 0
		done = (wave - 1) % n + 1.0 - float(alive) / max(1, _total)
	boss_progress.emit(clamp(done / (n - 1), 0.0, 1.0), wave_config((wave / n + 1) * n).boss.name)

# 1.0 with a full wave, approaching 0.0 as it's cleared.
func _strength() -> float:
	return float(alive - 1) / max(1, _total - 1)

func _on_enemy_killed(pos: Vector2, type: Dictionary):
	alive -= 1
	enemy_killed.emit(pos, type)
	_emit_progress()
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
		fire.emit(front.values().pick_random().global_position, Vector2.LEFT * Config.ENEMY_BULLET.speed * _cfg.bullet)
	_fire_timer.wait_time = _cfg.fire_delay * lerp(Config.FIRE_SPEEDUP, 1.0, _strength())
