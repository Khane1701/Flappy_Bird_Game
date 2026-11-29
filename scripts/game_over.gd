extends CanvasLayer

signal restart

const INPUT_DELAY_MS : int = 600
var _accept_at : int = 0

func _ready():
	$title.text = Config.GAME_OVER_TITLE
	refresh_controls()
	visibility_changed.connect(func(): _accept_at = Time.get_ticks_msec() + INPUT_DELAY_MS)

func refresh_controls():
	$hint.text = Controls.text(Config.RETRY_HINT)

func show_result(score: int, best: int, new_best: bool):
	$result.text = (Config.SCORE_TEXT % score) + "    " + (Config.BEST_TEXT % best)
	if new_best:
		$result.text += "\n" + Config.NEW_BEST_TEXT

func _on_retry_button_pressed():
	restart.emit()

func _unhandled_input(event):
	if visible and event.is_action_pressed("flap") and Time.get_ticks_msec() >= _accept_at:
		get_viewport().set_input_as_handled()
		restart.emit()
