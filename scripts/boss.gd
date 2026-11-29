extends "res://scripts/enemy.gd"

# A boss: an enemy (same scene, hits and kill) with its own movement and attacks.
# `type` is a Config.BOSSES entry. It flies in like an enemy, then sweeps up and down
# and runs its attacks in order. Everything runs in _physics_process (shot queue, beam
# aiming, charge), so freezing the node (process disabled) also freezes its attacks.
# Attacks that move the boss (beam, charge) take over from the sweep until they end.

signal hp_changed(hp, max_hp)
signal summon(type_name, count, pos)   # waves.gd spawns the minions
signal pipe(x, y, gap, fade)           # main's pipes.gd spawns a scrolling pipe pair

const BEAM = preload("res://scripts/effects/beam.gd")
const PIPE = preload("res://scenes/pipe.tscn")

var max_hp : int = 1
var _sweep : float = 0.0
var _pause : float = 0.0
var _next_attack : int = 0
var _raging : bool = false
var _queue : Array = []        # [seconds until it fires, Callable]
var _move : Dictionary = {}    # attack that owns movement (beam / charge), empty = sweeping
var _move_t : float = 0.0
var _phase : int = 0           # charge: 0 windup, 1 dash, 2 return
var _hold_y : float            # charge: locked lane
var _tell : float = 0.0        # telegraph time left before _pending fires
var _pending : Dictionary = {}

func _ready():
	super()
	max_hp = hp
	_pause = _roll(type.pause)

func _physics_process(delta):
	if not arrived:
		super(delta)   # fly-in
		return
	delta *= type.rage_speedup if _raging else 1.0
	if not _move.is_empty():
		_run_move(delta)
		return
	_sweep += delta * type.sweep_speed
	position = _sweep_pos()
	if not _queue.is_empty():
		_run_queue(delta)
		return
	if not _pending.is_empty():
		_telegraph(delta)
		return
	_pause -= delta
	if _pause <= 0.0:
		_pause = _roll(type.pause)
		_pending = type.attacks[_next_attack]
		_tell = Config.BOSS_TELEGRAPH
		_next_attack = (_next_attack + 1) % type.attacks.size()

# Every attack is announced: the boss flashes bright for Config.BOSS_TELEGRAPH s first.
func _telegraph(delta):
	_tell -= delta
	var lit = 1.0 + Config.BOSS_FLASH * (0.5 + 0.5 * sin(_tell * 40.0))
	$Sprite2D.self_modulate = Color(lit, lit, lit)
	if _tell <= 0.0:
		$Sprite2D.self_modulate = Color.WHITE
		var a = _pending
		_pending = {}
		_attack(a)

func _sweep_pos() -> Vector2:
	return slot + Vector2(0, sin(_sweep) * type.sweep_range)

func _run_queue(delta):
	for item in _queue:
		item[0] -= delta
	while not _queue.is_empty() and _queue[0][0] <= 0.0:
		_queue.pop_front()[1].call()

func _attack(a: Dictionary):
	match a.kind:
		"spread":
			var dir = _aim() if a.get("aim", false) else Vector2.LEFT
			for angle in a.shots:
				_shoot(dir.rotated(deg_to_rad(angle)), a.speed)
		"burst":
			for i in a.count:
				_queue.append([i * a.interval, func(): _shoot(_aim(), a.speed)])
		"spiral":
			for i in a.count:
				var dir = Vector2.LEFT.rotated(deg_to_rad(a.from + i * a.step))
				_queue.append([i * a.interval, func(): _shoot(dir, a.speed)])
		"summon":
			summon.emit(a.type, a.count, global_position)
		"beam":
			_start_move(a)
			for pod in a.get("pods", [null]):
				_beam(a, pod)
			Audio.play("beam_warn")
		"charge":
			_start_move(a)
			_phase = 0
			var line = BEAM.new()   # warning line along the lane it will ram
			line.cfg = {warn = a.windup, time = 0.0, width = 24.0 * scale.y, color = type.rage_tint}
			line.scale = Vector2.ONE / scale
			line.position = Vector2(-20, 0)
			line.length = global_position.x - 20 * scale.x
			add_child(line)
		"wall":
			for i in a.count:
				_queue.append([i * a.interval, func(): _wall(a)])
		"pipes":
			for i in a.count:
				_queue.append([i * a.interval, func(): pipe.emit(global_position.x - 40.0 * scale.x + a.get("back", 0.0), _gap_y(a.gap), a.gap, a.fade)])
		"crusher":
			_crusher(a)

# One beam of a "beam" attack. pod = null: from the mouth, left to the screen edge.
# pod = a point on the art (art pixels from the sprite's center): fires from the core
# outward through it, drawn behind the boss so the art stays visible.
func _beam(a: Dictionary, pod):
	var beam = BEAM.new()
	beam.cfg = a
	beam.scale = Vector2.ONE / scale   # draw in screen pixels
	if pod == null:
		beam.position = Vector2(-20, 0)
		beam.length = global_position.x - 20 * scale.x
	else:
		beam.show_behind_parent = true
		beam.rotation = pod.angle() + PI   # the beam is drawn toward -x
		beam.length = 1400.0               # past any screen edge
	add_child(beam)

func _start_move(a: Dictionary):
	_move = a
	_move_t = 0.0

# beam: slides to the bird's lane while warning, then holds still while firing.
# charge: shakes and picks the bird's lane, dashes left to `reach`, eases back.
func _run_move(delta):
	var a = _move
	_move_t += delta
	match a.kind:
		"beam":
			if _move_t < a.warn:
				position.y = move_toward(position.y, _target_y(), a.track * delta)
			elif _move_t >= a.warn + a.time:
				_end_move()
		"charge":
			match _phase:
				0:   # tracks the bird, then locks its lane for the last part of the windup
					if _move_t < a.windup * a.lock:
						position.y = move_toward(position.y, _target_y(), a.track * delta)
					$Sprite2D.position = Vector2(randf_range(-4, 4), randf_range(-4, 4))
					if _move_t >= a.windup:
						$Sprite2D.position = Vector2.ZERO
						_hold_y = position.y
						_phase = 1
						Audio.play("enemy_dive")
				1:
					position.x -= a.speed * delta
					if global_position.x <= a.reach:
						_phase = 2
				2:
					position = position.lerp(_sweep_pos(), 1.0 - exp(-4.0 * delta))
					if position.distance_to(_sweep_pos()) < 3.0:
						_end_move()

func _end_move():
	_move = {}
	# resume the sweep from the boss's current height, so there is no jump
	_sweep = asin(clamp((position.y - slot.y) / type.sweep_range, -1.0, 1.0))
	position = _sweep_pos()

func _target_y() -> float:
	if is_instance_valid(target):
		return clamp(get_parent().to_local(target.global_position).y, slot.y - type.sweep_range, slot.y + type.sweep_range)
	return position.y

func _aim() -> Vector2:
	if is_instance_valid(target) and target.global_position.x < global_position.x:
		return global_position.direction_to(target.global_position)
	return Vector2.LEFT

# A random gap height that fits in the play area.
func _gap_y(gap: float) -> float:
	var height : float = get_parent().play_height
	return randf_range(gap / 2 + 40.0, height - gap / 2 - 40.0)

# A pipe pair on the bird's column: a harmless ghost for `warn` s showing where the gap
# will be, then solid for `time` s, then it fades away.
func _crusher(a: Dictionary):
	var p = PIPE.instantiate()
	p.gap = a.gap
	var x = target.global_position.x if is_instance_valid(target) else 100.0
	p.position = get_parent().to_local(Vector2(x, _gap_y(a.gap)))
	get_parent().add_child(p)
	var t = p.fade_in(a.warn)
	t.tween_interval(a.time)
	t.tween_callback(p.set_solid.bind(false))
	t.tween_property(p, "modulate:a", 0.0, 0.3)
	t.tween_callback(p.queue_free)
	Audio.play("pipe_hit")

# A column of bullets down the whole play area with one gap, at a random height.
func _wall(a: Dictionary):
	var height : float = get_parent().play_height
	var gap_y = randf_range(a.gap, height - a.gap)
	var x = global_position.x - 40.0 * scale.x
	var y = a.spacing / 2
	while y < height:
		if abs(y - gap_y) > a.gap / 2:
			shoot.emit(Vector2(x, y), Vector2.LEFT * a.speed)
		y += a.spacing
	Audio.play("enemy_shoot")

func _shoot(dir: Vector2, speed: float):
	shoot.emit(global_position + dir * 40.0, dir * speed)

func take_hit(damage: int = 1):
	if hp <= 0:
		return
	if hp - damage <= 0:
		Fx.burst(get_parent(), global_position, type.tint, 80, Vector2(50, 30), 2.0)
	super(damage)
	hp_changed.emit(max(hp, 0), max_hp)
	if not _raging and hp > 0 and hp <= max_hp * type.rage_at:
		_raging = true
		$Sprite2D.modulate = Color.WHITE.lerp(type.rage_tint, Config.BOSS_RAGE_TINT)
