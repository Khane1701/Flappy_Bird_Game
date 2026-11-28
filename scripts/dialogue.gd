extends CanvasLayer

# Speech bubble with typewriter text. Flap finishes the current line, then advances.

signal finished

@export var chars_per_sec : float = 40.0
const INPUT_DELAY_MS : int = 500   # so panic-flapping at death doesn't skip lines
const BUBBLE_OFFSET : Vector2 = Vector2(-10, -140)

var _lines : PackedStringArray
var _i : int = 0
var _shown : float = 0.0
var _accept_at : int = 0

func _ready():
	hide()

func play(lines: PackedStringArray, anchor: Vector2):
	_lines = lines
	_i = 0
	var screen = get_viewport().get_visible_rect().size
	var size = $bubble.custom_minimum_size
	$bubble.position = (anchor + BUBBLE_OFFSET).clamp(Vector2(16, 16), screen - size - Vector2(16, 200))
	_show_line()
	_accept_at = Time.get_ticks_msec() + INPUT_DELAY_MS
	show()

func _show_line():
	$bubble/label.text = _lines[_i]
	_shown = 0.0
	$bubble/label.visible_characters = 0

func _typing() -> bool:
	return $bubble/label.visible_characters < $bubble/label.get_total_character_count()

func _process(delta):
	if visible and _typing():
		_shown += delta * chars_per_sec
		$bubble/label.visible_characters = int(_shown)

func _input(event):
	if not visible or not event.is_action_pressed("flap"):
		return
	get_viewport().set_input_as_handled()
	if Time.get_ticks_msec() < _accept_at:
		return
	if _typing():
		$bubble/label.visible_characters = -1
		return
	_i += 1
	if _i < _lines.size():
		_show_line()
	else:
		hide()
		finished.emit()
