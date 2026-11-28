extends Node

# Glue: game mode, start/stop, score and HUD. Each system is its own node:
#   pipes, waves, lasers, pickups  (world systems: reset() / start(), frozen on death)
#   bird/lives, bird/gun           (bird components)
# CLASSIC is plain flappy bird. The first death plays the intro and switches to SHOOTER for good.

enum Mode { CLASSIC, SHOOTER }

@export var shooter_intro : PackedStringArray = [
	"...",
	"This is boring.",
	"Why should I avoid pipes?",
	"I have LASERS.",
]

var mode : Mode = Mode.CLASSIC
var game_running : bool = false
var game_over : bool = false
var score : int = 0
var scroll : int = 0

@onready var screen_size : Vector2 = get_viewport().get_visible_rect().size
@onready var systems : Array[Node] = [$pipes, $waves, $lasers, $pickups]

func _ready():
	var ground_top = screen_size.y - $ground/Sprite2D.texture.get_height()
	$pipes.center_y = ground_top / 2
	$waves.play_height = ground_top
	$pickups.play_height = ground_top
	new_game()

func new_game():
	game_running = false
	game_over = false
	scroll = 0
	add_score(-score)
	$game_over.hide()
	$lives_label.visible = mode == Mode.SHOOTER
	for s in systems:
		s.reset()
		s.process_mode = Node.PROCESS_MODE_INHERIT
	$bird.reset()
	$pipes.spawn()

func _unhandled_input(event):
	if game_over or not event.is_action_pressed("flap"):
		return
	if not game_running:
		start_game()
	elif $bird.flying:
		$bird.flap()
		check_top()

func start_game():
	game_running = true
	$bird.flying = true
	$bird.flap()
	$pipes.start()
	if mode == Mode.SHOOTER:
		$bird/gun.enabled = true
		$pickups.start()
		$waves.start_next_wave()

func stop_game():
	if game_over:
		return
	game_over = true
	game_running = false
	$bird.flying = false
	$bird/gun.enabled = false
	for s in systems:
		s.process_mode = Node.PROCESS_MODE_DISABLED
	if mode == Mode.CLASSIC:
		mode = Mode.SHOOTER
		$dialogue.play(shooter_intro)
		await $dialogue.finished
		new_game()
	else:
		$game_over.show()

func _physics_process(_delta):
	if game_running:
		scroll = (scroll + $pipes.scroll_speed) % int(screen_size.x)
		$ground.position.x = -scroll

func add_score(points: int):
	score += points
	$score_label.text = str(score)

func check_top():
	if $bird.position.y < 0:
		die()

# Pipes, enemies and enemy lasers: instant death in classic, costs a life in shooter.
func damage():
	if game_over:
		return
	if mode == Mode.CLASSIC:
		die()
	else:
		$bird/lives.hit()

func die():
	$bird.falling = true
	stop_game()

func _on_ground_hit():
	$bird.falling = false
	stop_game()

func _on_game_over_restart():
	new_game()

func _on_lives_changed(lives: int):
	$lives_label.text = "LIVES %d" % lives

func _on_wave_started(number: int):
	$wave_label.text = "WAVE %d" % number
	$wave_label.modulate.a = 1.0
	create_tween().tween_property($wave_label, "modulate:a", 0.0, 1.0).set_delay(1.0)

func _on_enemy_killed(pos: Vector2):
	add_score(1)
	$pickups.try_drop(pos)

# Add new pickup effects here, and the kind + color in pickups.gd.
func _on_pickup_collected(kind: String):
	match kind:
		"rapid_fire":
			$bird/gun.speed_up(0.75)
		"extra_life":
			$bird/lives.add()
		_:
			push_warning("Unknown pickup: %s" % kind)
