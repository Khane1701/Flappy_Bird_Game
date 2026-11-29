extends CanvasLayer

# Score, best, combo, lives icons, wave banner, boss hp bar and the "how to play" hint. Display only.

const LIFE_ICON = preload("res://assets/flappy_bird_assets/bird1.png")

var _progress : ProgressBar
var _progress_fade : Tween
var _boss_up := false

# The "next boss" bar along the bottom, under the boss hp bar. Built here, styled like it.
func _ready():
	_progress = ProgressBar.new()
	_progress.show_percentage = false
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress.max_value = 1.0
	_progress.step = 0.0
	_progress.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_KEEP_SIZE)
	_progress.offset_left = -260.0
	_progress.offset_right = 260.0
	_progress.offset_top = -30.0
	_progress.offset_bottom = -10.0
	_progress.add_theme_stylebox_override("background", $boss.get_theme_stylebox("background"))
	var fill : StyleBoxFlat = $boss.get_theme_stylebox("fill").duplicate()
	fill.bg_color = Config.BOSS_PROGRESS_COLOR
	_progress.add_theme_stylebox_override("fill", fill)
	var label = Label.new()
	label.name = "name"
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 5)
	_progress.add_child(label)
	_progress.visible = false
	add_child(_progress)

func set_boss_progress(fraction: float, _boss_name: String):
	create_tween().tween_property(_progress, "value", fraction, 0.25)
	_progress.get_node("name").text = Config.BOSS_PROGRESS_TEXT

func show_boss_progress(on: bool):
	_progress.visible = on

func set_score(score: int):
	$score.text = str(score)

func set_lives(lives: int):
	for c in $lives.get_children():
		c.queue_free()
	for i in lives:
		var icon = TextureRect.new()
		icon.texture = LIFE_ICON
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(34, 24)
		$lives.add_child(icon)

func show_lives(on: bool):
	$lives.visible = on

func banner(text: String):
	$banner.text = text
	$banner.modulate.a = 1.0
	create_tween().tween_property($banner, "modulate:a", 0.0, 1.0).set_delay(1.0)

func set_status(text: String):
	$status.text = text

var _hint : String = ""

# text may hold %s for the input verb (Controls).
func show_hint(text: String):
	_hint = text
	$hint.text = Controls.text(text)
	$hint.visible = text != ""

func refresh_controls():
	show_hint(_hint)

func show_best(best: int):
	$best.text = Config.BEST_TEXT % best
	$best.visible = best > 0

func set_combo(multiplier: int):
	$combo.visible = multiplier > 1
	$combo.text = Config.COMBO_TEXT % multiplier
	$combo.pivot_offset = $combo.size / 2
	$combo.scale = Vector2.ONE * 1.5
	create_tween().tween_property($combo, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# Hidden when hp is 0. The danger meter fades out while a boss is up.
func set_boss(boss_name: String, hp: int, max_hp: int):
	$boss.visible = hp > 0
	if $boss.visible != _boss_up:
		_boss_up = $boss.visible
		if _progress_fade:
			_progress_fade.kill()
		_progress_fade = create_tween()
		_progress_fade.tween_property(_progress, "modulate:a", 0.0 if _boss_up else 1.0, Config.BOSS_PROGRESS_FADE)
	$boss.max_value = max_hp
	$boss.value = hp
	$boss/name.text = boss_name
