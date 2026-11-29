class_name Sprites

# Art is found by name: Config.ART_DIR + name + ".png" (see the Sprites section of config.gd).
# A missing file keeps the placeholder, so art can be dropped in one piece at a time.

static var _warm : Array[Texture2D] = []

# Loads every drawn PNG once, at launch, and keeps it loaded, so the first enemy, boss or
# pickup of a kind doesn't stall a frame loading its art (noticeable on web and phones).
static func warm():
	for f in ResourceLoader.list_directory(Config.ART_DIR):
		if f.ends_with(".png"):
			_warm.append(load(Config.ART_DIR + f))

# Path of the drawn art called `name`, or "" if there is none yet.
static func find(name: String) -> String:
	var path = Config.ART_DIR + name + ".png"
	return path if ResourceLoader.exists(path) else ""

# Sprite scale that shows art at ART_SCALE on screen, whatever `node`'s own scale is.
static func art_scale(node: Node2D) -> Vector2:
	return Vector2.ONE * Config.ART_SCALE / node.scale.x

# Swaps a placeholder look (ColorRect, diamond...) for the art called `name`, if drawn.
# Call it after setting `node.scale`.
static func use(node: Node2D, name: String, placeholders: Array) -> Sprite2D:
	var path = find(name)
	if path == "":
		return null
	for p in placeholders:
		p.hide()
	var s = Sprite2D.new()
	s.texture = load(path)
	s.scale = art_scale(node)
	node.add_child(s)
	node.move_child(s, 0)
	return s
