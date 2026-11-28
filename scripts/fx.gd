class_name Fx

# One-shot particle burst, added to `parent` at global `pos`.
static func burst(parent: Node, pos: Vector2, color: Color, amount: int = 16):
	var p = CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = 0.5
	p.spread = 180.0
	p.initial_velocity_min = 80.0
	p.initial_velocity_max = 240.0
	p.gravity = Vector2(0, 500)
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.0
	p.color = color
	p.finished.connect(p.queue_free)
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true

static func shake(camera: Camera2D, strength: float = 10.0, time: float = 0.25):
	var t = camera.create_tween()
	for i in 5:
		t.tween_property(camera, "offset", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength, time / 6)
	t.tween_property(camera, "offset", Vector2.ZERO, time / 6)
