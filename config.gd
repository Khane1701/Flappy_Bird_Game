class_name Config

# Everything meant for tweaking lives here: text, balance, waves, pickups and audio.
# Systems read these at runtime, so tuning never needs edits in their scripts.

# --- Text -------------------------------------------------------------------

# Said by the bird after the first (classic) death, one bubble per line.
const INTRO_DIALOGUE = [
	"...",
	"This is boring.",
	"Why should I avoid pipes?",
	"I have LASERS.",
]
const DIALOGUE_CHARS_PER_SEC : float = 40.0

const HINT_CLASSIC = "Tap / Space / Click to flap"
const HINT_SHOOTER = "Tap / Space / Click to flap\nLasers fire automatically"
const WAVE_BANNER = "WAVE %d"
const GAME_OVER_TITLE = "GAME OVER"
const RETRY_HINT = "Tap / Space / Click to retry"

# --- Bird -------------------------------------------------------------------

const GRAVITY : float = 1000.0
const MAX_FALL_SPEED : float = 600.0
const FLAP_SPEED : float = -500.0
const BIRD_START : Vector2 = Vector2(100, 400)
const LIVES : int = 3
const INVULN_TIME : float = 1.5          # seconds of blinking after a hit

# --- Lasers -----------------------------------------------------------------

const AUTO_FIRE : bool = true            # false = hold J / X / right-click to shoot
const FIRE_DELAY : float = 0.35
const MIN_FIRE_DELAY : float = 0.08
const PLAYER_LASER_SPEED : float = 900.0
const PLAYER_LASER_COLOR : Color = Color(1, 0.3, 0.3)
const ENEMY_LASER_SPEED : float = 450.0
const ENEMY_LASER_COLOR : Color = Color(1, 0.75, 0.1)

# --- Pipes ------------------------------------------------------------------

const SCROLL_SPEED : int = 4             # px per physics tick, pipes and ground
const PIPE_SPAWN_DELAY : float = 1.5
const PIPE_GAP : float = 200.0           # vertical opening between halves
const PIPE_GAP_RANGE : int = 200         # how far the gap can move up/down
const PIPE_HP : int = 3                  # laser hits per half

# --- Score ------------------------------------------------------------------

const POINTS_PIPE : int = 1
const POINTS_ENEMY : int = 1

# --- Waves (Space Invaders, sideways) ---------------------------------------

const ENEMY_TYPES = [
	{hp = 1, tint = Color(0.4, 1, 0.4)},
	{hp = 2, tint = Color(0.45, 0.65, 1)},
	{hp = 3, tint = Color(0.85, 0.45, 1)},
]
# `rows` = enemy type per row, top to bottom. After the last wave it repeats with +1 hp per wave.
const WAVES = [
	{rows = [0, 0, 0], cols = 1, fire_delay = 2.0},
	{rows = [0, 1, 1, 0], cols = 2, fire_delay = 1.6},
	{rows = [1, 0, 2, 0, 1], cols = 2, fire_delay = 1.3},
	{rows = [2, 1, 0, 1, 2], cols = 3, fire_delay = 1.0},
]
const ROW_GAP : float = 90.0
const COL_GAP : float = 90.0
const RIGHT_MARGIN : float = 80.0
const MARCH_STEP : float = 16.0          # px per formation step
const MARCH_RANGE : float = 80.0         # up/down distance before turning
const ADVANCE : float = 20.0             # px the formation creeps left at each turn
const STEP_TIME : Vector2 = Vector2(0.08, 0.5)   # step interval: (wave almost dead, wave full)
const FIRE_SPEEDUP : float = 0.4         # fire delay multiplier with one enemy left
const NEXT_WAVE_DELAY : float = 1.5
const ENEMY_FLY_IN_SPEED : float = 300.0
const ENEMY_WANDER : Vector2 = Vector2(14, 10)   # idle drift around the formation slot

# --- Pickups ----------------------------------------------------------------

# kind -> look. Effects are in main.gd `_on_pickup_collected()`.
const PICKUPS = {
	"rapid_fire": {color = Color(1, 0.85, 0.2), letter = "R"},
	"extra_life": {color = Color(1, 0.45, 0.6), letter = "+"},
}
const PICKUP_SPAWN_DELAY : float = 8.0
const PICKUP_DROP_CHANCE : float = 0.25  # chance a killed enemy drops one
const PICKUP_SPEED : float = 180.0
const RAPID_FIRE_FACTOR : float = 0.75   # fire delay multiplier per rapid_fire

# --- Audio ------------------------------------------------------------------
# Put files anywhere under res:// (e.g. assets/sfx/flap.wav) and set the path.
# Empty paths stay silent, so you can fill these in one at a time.

const SFX = {
	"flap": "",
	"score": "",
	"shoot": "",
	"enemy_shoot": "",
	"enemy_hit": "",
	"enemy_die": "",
	"pipe_hit": "",
	"pipe_break": "",
	"pickup": "",
	"hurt": "",
	"death": "",
	"wave": "",
	"blip": "",          # dialogue typing
	"game_over": "",
}
# Music loops. Played by game state.
const MUSIC = {
	"classic": "",
	"dialogue": "",
	"shooter": "",
	"game_over": "",
}
const MUSIC_VOLUME_DB : float = -6.0
const SFX_VOLUME_DB : float = 0.0
const MUSIC_FADE : float = 0.6           # seconds to fade between tracks
const SFX_PITCH_JITTER : float = 0.05    # random pitch variation per sound
