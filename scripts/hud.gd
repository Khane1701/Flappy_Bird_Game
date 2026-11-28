extends CanvasLayer

# Score, lives icons, wave banner and the "how to play" hint. Display only.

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

func show_hint(text: String):
	$hint.text = text
	$hint.visible = text != ""
