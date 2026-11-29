class_name Save

# Best score per mode, whether the shooter is unlocked and the leaderboard sign-in,
# kept in Config.SAVE_PATH.
# On web, user:// is IndexedDB.

static var _file : ConfigFile

static func _data() -> ConfigFile:
	if _file == null:
		_file = ConfigFile.new()
		_file.load(Config.SAVE_PATH)   # missing file = no scores yet
	return _file

static func best(mode: String) -> int:
	return _data().get_value("best", mode, 0)

# Set once the intro dialogue has turned the game into the shooter. Older saves with a
# shooter score count as unlocked too.
static func shooter_unlocked() -> bool:
	return _data().get_value("progress", "shooter", false) or best("shooter") > 0

static func unlock_shooter():
	if not _data().get_value("progress", "shooter", false):
		_data().set_value("progress", "shooter", true)
		_data().save(Config.SAVE_PATH)

# Deletes the save file (dev only, see main.gd).
static func clear():
	_file = ConfigFile.new()
	if FileAccess.file_exists(Config.SAVE_PATH):
		DirAccess.remove_absolute(Config.SAVE_PATH)

# Records `score` if it beats the best for `mode`. Returns true on a new best.
static func submit(mode: String, score: int) -> bool:
	if score <= best(mode):
		return false
	_data().set_value("best", mode, score)
	_data().save(Config.SAVE_PATH)
	return true

# Leaderboard sign-in: {name, token}, empty strings when signed out. Only the server's
# session token is kept, never the password.
static func account() -> Dictionary:
	return {
		name = _data().get_value("account", "name", ""),
		token = _data().get_value("account", "token", ""),
	}

static func set_account(player_name: String, token: String):
	_data().set_value("account", "name", player_name)
	_data().set_value("account", "token", token)
	_data().save(Config.SAVE_PATH)
