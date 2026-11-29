extends Node

# Glue: game mode, state, score and damage rules. Each system is its own node:
#   pipes, pickups, waves, lasers, combo   world systems with reset(), frozen outside PLAYING
#   bird (+ lives, gun)             player
#   hud, game_over, dialogue, title UI
#   quips                           bird one-liners during play (built in code, see quips.gd)
#   leaderboard                     online scores (built in code; panels on title + game_over)
# All signals are connected here in code, so editor re-saves of main.tscn can't drop them.
# Tuning, text and audio paths live in res://config.gd.
# Best scores are saved per mode (save.gd).
# CLASSIC is plain flappy bird. The first death plays the intro and switches to SHOOTER for good;
# that is saved, so later launches start in SHOOTER.

enum Mode { CLASSIC, SHOOTER }
enum State { READY, PLAYING, DIALOGUE, DEAD, TITLE }   # TITLE only once, at launch

const HINTS = {
	Mode.CLASSIC: Config.HINT_CLASSIC,
	Mode.SHOOTER: Config.HINT_SHOOTER,
}
const SAVE_KEYS = {Mode.CLASSIC: "classic", Mode.SHOOTER: "shooter"}

var mode : Mode = Mode.CLASSIC
var state : State = State.READY
var score : int = 0
var scroll : int = 0
var retries : int = 0
var rigged : bool = false   # classic: flap input is ignored (see Config.RIGGED_PIPE)
var heard_drop : bool = false   # shooter: only the run right after the joke waits for the music drop

@onready var screen_size : Vector2 = get_viewport().get_visible_rect().size
@onready var bird = $bird
@onready var systems : Array[Node] = [$pipes, $pickups, $waves, $lasers]
var quips = preload("res://scripts/quips.gd").new()
var combo = preload("res://scripts/combo.gd").new()
var leaderboard = preload("res://scripts/leaderboard.gd").new()
var run_started_ms : int = 0

func _ready():
	Sprites.warm()
	_warm_effects()
	move_child($lasers, $waves.get_index())   # bullets draw behind enemies (and the bird)
	var ground_top = screen_size.y - $ground/Sprite2D.texture.get_height()
	$pipes.center_y = ground_top / 2
	$waves.play_height = ground_top
	$pickups.play_height = ground_top
	$lasers.play_height = ground_top
	$waves.target = bird
	quips.follow = bird
	add_child(quips)
	add_child(combo)
	add_child(leaderboard)
	systems.append(combo)

	$pipes.scored.connect(_on_pipe_scored)
	$pickups.collected.connect(_on_pickup_collected)
	$waves.wave_started.connect(_on_wave_started)
	$waves.enemy_killed.connect(_on_enemy_killed)
	$waves.fire.connect($lasers.fire_enemy)
	$waves.boss_hp.connect($hud.set_boss)
	$waves.boss_progress.connect($hud.set_boss_progress)
	$waves.pipe.connect($pipes.spawn_at)
	combo.changed.connect(_on_combo_changed)
	bird.hurt.connect(damage)
	bird.get_node("gun").fired.connect($lasers.fire_player)
	bird.get_node("lives").changed.connect($hud.set_lives)
	bird.get_node("lives").changed.connect(func(n): $pickups.lives = n)
	bird.get_node("lives").died.connect(die)
	bird.get_node("powerups").status_changed.connect($hud.set_status)
	$ground.hit.connect(_on_ground_hit)
	$game_over.restart.connect(_on_retry)
	Audio.drop.connect(_on_music_drop)
	for board in [$title.board, $game_over.board]:
		board.login_requested.connect(leaderboard.login)
		board.logout_requested.connect(leaderboard.logout)
		leaderboard.account_changed.connect(board.set_account)
		leaderboard.board_changed.connect(board.set_entries)
		leaderboard.status.connect(board.set_status)
		board.set_account(leaderboard.player_name())
	$game_over.board.visible = leaderboard.enabled
	if Config.DEBUG_BOSS != "":
		leaderboard.url = ""   # test runs never reach the leaderboard
	if Save.shooter_unlocked() or Config.DEBUG_BOSS != "":
		mode = Mode.SHOOTER
		heard_drop = true   # joke seen in an earlier session: no intro wait
	new_game()
	set_state(State.TITLE)
	_warm_layers()

# Draws each effect once behind the background at launch, so the first hit of a run doesn't
# stall a frame compiling its shaders (noticeable on web).
func _warm_effects():
	var holder = Node2D.new()
	holder.z_index = RenderingServer.CANVAS_ITEM_Z_MIN
	add_child(holder)
	Fx.burst(holder, screen_size / 2, Color.WHITE)
	Fx.float_text(holder, screen_size / 2, "0", Color.WHITE)
	get_tree().create_timer(1.0).timeout.connect(holder.queue_free)

# Draws the HUD and game over screens for two frames at launch, on a layer underneath the
# (opaque) background: their first real appearance would otherwise stall a frame on web.
func _warm_layers():
	$game_over.show_result(0, 0, true)
	var layers = {$hud: $hud.layer, $game_over: $game_over.layer}
	for l in layers:
		l.layer = -128
		l.visible = true
	await get_tree().process_frame
	await get_tree().process_frame
	for l in layers:
		l.layer = layers[l]
	$hud.visible = state != State.TITLE
	$game_over.visible = state == State.DEAD

func set_state(new_state: State):
	state = new_state
	for s in systems:
		s.process_mode = Node.PROCESS_MODE_INHERIT if state == State.PLAYING else Node.PROCESS_MODE_DISABLED
	bird.get_node("gun").enabled = state == State.PLAYING and mode == Mode.SHOOTER
	bird.hovering = state in [State.TITLE, State.READY]
	$hud.visible = state != State.TITLE
	if state == State.TITLE:
		var show_board = leaderboard.enabled and Save.shooter_unlocked()
		$title.open(max(Save.best("classic"), Save.best("shooter")), show_board)
		if show_board:
			leaderboard.refresh()
	elif $title.visible:
		$title.close()
	$hud.show_hint(HINTS[mode] if state == State.READY else "")
	$hud.show_best(Save.best(SAVE_KEYS[mode]) if state == State.READY else 0)
	$hud.show_lives(mode == Mode.SHOOTER)
	$hud.show_boss_progress(mode == Mode.SHOOTER)
	$game_over.visible = state == State.DEAD
	_update_music()

func _update_music():
	match state:
		State.DIALOGUE:
			Audio.music("dialogue")
		State.DEAD:
			Audio.music("game_over")
		State.TITLE:
			Audio.music("title")
		_:
			if mode == Mode.CLASSIC:
				Audio.music("classic")
			elif heard_drop:
				Audio.music("shooter")
			else:   # silent until the run starts, then the intro builds to the drop
				Audio.music("shooter_intro" if state == State.PLAYING else "")

func new_game():
	scroll = 0
	rigged = false
	$pipes.layout = Config.CLASSIC_PIPES if mode == Mode.CLASSIC else []
	$ground.position.x = 0
	$ground.reset_physics_interpolation()
	add_score(-score)
	for s in systems:
		s.reset()
	$hud.set_boss("", 0, 1)
	bird.reset()
	quips.clear()
	$pipes.spawn()
	set_state(State.READY)

func start_game():
	set_state(State.PLAYING)
	bird.flying = true
	bird.flap()
	$pipes.start()
	if mode == Mode.SHOOTER:
		run_started_ms = Time.get_ticks_msec()
		leaderboard.begin_run()
		$pickups.start()
		if heard_drop or not Audio.in_intro():
			heard_drop = true
			$waves.start_next_wave()
		quips.event("start")

func end_run():
	if state != State.PLAYING:
		return
	bird.flying = false
	Audio.play("death")
	var best_before = Save.best(SAVE_KEYS[mode])
	var new_best = Config.DEBUG_BOSS == "" and Save.submit(SAVE_KEYS[mode], score)
	if mode == Mode.SHOOTER:
		heard_drop = true   # retries skip the intro, even if this run ended before the drop
		$game_over.show_result(score, max(score, best_before), new_best)
		set_state(State.DEAD)
		leaderboard.submit(score, $waves.wave, Time.get_ticks_msec() - run_started_ms)
		Audio.play("game_over")
		if not (new_best and quips.event("best")):
			quips.event("death", score)
		return
	quips.clear()
	set_state(State.DIALOGUE)
	for i in 90:   # let the bird land first (up to 1.5s)
		if not bird.falling:
			break
		await get_tree().physics_frame
	$dialogue.play(Config.INTRO_DIALOGUE, bird.position)
	await $dialogue.finished
	mode = Mode.SHOOTER
	Save.unlock_shooter()
	new_game()

# Hints follow the device in use ("Tap" vs "Press Space").
func _input(event):
	if Controls.update(event):
		for ui in [$hud, $title, $game_over]:
			ui.refresh_controls()
	if _is_dev_clear(event):
		Save.clear()
		print("Dev: save cleared")
		get_tree().reload_current_scene.call_deferred()

# Dev key that wipes the save; never in web builds.
func _is_dev_clear(event: InputEvent) -> bool:
	return not OS.has_feature("web") and event is InputEventKey and event.pressed \
		and not event.echo and event.keycode == Config.DEV_CLEAR_SAVE_KEY

func _unhandled_input(event):
	if not event.is_action_pressed("flap"):
		return
	if state == State.TITLE and $title.board.blocks(event):
		return
	match state:
		State.TITLE:
			start_game()
		State.READY:
			start_game()
		State.PLAYING:
			if bird.flying and not rigged:
				bird.flap()
				check_top()

func _physics_process(_delta):
	_check_rig()
	if state in [State.PLAYING, State.TITLE]:
		scroll += Config.SCROLL_SPEED
		if scroll >= int(screen_size.x):
			scroll -= int(screen_size.x)
			$ground.position.x = -scroll
			$ground.reset_physics_interpolation()   # wrap, don't slide back
		$ground.position.x = -scroll

func add_score(points: int):
	var old = score
	score += points
	$hud.set_score(score)
	quips.crossed("pipes" if mode == Mode.CLASSIC else "kills", old, score)

# Classic: flying off the top kills. Shooter: the ceiling just stops you.
func check_top():
	if bird.position.y >= 0:
		return
	if mode == Mode.CLASSIC:
		die()
	else:
		bird.position.y = 0
		bird.velocity.y = 0

# Any hazard touching the bird: instant death in classic, costs a life in shooter.
func damage():
	if state != State.PLAYING or bird.is_protected():
		return
	Fx.shake($camera)
	if mode == Mode.CLASSIC:
		die()
	else:
		var lives = bird.get_node("lives")
		combo.break_chain()
		lives.hit()
		if lives.lives > 0:
			quips.event("hurt", lives.lives)

func die():
	bird.falling = true
	end_run()

# Classic: landing ends the run. Shooter: costs a life and bounces you back up.
func _on_ground_hit():
	if state == State.PLAYING and mode == Mode.SHOOTER:
		damage()
		if state == State.PLAYING:
			bird.flap()
		return
	bird.falling = false
	end_run()

# Pipes only score in classic; from the shooter onward, score is enemies killed.
# The joke needs classic to end: close to pipe RIGGED_PIPE, flapping stops working.
func _check_rig():
	if rigged or mode != Mode.CLASSIC or state != State.PLAYING:
		return
	var p = $pipes.get_pipe(Config.RIGGED_PIPE)
	rigged = p != null and p.position.x - bird.position.x <= Config.RIGGED_DISTANCE

func _on_pipe_scored():
	if mode == Mode.CLASSIC:
		add_score(Config.POINTS_PIPE)

# Points x combo multiplier. Bosses (type has `attacks`) also drop `drops` pickups and shake.
func _on_enemy_killed(pos: Vector2, type: Dictionary):
	var mult = combo.kill()
	var points = type.get("points", Config.POINTS_ENEMY) * mult
	add_score(points)
	if mult > 1 or points > Config.POINTS_ENEMY:
		Fx.float_text($pickups, pos, "+%d" % points, Config.COMBO_COLOR)
	if type.has("attacks"):
		Fx.shake($camera, 24.0, 0.5)
		quips.event("boss_down", type.name)
		for i in type.get("drops", 0):
			$pickups.spawn(pos + Vector2(randf_range(-60, 20), randf_range(-80, 80)))
	else:
		$pickups.try_drop(pos)

func _on_combo_changed(multiplier: int):
	$hud.set_combo(multiplier)
	quips.event("combo", multiplier)

# Pickup effects live in scripts/powerups.gd; their settings in config.gd PICKUPS.
func _on_pickup_collected(kind: String):
	bird.get_node("powerups").apply(kind)
	quips.event("pickup", kind)

# The music drop starts wave 1 of the first shooter run.
func _on_music_drop():
	if mode == Mode.SHOOTER and state == State.PLAYING and not heard_drop:
		heard_drop = true
		$waves.start_next_wave()

func _on_wave_started(n: int, boss_name: String):
	$pipes.auto_spawn = boss_name == ""   # bosses bring their own pipes
	if boss_name != "":
		$hud.banner(Config.BOSS_BANNER % boss_name)
		quips.event("boss", boss_name)
	else:
		$hud.banner(Config.WAVE_BANNER % n)
		quips.event("wave", n)

func _on_retry():
	retries += 1
	new_game()
	quips.event("retry", retries)
