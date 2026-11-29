extends CanvasLayer

# Title screen, shown once at launch over the hovering bird. Display only: main starts
# the game on the first flap and calls close(). Text is in config.gd.

var _t : float = 0.0
var _name_y : float
var _below_y : Array
const BOARD_RECT = Rect2(172, 325, 520, 320)   # leaderboard panel, under the subtitle
const BOARD_PUSH : float = 110.0   # hint and best move down this much while the panel shows
var board = preload("res://scripts/leaderboard_panel.gd").new()

func _ready():
	$box/name.text = Config.GAME_TITLE
	$box/subtitle.text = Config.TITLE_SUBTITLE
	refresh_controls()
	_name_y = $box/name.position.y
	_below_y = [$box/hint.position.y, $box/best.position.y]
	board.position = BOARD_RECT.position
	board.size = BOARD_RECT.size
	$box.add_child(board)

func refresh_controls():
	$box/hint.text = Controls.text(Config.TITLE_HINT)

# show_board: the leaderboard panel, once the shooter is unlocked (after the joke).
func open(best: int, show_board: bool = false):
	board.visible = show_board
	$box/hint.position.y = _below_y[0] + (BOARD_PUSH if show_board else 0.0)
	$box/best.position.y = _below_y[1] + (BOARD_PUSH if show_board else 0.0)
	$box/best.text = Config.BEST_TEXT % best
	$box/best.visible = best > 0
	$box.modulate.a = 1.0
	show()

func close():
	var t = create_tween()
	t.tween_property($box, "modulate:a", 0.0, Config.TITLE_FADE)
	t.tween_callback(hide)

# Title bobs and tilts a little, the hint pulses.
func _process(delta):
	if not visible:
		return
	_t += delta
	var name_label : Label = $box/name
	name_label.pivot_offset = name_label.size / 2
	name_label.position.y = _name_y + sin(_t * 2.0) * 8.0
	name_label.rotation = sin(_t * 1.3) * 0.03
	$box/hint.modulate.a = 0.55 + 0.45 * sin(_t * 4.0)
