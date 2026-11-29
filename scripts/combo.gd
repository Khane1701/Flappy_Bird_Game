extends Node

# Kill chain (shooter). Kills less than Config.COMBO_TIME apart chain up; every
# Config.COMBO_STEP kills raise the multiplier for the following kills by 1, up to Config.COMBO_MAX.
# Timing out or break_chain() (getting hurt) resets it. A world system: frozen outside PLAYING.

signal changed(multiplier)

var kills : int = 0
var multiplier : int = 1
var _left : float = 0.0

func reset():
	_set_kills(0)

# Counts a kill and returns the multiplier it scores with (earned by the kills before it).
func kill() -> int:
	var m = multiplier
	_left = Config.COMBO_TIME
	_set_kills(kills + 1)
	return m

func break_chain():
	_set_kills(0)

func _physics_process(delta):
	if kills > 0:
		_left -= delta
		if _left <= 0.0:
			_set_kills(0)

func _set_kills(n: int):
	kills = n
	var m = min(Config.COMBO_MAX, 1 + n / Config.COMBO_STEP)
	if m != multiplier:
		multiplier = m
		changed.emit(m)
