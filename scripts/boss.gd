extends "res://scripts/enemy.gd"

# A boss: an enemy (same scene, hits and kill) with its own movement and attacks.
# `type` is a Config.BOSSES entry. It flies in like an enemy, then sweeps up and down
# and runs its attacks in order. Shots of an attack are queued and fired over time,
# so freezing the node (process disabled) also freezes its attacks.

signal hp_changed(hp, max_hp)
signal summon(type_name, count, pos)   # waves.gd spawns the minions

var max_hp : int = 1
var _sweep : float = 0.0
var _pause : float = 0.0
var _next_attack : int = 0
var _raging : bool = false
var _queue : Array = []   # [seconds until it fires, Callable]

func _ready():
	super()
	max_hp = hp
	_pause = _roll(type.pause)

func _physics_process(delta):
	if not arrived:
		super(delta)   # fly-in
		return
	var speed = type.rage_speedup if _raging else 1.0
	_sweep += delta * type.sweep_speed * speed
	position = slot + Vector2(0, sin(_sweep) * type.sweep_range)
	if not _queue.is_empty():
		_run_queue(delta * speed)
		return
	_pause -= delta * speed
	if _pause <= 0.0:
		_pause = _roll(type.pause)
		_attack(type.attacks[_next_attack])
		_next_attack = (_next_attack + 1) % type.attacks.size()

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

func _aim() -> Vector2:
	if is_instance_valid(target) and target.global_position.x < global_position.x:
		return global_position.direction_to(target.global_position)
	return Vector2.LEFT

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
		$Sprite2D.modulate = type.rage_tint
