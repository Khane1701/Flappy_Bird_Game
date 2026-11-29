extends Node

# Applies pickups (Config.PICKUPS) to the bird. Each pickup has a `type`, handled by
# `_apply_<type>(cfg)` below, where cfg is that pickup's config entry.
# To add a type: add one function here (plus an effect script if it needs a body).

signal status_changed(text)

const Shield = preload("res://scripts/effects/shield.gd")
const Reflector = preload("res://scripts/effects/reflector.gd")

@onready var bird = get_parent()
@onready var gun = bird.get_node("gun")
@onready var lives = bird.get_node("lives")

var _shield : Node = null
var _reflector : Node = null
var _invincible_left : float = 0.0
var _status : String = ""
var _names = {}   # pickup type -> `name` of the last one applied, for the HUD status

func reset():
	for n in [_shield, _reflector]:
		if is_instance_valid(n):
			n.queue_free()
	_shield = null
	_reflector = null
	_invincible_left = 0.0
	bird.get_node("AnimatedSprite2D").modulate = Color.WHITE
	_set_status("")

# True while something protects the bird from losing lives.
func protected() -> bool:
	return _invincible_left > 0.0 or is_instance_valid(_shield)

func apply(kind: String):
	var cfg : Dictionary = Config.PICKUPS[kind]
	var handler = "_apply_" + cfg.type
	_names[cfg.type] = cfg.get("name", kind.to_upper())
	if has_method(handler):
		call(handler, cfg)
	else:
		push_warning("Pickup '%s' has unknown type '%s'" % [kind, cfg.type])

# --- Types ------------------------------------------------------------------

func _apply_weapon(cfg):
	gun.set_weapon(cfg.weapon, cfg.duration)

func _apply_rapid_fire(cfg):
	gun.speed_up(cfg.factor)

func _apply_extra_life(_cfg):
	lives.add()

func _apply_invincible(cfg):
	_invincible_left = max(_invincible_left, cfg.duration)

func _apply_shield(cfg):
	if not is_instance_valid(_shield):
		_shield = Shield.new()
		bird.add_child.call_deferred(_shield)
	_shield.setup(cfg)

func _apply_reflector(cfg):
	if not is_instance_valid(_reflector):
		_reflector = Reflector.new()
		bird.add_child.call_deferred(_reflector)
	_reflector.setup(cfg)

# --- Timers and status --------------------------------------------------------

func _physics_process(delta):
	if _invincible_left > 0.0:
		_invincible_left -= delta
		var sprite = bird.get_node("AnimatedSprite2D")
		if _invincible_left > 0.0:
			sprite.modulate = Color.from_hsv(fmod(Time.get_ticks_msec() / 500.0, 1.0), 0.5, 1.0)
		else:
			sprite.modulate = Color.WHITE
			Audio.play("powerup_end")
	_set_status(_describe())

func _describe() -> String:
	var parts = []
	if gun.weapon != "single":
		parts.append(_names.get("weapon", gun.weapon.to_upper()) + (" %ds" % ceil(gun.weapon_left) if gun.weapon_left > 0.0 else ""))
	if is_instance_valid(_shield):
		parts.append("%s %d HP %ds" % [_names.shield, _shield.hp, ceil(_shield.time_left)])
	if is_instance_valid(_reflector):
		parts.append("%s %ds" % [_names.reflector, ceil(_reflector.time_left)])
	if _invincible_left > 0.0:
		parts.append("%s %ds" % [_names.invincible, ceil(_invincible_left)])
	return "\n".join(parts)

func _set_status(text: String):
	if text != _status:
		_status = text
		status_changed.emit(text)
