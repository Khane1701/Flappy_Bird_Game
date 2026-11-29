extends Node

# Kill streak (shooter). Every Config.COMBO_STEP kills raise the multiplier for the following
# kills by 1, up to Config.COMBO_MAX. Only break_chain() (getting hurt) or reset() ends it.

signal changed(multiplier)

var kills : int = 0
var multiplier : int = 1

func reset():
	_set_kills(0)

# Counts a kill and returns the multiplier it scores with (earned by the kills before it).
func kill() -> int:
	var m = multiplier
	_set_kills(kills + 1)
	return m

func break_chain():
	_set_kills(0)

func _set_kills(n: int):
	kills = n
	var m = min(Config.COMBO_MAX, 1 + n / Config.COMBO_STEP)
	if m != multiplier:
		multiplier = m
		changed.emit(m)
