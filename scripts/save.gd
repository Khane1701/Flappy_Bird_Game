class_name Save

# Best score per mode, kept in Config.SAVE_PATH. On web, user:// is IndexedDB.

static var _file : ConfigFile

static func _data() -> ConfigFile:
	if _file == null:
		_file = ConfigFile.new()
		_file.load(Config.SAVE_PATH)   # missing file = no scores yet
	return _file

static func best(mode: String) -> int:
	return _data().get_value("best", mode, 0)

# Records `score` if it beats the best for `mode`. Returns true on a new best.
static func submit(mode: String, score: int) -> bool:
	if score <= best(mode):
		return false
	_data().set_value("best", mode, score)
	_data().save(Config.SAVE_PATH)
	return true
