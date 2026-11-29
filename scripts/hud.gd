extends CanvasLayer

# Score, best, combo, lives icons, wave banner, boss hp bar and the "how to play" hint. Display only.

const LIFE_ICON = preload("res://assets/flappy_bird_assets/bird1.png")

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

# Hidden when hp is 0.
func set_boss(boss_name: String, hp: int, max_hp: int):
	$boss.visible = hp > 0
	$boss.max_value = max_hp
	$boss.value = hp
	$boss/name.text = boss_name
