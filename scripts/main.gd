extends Node

# Glue: game mode, state, score and damage rules. Each system is its own node:
#   pipes, pickups, waves, lasers   world systems with reset() / start(), frozen outside PLAYING
#   bird (+ lives, gun)             player
#   hud, game_over, dialogue        UI
# All signals are connected here in code, so editor re-saves of main.tscn can't drop them.
# CLASSIC is plain flappy bird. The first death plays the intro and switches to SHOOTER for good.

enum Mode { CLASSIC, SHOOTER }
enum State { READY, PLAYING, DIALOGUE, DEAD }

@export var shooter_intro : PackedStringArray = [
	"...",
	"This is boring.",
	"Why should I avoid pipes?",
	"I have LASERS.",
]

const HINTS = {
	Mode.CLASSIC: "Space / Click to flap",
	Mode.SHOOTER: "Space / Click to flap\nLasers fire automatically",
}

var mode : Mode = Mode.CLASSIC
var state : State = State.READY
var score : int = 0
var scroll : int = 0

@onready var screen_size : Vector2 = get_viewport().get_visible_rect().size
@onready var bird = $bird
@onready var systems : Array[Node] = [$pipes, $pickups, $waves, $lasers]

func _ready():
	var ground_top = screen_size.y - $ground/Sprite2D.texture.get_height()
	$pipes.center_y = ground_top / 2
	$waves.play_height = ground_top
	$pickups.play_height = ground_top

	$pipes.scored.connect(add_score.bind(1))
	$pickups.collected.connect(_on_pickup_collected)
	$waves.wave_started.connect(func(n): $hud.banner("WAVE %d" % n))
	$waves.enemy_killed.connect(_on_enemy_killed)
	$waves.fire.connect($lasers.fire_enemy)
	bird.hurt.connect(damage)
	bird.get_node("gun").fired.connect($lasers.fire_player)
	bird.get_node("lives").changed.connect($hud.set_lives)
	bird.get_node("lives").died.connect(die)
	$ground.hit.connect(_on_ground_hit)
	$game_over.restart.connect(new_game)
	new_game()

func set_state(new_state: State):
	state = new_state
	for s in systems:
		s.process_mode = Node.PROCESS_MODE_INHERIT if state == State.PLAYING else Node.PROCESS_MODE_DISABLED
	bird.get_node("gun").enabled = state == State.PLAYING and mode == Mode.SHOOTER
	$hud.show_hint(HINTS[mode] if state == State.READY else "")
	$hud.show_lives(mode == Mode.SHOOTER)
	$game_over.visible = state == State.DEAD

func new_game():
	scroll = 0
	add_score(-score)
	for s in systems:
		s.reset()
	bird.reset()
	$pipes.spawn()
	set_state(State.READY)

func start_game():
	set_state(State.PLAYING)
	bird.flying = true
	bird.flap()
	$pipes.start()
	if mode == Mode.SHOOTER:
		$pickups.start()
		$waves.start_next_wave()

func end_run():
	if state != State.PLAYING:
		return
	bird.flying = false
	if mode == Mode.SHOOTER:
		set_state(State.DEAD)
		return
	set_state(State.DIALOGUE)
	for i in 90:   # let the bird land first (up to 1.5s)
		if not bird.falling:
			break
		await get_tree().physics_frame
	$dialogue.play(shooter_intro, bird.position)
	await $dialogue.finished
	mode = Mode.SHOOTER
	new_game()

func _unhandled_input(event):
	if not event.is_action_pressed("flap"):
		return
	match state:
		State.READY:
			start_game()
		State.PLAYING:
			if bird.flying:
				bird.flap()
				check_top()

func _physics_process(_delta):
	if state == State.PLAYING:
		scroll = (scroll + $pipes.scroll_speed) % int(screen_size.x)
		$ground.position.x = -scroll

func add_score(points: int):
	score += points
	$hud.set_score(score)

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
	if state != State.PLAYING:
		return
	Fx.shake($camera)
	if mode == Mode.CLASSIC:
		die()
	else:
		bird.get_node("lives").hit()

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

func _on_enemy_killed(pos: Vector2):
	add_score(1)
	$pickups.try_drop(pos)

# Add new pickup effects here, and the kind + color + letter in pickups.gd.
func _on_pickup_collected(kind: String):
	match kind:
		"rapid_fire":
			bird.get_node("gun").speed_up(0.75)
		"extra_life":
			bird.get_node("lives").add()
		_:
			push_warning("Unknown pickup: %s" % kind)
