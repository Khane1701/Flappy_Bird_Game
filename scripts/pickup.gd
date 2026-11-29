extends Area2D

# Drifts right to left; collected when the bird's hurtbox touches it (mask = player).
# Look: drawn art "pickup_<kind>" (Sprites.find), or the placeholder diamond from Config.PICKUPS.

signal collected(kind)

const BOB : float = 20.0

var kind : String = ""
var _t : float = 0.0
var _base_y : float

func setup(new_kind: String):
	kind = new_kind
	var cfg : Dictionary = Config.PICKUPS[kind]
	$Polygon2D.color = cfg.color
	$Label.text = cfg.letter
	Sprites.use(self, "pickup_" + kind, [$Polygon2D, $Label])

func _ready():
	_base_y = position.y

func _physics_process(delta):
	_t += delta
	position.x -= Config.PICKUP_SPEED * delta
	position.y = _base_y + sin(_t * 4.0) * BOB
	if position.x < -50:
		queue_free()

func _on_area_entered(_area):
	var cfg : Dictionary = Config.PICKUPS[kind]
	Audio.play("pickup")
	Fx.float_text(get_parent(), global_position, cfg.get("text", kind.to_upper()), cfg.color)
	collected.emit(kind)
	queue_free()
