extends CanvasLayer

signal restart

const INPUT_DELAY_MS : int = 600
var _accept_at : int = 0

func _ready():
	visibility_changed.connect(func(): _accept_at = Time.get_ticks_msec() + INPUT_DELAY_MS)

func _on_retry_button_pressed():
	restart.emit()

func _unhandled_input(event):
	if visible and event.is_action_pressed("flap") and Time.get_ticks_msec() >= _accept_at:
		get_viewport().set_input_as_handled()
		restart.emit()
