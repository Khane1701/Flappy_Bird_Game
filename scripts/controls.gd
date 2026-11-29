class_name Controls

# Which input the player is using, so hints say "Tap" on touch screens and "Press Space"
# on keyboards. Guessed at launch (phones/tablets, also on web), then follows real input:
# a touch switches to touch, a key press to keys. Mouse events are ignored (web emulates
# them from touches). Verbs live in Config.INPUT_VERB.

static var touch : bool = _detect()

static func _detect() -> bool:
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		return true
	if OS.has_feature("web"):   # iPadOS reports as desktop: ask the browser for a coarse pointer
		return JavaScriptBridge.eval("matchMedia('(pointer: coarse)').matches", true) == true
	return false

# Fills a hint like "%s to flap" with the current verb.
static func text(fmt: String) -> String:
	return fmt % Config.INPUT_VERB["touch" if touch else "keys"] if "%s" in fmt else fmt

# Feed every input event. Returns true when the device switched.
static func update(event: InputEvent) -> bool:
	var t = touch
	if event is InputEventScreenTouch:
		t = true
	elif event is InputEventKey:
		t = false
	if t == touch:
		return false
	touch = t
	return true
