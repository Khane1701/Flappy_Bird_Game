extends Node

# Lives + post-hit invulnerability. Blinks its parent while invulnerable.

signal changed(lives)
signal died

@export var max_lives : int = 3
@export var invuln_time : float = 1.5

var lives : int
var invulnerable : bool = false
var _blink : Tween

func reset():
	lives = max_lives
	_end_invuln()
	changed.emit(lives)

func add():
	lives += 1
	changed.emit(lives)

func hit():
	if invulnerable or lives <= 0:
		return
	lives -= 1
	changed.emit(lives)
	if lives <= 0:
		died.emit()
		return
	invulnerable = true
	_blink = create_tween().set_loops(int(invuln_time / 0.2))
	_blink.tween_property(get_parent(), "modulate:a", 0.3, 0.1)
	_blink.tween_property(get_parent(), "modulate:a", 1.0, 0.1)
	_blink.finished.connect(_end_invuln)

func _end_invuln():
	invulnerable = false
	if _blink:
		_blink.kill()
	get_parent().modulate.a = 1.0
