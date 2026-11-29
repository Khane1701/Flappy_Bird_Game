extends PanelContainer

# Leaderboard UI, built in code (title and game_over each add one). Display only:
# main wires it to the leaderboard client (scripts/leaderboard.gd).
#   sign-in row (name, password, button) or "Playing as X  [sign out]"
#   status line, then a scrolling list of rank / name / score (touch-drag or wheel)
# Styled like the sprites: a sand card with a brown border and brown text, orange buttons
# like the restart button, your own row in orange. Colors are Config.BOARD_*.

signal login_requested(player_name, password)
signal logout_requested

const FONT_SIZE : int = 26
const ROW_HEIGHT : int = 40
const INPUT_HEIGHT : int = 56
const BORDER : int = 4
const RADIUS : int = 8
const OUTLINE : int = 7

var _name_edit := LineEdit.new()
var _password_edit := LineEdit.new()
var _sign_in := HBoxContainer.new()
var _signed_in := HBoxContainer.new()
var _who := Label.new()
var _status := Label.new()
var _scroll := ScrollContainer.new()
var _rows := VBoxContainer.new()
var _me : String = ""
# Mobile web: the on-screen keyboard covers the fields, so tapping one opens the browser's own
# text prompt instead, which stays readable. Off if the page blocks dialogs (see _prompt_into).
var _native_prompt : bool = OS.has_feature("web_android") or OS.has_feature("web_ios")

func _init():
	theme = _make_theme()
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var title = _label(Config.BOARD_TITLE, FONT_SIZE + 6)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_on_orange(title, OUTLINE + 3)
	box.add_child(title)

	for edit in [_name_edit, _password_edit]:
		edit.custom_minimum_size.y = INPUT_HEIGHT
		edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		edit.text_submitted.connect(func(_t): _submit())
		edit.virtual_keyboard_enabled = not _native_prompt
		edit.focus_entered.connect(_prompt_into.bind(edit))
		_sign_in.add_child(edit)
	_name_edit.placeholder_text = Config.BOARD_NAME_HINT
	_name_edit.max_length = 12
	_password_edit.placeholder_text = Config.BOARD_PASSWORD_HINT
	_password_edit.secret = true
	_password_edit.max_length = 64
	_sign_in.add_child(_button(Config.BOARD_SIGN_IN, _submit))
	box.add_child(_sign_in)

	_who = _label("", FONT_SIZE)
	_who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	_rows.add_theme_constant_override("separation", 0)
	_scroll.add_child(_rows)
	box.add_child(_scroll)
	set_account("")

# Whether a flap press belongs to the panel and must not start/restart the game: taps on or
# near it (Config.BOARD_DEADZONE), keys while typing, and the first tap away from a focused
# field, which just closes the keyboard.
func blocks(event: InputEvent) -> bool:
	if not is_visible_in_tree():
		return false
	var typing = _name_edit.has_focus() or _password_edit.has_focus()
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		if get_global_rect().grow(Config.BOARD_DEADZONE).has_point(event.position):
			return true
		if typing:
			_name_edit.release_focus()
			_password_edit.release_focus()
		return typing
	return typing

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
	_status.add_theme_color_override("font_color", Config.BOARD_ERROR_COLOR if is_error else Config.BOARD_BROWN)

func set_entries(entries: Array, me: Dictionary):
	for c in _rows.get_children():
		c.queue_free()
	for i in entries.size():
		var e = entries[i]
		var row = PanelContainer.new()   # striped: every other row a darker sand
		var mine = e.get("name", "") == me.get("name", "")
		var stripe = _box(Config.BOARD_ORANGE if mine else Config.BOARD_SAND_DARK if i % 2 else Color.TRANSPARENT, 0, 6, 10)
		stripe.content_margin_top = 0
		stripe.content_margin_bottom = 0
		row.add_theme_stylebox_override("panel", stripe)
		var line = HBoxContainer.new()
		line.custom_minimum_size.y = ROW_HEIGHT
		var who = _label(Config.BOARD_ROW % [i + 1, e.get("name", "?")], FONT_SIZE)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.clip_text = true
		var pts = _label(str(int(e.get("score", 0))), FONT_SIZE)
		line.add_child(who)
		line.add_child(pts)
		if mine:
			_on_orange(who, OUTLINE)
			_on_orange(pts, OUTLINE)
		var gutter = Control.new()   # keeps scores clear of the scrollbar
		gutter.custom_minimum_size.x = 10
		line.add_child(gutter)
		row.add_child(line)
		_rows.add_child(row)
		if mine:
			_follow(row)
	_scroll.scroll_vertical = 0

# Brings your own row into view once the list has its layout.
func _follow(row: Control):
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if is_instance_valid(row):
		_scroll.ensure_control_visible(row)

# White text with a brown outline, like the button labels: the title and your own row.
func _on_orange(l: Label, outline: int):
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_constant_override("outline_size", outline)

func _submit():
	if _name_edit.text.strip_edges() == "":
		_name_edit.grab_focus()
	elif _password_edit.text == "":
		_password_edit.grab_focus()
	else:
		login_requested.emit(_name_edit.text.strip_edges(), _password_edit.text)

# Asks for the field's text with window.prompt() and submits like Enter would (OK only).
# A blocked dialog (e.g. a sandboxed iframe) returns at once: then type in the field instead.
func _prompt_into(edit: LineEdit):
	if not _native_prompt:
		return
	var started = Time.get_ticks_msec()
	var current = "" if edit.secret else edit.text
	var result = JavaScriptBridge.eval(
		"prompt(%s, %s)" % [JSON.stringify(edit.placeholder_text), JSON.stringify(current)]
	)
	if result == null and Time.get_ticks_msec() - started < 100:
		_native_prompt = false
		for e in [_name_edit, _password_edit]:
			e.virtual_keyboard_enabled = true
		edit.release_focus.call_deferred()  # the next tap opens the normal keyboard
		return
	edit.release_focus.call_deferred()
	if result != null:
		edit.text = str(result).left(edit.max_length)
		if edit.text.strip_edges() != "":
			_submit.call_deferred()

func _label(text: String, font_size: int) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	return l

func _button(text: String, on_press: Callable) -> Button:
	var b = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, INPUT_HEIGHT)
	b.pressed.connect(on_press)
	return b

# Every look in one Theme, inherited by all children.
func _make_theme() -> Theme:
	var t = Theme.new()
	t.default_font_size = FONT_SIZE
	t.set_stylebox("panel", "PanelContainer", _box(Config.BOARD_SAND, BORDER, RADIUS, 14))

	t.set_color("font_color", "Label", Config.BOARD_BROWN)
	t.set_color("font_outline_color", "Label", Config.BOARD_BROWN)
	t.set_constant("outline_size", "Label", 0)

	var well = _box(Color.WHITE, 3, 6, 10)
	well.border_color = Config.BOARD_BROWN
	var focus = well.duplicate()
	focus.border_color = Config.BOARD_ORANGE
	t.set_stylebox("normal", "LineEdit", well)
	t.set_stylebox("focus", "LineEdit", focus)
	t.set_color("font_color", "LineEdit", Config.BOARD_BROWN)
	t.set_color("font_placeholder_color", "LineEdit", Color(Config.BOARD_BROWN, 0.45))
	t.set_color("caret_color", "LineEdit", Config.BOARD_ORANGE)
	t.set_color("selection_color", "LineEdit", Color(Config.BOARD_ORANGE, 0.35))

	# Chunky like restart.png: orange face, brown rim, thicker bottom edge; pressing sinks it.
	var up = _box(Config.BOARD_ORANGE, 3, 6, 14)
	up.border_width_bottom = 6
	var hover = up.duplicate()
	hover.bg_color = Config.BOARD_ORANGE.lightened(0.12)
	var down = up.duplicate()
	down.bg_color = Config.BOARD_ORANGE_DARK
	down.border_width_bottom = 3
	down.content_margin_top += 3
	for state in ["normal", "focus", "disabled"]:
		t.set_stylebox(state, "Button", up)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", down)
	t.set_stylebox("hover_pressed", "Button", down)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "Button", Color.WHITE)
	t.set_color("font_outline_color", "Button", Config.BOARD_BROWN)
	t.set_constant("outline_size", "Button", OUTLINE)
	t.set_font_size("font_size", "Button", FONT_SIZE - 2)

	var track = _box(Config.BOARD_SAND_DARK, 0, 5, 0)
	track.content_margin_left = 8
	t.set_stylebox("scroll", "VScrollBar", track)
	t.set_stylebox("grabber", "VScrollBar", _box(Config.BOARD_BROWN, 0, 5, 0))
	t.set_stylebox("grabber_highlight", "VScrollBar", _box(Config.BOARD_ORANGE, 0, 5, 0))
	t.set_stylebox("grabber_pressed", "VScrollBar", _box(Config.BOARD_ORANGE_DARK, 0, 5, 0))
	return t

func _box(color: Color, border: int, radius: int, margin: int) -> StyleBoxFlat:
	var b = StyleBoxFlat.new()
	b.bg_color = color
	b.border_color = Config.BOARD_BROWN
	b.set_border_width_all(border)
	b.set_corner_radius_all(radius)
	b.set_content_margin_all(margin)
	return b
