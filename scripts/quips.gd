extends CanvasLayer

# Short lines the bird says in a small bubble that follows it, without pausing the game.
# Lines and their triggers live in Config.QUIPS. Main calls `event()` / `crossed()`.
# Built in code, no .tscn.

var follow : Node2D          # set by main: the bubble floats above this node
var _bubble : PanelContainer
var _label : Label
var _queue : Array = []
var _left : float = 0.0      # seconds until the current line hides
var _shown : float = 0.0     # typed characters
var _cooldown : float = 0.0  # random lines wait for this
var _gap : float = 0.0       # quiet time after a line hides, before the next one
var _pending = null          # one fixed line waiting for the bubble to free up
var _pending_left : float = 0.0

func _ready():
	layer = 3
	var style = StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.95)
	style.border_color = Color(0.1, 0.1, 0.1)
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 12
	_bubble = PanelContainer.new()
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.add_theme_stylebox_override("panel", style)
	_label = Label.new()
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_color_override("font_color", Color(0.1, 0.1, 0.1))
	_label.add_theme_font_size_override("font_size", Config.QUIP_FONT_SIZE)
	_bubble.add_child(_label)
	add_child(_bubble)
	hide()

# Says the `at` line for `key` if there is one, else maybe a random line (chance + cooldown).
func event(name: String, key = null) -> bool:
	var cfg : Dictionary = Config.QUIPS.get(name, {})
	var at : Dictionary = cfg.get("at", {})
	var interrupt : bool = cfg.get("interrupt", false)
	if key != null and at.has(key):
		if interrupt or not _busy():
			say(at[key])
		else:  # wait for the current line instead of cutting it off; newest wins
			_pending = at[key]
			_pending_left = Config.QUIP_PENDING_TIME
		return true
	var can_talk = interrupt or (_cooldown <= 0.0 and not _busy())
	if cfg.has("lines") and can_talk and randf() < cfg.get("chance", 1.0):
		say(cfg.lines.pick_random())
		return true
	return false

func _busy() -> bool:
	return visible or _gap > 0.0

# Milestones (score...): says the highest `at` key passed going from `old` to `new`.
func crossed(name: String, old: int, new: int):
	var best = null
	for k in Config.QUIPS.get(name, {}).get("at", {}):
		if k is int and old < k and k <= new and (best == null or k > best):
			best = k
	if best != null:
		event(name, best)

# A String, an Array of Strings said one after another, or {one_of = [...]}.
func say(line):
	if line is Dictionary:
		line = line.one_of.pick_random()
	_queue = line.duplicate() if line is Array else [line]
	_cooldown = Config.QUIP_COOLDOWN
	_pending = null
	_next()

func clear():
	_queue.clear()
	_pending = null
	hide()

func _next():
	if _queue.is_empty():
		hide()
		_gap = Config.QUIP_GAP
		return
	var text : String = _queue.pop_front()
	_label.text = text
	_label.visible_characters = 0
	_shown = 0.0
	_left = Config.QUIP_TIME + text.length() / Config.DIALOGUE_CHARS_PER_SEC
	var font = _label.get_theme_font("font")
	var w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Config.QUIP_FONT_SIZE).x + 26
	_bubble.custom_minimum_size.x = min(w, Config.QUIP_MAX_WIDTH)
	_bubble.reset_size()
	show()
	_place()

func _process(delta):
	_cooldown -= delta
	if not visible:
		_gap -= delta
		_pending_left -= delta
		if _pending != null and _pending_left <= 0.0:
			_pending = null
		elif _pending != null and _gap <= 0.0:
			say(_pending)
		return
	if _label.visible_characters != -1:
		var before = _label.visible_characters
		_shown += delta * Config.DIALOGUE_CHARS_PER_SEC
		_label.visible_characters = int(_shown)
		if _label.visible_characters >= _label.get_total_character_count():
			_label.visible_characters = -1
		elif _label.visible_characters / 3 > before / 3:
			Audio.play("blip")
	_left -= delta
	if _left <= 0.0:
		_next()
	_place()

func _place():
	if not is_instance_valid(follow):
		return
	var screen = get_viewport().get_visible_rect().size
	var pos = follow.global_position + Vector2(-24, -44 - _bubble.size.y)
	_bubble.position = pos.clamp(Vector2(8, 8), screen - _bubble.size - Vector2(8, 8))
