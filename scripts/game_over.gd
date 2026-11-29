extends CanvasLayer

signal restart

const INPUT_DELAY_MS : int = 600
const BOARD_RECT = Rect2(152, 540, 560, 350)   # leaderboard panel, below the retry hint
var _accept_at : int = 0
var board = preload("res://scripts/leaderboard_panel.gd").new()   # hidden when the leaderboard is off

func _ready():
	$title.text = Config.GAME_OVER_TITLE
	refresh_controls()
	board.position = BOARD_RECT.position
	board.size = BOARD_RECT.size
	add_child(board)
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
	if visible and event.is_action_pressed("flap") and Time.get_ticks_msec() >= _accept_at \
			and not board.blocks(event):
		get_viewport().set_input_as_handled()
		restart.emit()
