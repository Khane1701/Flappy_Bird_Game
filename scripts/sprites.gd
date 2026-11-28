class_name Sprites

# Swaps a placeholder look (ColorRect, diamond...) for a texture set in config.gd.
# An empty path keeps the placeholder, so art can be dropped in one piece at a time.
static func use(node: Node2D, path: String, placeholders: Array) -> Sprite2D:
	if path == "":
		return null
	for p in placeholders:
		p.hide()
	var s = Sprite2D.new()
	s.texture = load(path)
	node.add_child(s)
	node.move_child(s, 0)
	return s
