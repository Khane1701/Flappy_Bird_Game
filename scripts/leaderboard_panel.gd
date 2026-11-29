extends PanelContainer

# Leaderboard UI, built in code (title and game_over each add one). Display only:
# main wires it to the leaderboard client (scripts/leaderboard.gd).
#   sign-in row (name, password, button) or "Playing as X  [sign out]"
#   status line, then a scrolling list of rank / name / score (touch-drag or wheel)

signal login_requested(player_name, password)
signal logout_requested

const FONT_SIZE : int = 26
const ROW_HEIGHT : int = 40
const INPUT_HEIGHT : int = 56

var _name_edit := LineEdit.new()
var _password_edit := LineEdit.new()
var _sign_in := HBoxContainer.new()
var _signed_in := HBoxContainer.new()
var _who := Label.new()
var _status := Label.new()
var _scroll := ScrollContainer.new()
var _rows := VBoxContainer.new()
var _me : String = ""

func _init():
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.55)
	bg.set_corner_radius_all(14)
	bg.set_content_margin_all(14)
	add_theme_stylebox_override("panel", bg)

	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var title = _label(Config.BOARD_TITLE, FONT_SIZE + 4)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	for edit in [_name_edit, _password_edit]:
		edit.custom_minimum_size.y = INPUT_HEIGHT
		edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		edit.add_theme_font_size_override("font_size", FONT_SIZE)
		edit.text_submitted.connect(func(_t): _submit())
		_sign_in.add_child(edit)
	_name_edit.placeholder_text = Config.BOARD_NAME_HINT
	_name_edit.max_length = 12
	_password_edit.placeholder_text = Config.BOARD_PASSWORD_HINT
	_password_edit.secret = true
	_password_edit.max_length = 64
	_sign_in.add_child(_button(Config.BOARD_SIGN_IN, _submit))
	box.add_child(_sign_in)

	_who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_who.add_theme_font_size_override("font_size", FONT_SIZE)
	_signed_in.add_child(_who)
	_signed_in.add_child(_button(Config.BOARD_SIGN_OUT, func(): logout_requested.emit()))
	box.add_child(_signed_in)

	_status = _label("", FONT_SIZE - 4)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)

	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_rows)
	box.add_child(_scroll)
	set_account("")

func set_account(player_name: String):
	_me = player_name
	_sign_in.visible = player_name == ""
	_signed_in.visible = player_name != ""
	_who.text = Config.BOARD_SIGNED_IN % player_name
	_password_edit.text = ""
	if player_name == "":
		_status.text = Config.BOARD_SIGN_IN_PROMPT
	else:
		_name_edit.release_focus()
		_password_edit.release_focus()

func set_status(text: String, is_error: bool = false):
	_status.text = text if text != "" or _me != "" else Config.BOARD_SIGN_IN_PROMPT
	_status.modulate = Config.BOARD_ERROR_COLOR if is_error else Color.WHITE

func set_entries(entries: Array, me: Dictionary):
	for c in _rows.get_children():
		c.queue_free()
	for i in entries.size():
		var e = entries[i]
		var row = HBoxContainer.new()
		row.custom_minimum_size.y = ROW_HEIGHT
		var who = _label(Config.BOARD_ROW % [i + 1, e.get("name", "?")], FONT_SIZE)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.clip_text = true
		var pts = _label(str(int(e.get("score", 0))), FONT_SIZE)
		row.add_child(who)
		row.add_child(pts)
		var gutter = Control.new()   # keeps scores clear of the scrollbar
		gutter.custom_minimum_size.x = 14
		row.add_child(gutter)
		if e.get("name", "") == me.get("name", ""):
			row.modulate = Config.BOARD_ME_COLOR
		_rows.add_child(row)
	_scroll.scroll_vertical = 0
	var rank = me.get("rank", 0)
	if rank > 0 and is_inside_tree():   # bring your own row into view
		await get_tree().process_frame
		_scroll.scroll_vertical = max(0, (rank - 3) * (ROW_HEIGHT + _rows.get_theme_constant("separation")))

func _submit():
	if _name_edit.text.strip_edges() == "":
		_name_edit.grab_focus()
	elif _password_edit.text == "":
		_password_edit.grab_focus()
	else:
		login_requested.emit(_name_edit.text.strip_edges(), _password_edit.text)

func _label(text: String, font_size: int) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	return l

func _button(text: String, on_press: Callable) -> Button:
	var b = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, INPUT_HEIGHT)
	b.add_theme_font_size_override("font_size", FONT_SIZE - 2)
	b.pressed.connect(on_press)
	return b
