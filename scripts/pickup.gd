extends Area2D

signal collected(kind)

@export var kind : String = "rapid_fire"
@export var speed : float = 180.0
@export var bob : float = 20.0

var _t : float = 0.0
var _base_y : float

func _ready():
	_base_y = position.y

func _physics_process(delta):
	_t += delta
	position.x -= speed * delta
	position.y = _base_y + sin(_t * 4.0) * bob
	if position.x < -50:
		queue_free()

func _on_body_entered(_body):
	collected.emit(kind)
	queue_free()
