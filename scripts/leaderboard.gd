extends Node

# Online leaderboard client for server/ (a Cloudflare Worker). Built in code by main.
#   login(name, password)   signs in, or creates the account if the name is free
#   begin_run()             at run start: the server notes the time and hands out a run id
#   submit(score, wave, ms) at game over: posts the run, signed with the key in res://secrets.gd
#   refresh()               reloads the board
# The server rejects reused runs, bad signatures and scores too high for the real time played.
# A run that ends signed out waits until login() and is posted then.
# Results come back as signals; main connects them to the leaderboard panels.
# Off (enabled == false) without Config.LEADERBOARD_URL or the key.

signal account_changed(player_name)   # "" when signed out
signal board_changed(entries, me)     # entries: [{name, score, wave}], me: {name, rank, score} or {}
signal status(text, is_error)

const SECRETS_PATH = "res://secrets.gd"

var url : String = Config.LEADERBOARD_URL
var key : String = _load_key()
var enabled : bool:
	get: return url != "" and key != ""

var _run_id : String = ""
var _run_pending : bool = false
var _waiting : Dictionary = {}   # finished run waiting for sign-in
signal _run_ready

func player_name() -> String:
	return Save.account().name

func refresh():
	if not enabled:
		return
	status.emit(Config.BOARD_LOADING, false)
	var r = await _request(HTTPClient.METHOD_GET, "/top?mode=%s&limit=%d" % [Config.LEADERBOARD_MODE, Config.LEADERBOARD_SIZE])
	if r.ok:
		_show(r)
	else:
		status.emit(r.error, true)

func login(player_name: String, password: String):
	if not enabled:
		return
	status.emit(Config.BOARD_LOADING, false)
	var r = await _request(HTTPClient.METHOD_POST, "/login", {name = player_name.strip_edges(), password = password})
	if not r.ok:
		status.emit(r.error, true)
		return
	Save.set_account(r.name, r.token)
	account_changed.emit(r.name)
	if r.get("created", false):
		status.emit(Config.BOARD_CREATED % r.name, false)
	if _waiting.is_empty():
		refresh()
	else:
		var run = _waiting
		_waiting = {}
		_post(run)

func logout():
	Save.set_account("", "")
	account_changed.emit("")
	refresh()

func begin_run():
	if not enabled:
		return
	_run_id = ""
	_run_pending = true
	var r = await _request(HTTPClient.METHOD_POST, "/run")
	_run_id = r.get("run", "") if r.ok else ""
	_run_pending = false
	_run_ready.emit()

func submit(score: int, wave: int, duration_ms: int):
	if not enabled:
		return
	if _run_pending:
		status.emit(Config.BOARD_SENDING, false)
		await _run_ready
	if _run_id == "":   # the server never saw this run start (offline at the time)
		status.emit(Config.BOARD_OFFLINE, true)
		return
	var run = {run = _run_id, mode = Config.LEADERBOARD_MODE, score = score, wave = wave, duration_ms = duration_ms}
	_run_id = ""
	if score <= 0:   # nothing to post, just show the board
		refresh()
		return
	if Save.account().token == "":
		_waiting = run
		status.emit(Config.BOARD_SIGN_IN_TO_POST % score, false)
		return
	_post(run)

func _post(run: Dictionary):
	run.sig = Crypto.new().hmac_digest(HashingContext.HASH_SHA256, key.to_utf8_buffer(),
		("%s|%s|%d|%d|%d" % [run.run, run.mode, run.score, run.wave, run.duration_ms]).to_utf8_buffer()).hex_encode()
	status.emit(Config.BOARD_SENDING, false)
	var r = await _request(HTTPClient.METHOD_POST, "/submit", run)
	if r.code == 401:   # session gone: sign in again, then the run is posted
		run.erase("sig")
		_waiting = run
		Save.set_account("", "")
		account_changed.emit("")
	if not r.ok:
		status.emit(r.error, true)
		return
	_show(r, r.get("new_best", false))

func _show(r: Dictionary, new_best: bool = false):
	var me = r.get("me") if r.get("me") is Dictionary else {}
	board_changed.emit(r.get("entries", []), me)
	if me.get("rank", 0) > 0:
		status.emit((Config.BOARD_NEW_BEST % me.rank) if new_best else (Config.BOARD_RANK % [me.rank, me.score]), false)
	elif r.get("entries", []).is_empty():
		status.emit(Config.BOARD_EMPTY, false)
	else:
		status.emit("", false)

# JSON request. Returns the response object plus `ok`, `code` and, on failure, `error`.
func _request(method: HTTPClient.Method, path: String, body = null) -> Dictionary:
	var http = HTTPRequest.new()
	http.timeout = Config.LEADERBOARD_TIMEOUT
	add_child(http)
	var headers = ["Content-Type: application/json"]
	var token = Save.account().token
	if token != "":
		headers.append("Authorization: Bearer " + token)
	var res = [HTTPRequest.RESULT_CANT_CONNECT, 0, [], PackedByteArray()]
	if http.request(url + path, headers, method, "" if body == null else JSON.stringify(body)) == OK:
		res = await http.request_completed
	http.queue_free()
	var data = JSON.parse_string(res[3].get_string_from_utf8()) if res[0] == HTTPRequest.RESULT_SUCCESS else null
	if not data is Dictionary:
		data = {}
	data.code = res[1]
	data.ok = res[0] == HTTPRequest.RESULT_SUCCESS and res[1] == 200
	if not data.ok and not data.has("error"):
		data.error = Config.BOARD_OFFLINE
	return data

static func _load_key() -> String:
	if not ResourceLoader.exists(SECRETS_PATH):
		return ""
	return load(SECRETS_PATH).get_script_constant_map().get("LEADERBOARD_KEY", "")
