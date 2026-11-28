class_name Fx

# One-shot particle burst, added to `parent` at global `pos`.
# `extents` > 0 spreads the spawn points over a rectangle (half-size), e.g. a whole pipe.
static func burst(parent: Node, pos: Vector2, color: Color, amount: int = 16, extents: Vector2 = Vector2.ZERO, size: float = 1.0):
	var p = CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = 0.5 + 0.2 * (size - 1.0)
	p.spread = 180.0
	p.initial_velocity_min = 80.0
	p.initial_velocity_max = 240.0
	p.gravity = Vector2(0, 500)
	p.scale_amount_min = 3.0 * size
	p.scale_amount_max = 6.0 * size
	p.color = color
	if extents != Vector2.ZERO:
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = extents
	p.finished.connect(p.queue_free)
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true

# Text that drifts up and fades out, centred on global `pos`.
static func float_text(parent: Node, pos: Vector2, text: String, color: Color):
	var l = Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.z_index = 10
	l.add_theme_font_size_override("font_size", Config.POPUP_FONT_SIZE)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.1, 0.1))
	l.add_theme_constant_override("outline_size", 8)
	parent.add_child(l)
	l.reset_size()
	l.global_position = pos - l.size / 2
	var t = l.create_tween().set_parallel()
	t.tween_property(l, "position:y", l.position.y - Config.POPUP_RISE, Config.POPUP_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "modulate:a", 0.0, Config.POPUP_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(l.queue_free)

static func shake(camera: Camera2D, strength: float = 10.0, time: float = 0.25):
	var t = camera.create_tween()
	for i in 5:
		t.tween_property(camera, "offset", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength, time / 6)
	t.tween_property(camera, "offset", Vector2.ZERO, time / 6)
