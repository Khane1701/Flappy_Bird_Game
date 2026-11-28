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
const FIRE_DELAY : float = 0.35          # base seconds between shots (weapons multiply this)
const MIN_FIRE_DELAY : float = 0.08

# Player weapons. Picked up via PICKUPS entries of type "weapon"; "single" is the default.
#   shots     angle in degrees of each bullet per trigger pull
#   delay     multiplier on FIRE_DELAY
#   damage    hp removed per hit (pipes have PIPE_HP, enemies their type hp)
#   pierce    extra targets a bullet passes through
#   size      bullet scale
#   wave_amp / wave_freq   sideways wobble in px / cycles per second
const WEAPONS = {
	"single": {shots = [0.0], speed = 900.0, delay = 1.0, damage = 1, pierce = 0, size = 1.0, color = Color(1, 0.3, 0.3)},
	"triple": {shots = [-12.0, 0.0, 12.0], speed = 850.0, delay = 1.3, damage = 1, pierce = 0, size = 0.9, color = Color(1, 0.55, 0.2)},
	"big": {shots = [0.0], speed = 550.0, delay = 2.0, damage = 3, pierce = 2, size = 2.6, color = Color(1, 0.2, 0.5)},
	"flowy": {shots = [0.0], speed = 650.0, delay = 0.45, damage = 1, pierce = 0, size = 0.6, wave_amp = 45.0, wave_freq = 2.0, color = Color(0.3, 0.95, 1)},
}

const ENEMY_LASER_SPEED : float = 450.0
const ENEMY_LASER_COLOR : Color = Color(1, 0.75, 0.1)

# --- Pipes ------------------------------------------------------------------

const SCROLL_SPEED : int = 4             # px per physics tick, pipes and ground
const PIPE_SPAWN_DELAY : float = 1.5
const PIPE_GAP : float = 200.0           # vertical opening between halves
const PIPE_GAP_RANGE : int = 200         # how far the gap can move up/down
const PIPE_HP : int = 3                  # laser hits per half

# --- Score ------------------------------------------------------------------

const POINTS_PIPE : int = 1              # classic mode only
const POINTS_ENEMY : int = 1             # shooter mode scores only enemy kills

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
const MARCH_RANGE : float = 80.0         # formation sways this far up and down
const MARCH_SPEED : Vector2 = Vector2(3.0, 0.9)  # sway speed, rad/s: (one enemy left, full wave)
const ADVANCE_SPEED : float = 4.0        # px/s the formation creeps left (scales with sway speed)
const FIRE_SPEEDUP : float = 0.4         # fire delay multiplier with one enemy left
const NEXT_WAVE_DELAY : float = 1.5
const ENEMY_FLY_IN_EASE : float = 3.5    # higher = faster fly-in (eased, slows into its slot)
const ENEMY_WANDER : Vector2 = Vector2(14, 10)   # idle drift around the formation slot

# --- Pickups ----------------------------------------------------------------

# One entry per pickup. `type` picks the effect (see scripts/powerups.gd, one
# `_apply_<type>()` per type); every other value is that effect's setting.
# New pickup of an existing type = new entry here. New type = new function there.
#   letter / color   look of the drifting diamond
#   weight           relative spawn chance
const PICKUPS = {
	"triple": {type = "weapon", weapon = "triple", duration = 12.0, letter = "3", color = Color(1, 0.55, 0.2), weight = 1.0},
	"big": {type = "weapon", weapon = "big", duration = 12.0, letter = "B", color = Color(1, 0.3, 0.55), weight = 1.0},
	"flowy": {type = "weapon", weapon = "flowy", duration = 12.0, letter = "~", color = Color(0.3, 0.95, 1), weight = 1.0},
	"rapid_fire": {type = "rapid_fire", factor = 0.75, letter = "R", color = Color(1, 0.85, 0.2), weight = 1.0},
	"extra_life": {type = "extra_life", letter = "+", color = Color(1, 0.45, 0.6), weight = 0.5},
	# Bubble that soaks hits. Bullets cost 1 hp each; touching enemies/pipes costs 1 hp per contact_cooldown.
	"shield": {type = "shield", hp = 3, duration = 12.0, radius = 44.0, contact_cooldown = 0.6, letter = "S", color = Color(0.45, 0.8, 1), weight = 1.0},
	# Breakout paddle in front of the bird. Enemy bullets bounce back, angled by where they hit,
	# and ricochet off the top/bottom until they hit an enemy or leave on the right.
	"reflector": {type = "reflector", duration = 10.0, height = 110.0, offset = 50.0, speed = 700.0, max_angle = 55.0, damage = 2, bullet_color = Color(1, 1, 1), letter = "P", color = Color(0.9, 0.9, 1), weight = 1.0},
	"invincible": {type = "invincible", duration = 6.0, letter = "*", color = Color(1, 0.9, 0.4), weight = 0.5},
}
const PICKUP_SPAWN_DELAY : float = 6.0
const PICKUP_DROP_CHANCE : float = 0.25  # chance a killed enemy drops one
const PICKUP_SPEED : float = 180.0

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
	"shield_hit": "",
	"shield_break": "",
	"reflect": "",
	"powerup_end": "",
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
