class_name Config

# Everything meant for tweaking lives here: text, balance, waves, pickups and audio.
# Systems read these at runtime, so tuning never needs edits in their scripts.

# --- Text -------------------------------------------------------------------

# Said by the bird after the first (classic) death, one bubble per line.
const INTRO_DIALOGUE = [
	"...",
	"This is boring.",
	"How about we spice this up a bit?",
]
const DIALOGUE_CHARS_PER_SEC: float = 40.0

const HINT_CLASSIC = "Press Space/Tap to flap"
const HINT_SHOOTER = ""
const WAVE_BANNER = "WAVE %d"
const GAME_OVER_TITLE = "GAME OVER"
const RETRY_HINT = "Press Space/Tap to retry"

# Quips: short lines the bird says in a small bubble, without pausing the game.
#   at       key -> line, always said when the event fires with that key
#   chance   probability of saying one of `lines` for any other key
#   lines    random pool
#   interrupt   random lines ignore QUIP_COOLDOWN
# A line is a String, or an Array of Strings said one after another.
# What the key is, per event:
#   pipes / kills   score reached (classic / shooter); milestones fire once per run
#   wave            wave number
#   start           (none) each shooter run
#   retry           retries so far this session
#   hurt            lives left
#   death           final score
#   pickup          pickup name from PICKUPS
const QUIPS = {
	"pipes": {at = {3: "Wow. Pipes.", 8: "Still pipes.", 15: ["Okay, I get it.", "Pipes."]}},
	"kills":
	{
		at =
		{
			10: "Now we're talking.",
			25: "Pew pew pew.",
			50: ["Wait.", "Are we the villains?"],
			100: "Unstoppable."
		}
	},
	"wave": {at = {2: "There's MORE of them?", 4: "Who keeps sending these?", 6: "I want a raise."}},
	"start": {chance = 0.35, lines = ["Lasers: on.", "Round two.", "Let's go!", "Spicy mode."]},
	"retry":
	{
		at =
		{
			1: "That one didn't count.",
			3: "Lag. Definitely lag.",
			5: ["You know...", "I could fly myself."],
			10: "Ten tries. Proud of you.",
			20: "Please. Let me rest."
		},
		chance = 0.3,
		interrupt = true,
		lines = ["Again.", "One more.", "Focus this time."]
	},
	"hurt": {at = {1: "Last feather!"}, chance = 0.35, lines = ["Ouch!", "Hey!", "Watch it!", "My wing!"]},
	"death":
	{
		at = {0: "Not even ONE?"},
		chance = 0.7,
		interrupt = true,
		lines = ["That was your fault.", "My feathers...", "I blame the controls.", "Ow."]
	},
	"pickup": {at = {"extra_life": "Spare bird!"}, chance = 0.2, lines = ["Ooh, shiny.", "Mine!", "Yoink."]},
}
const QUIP_TIME: float = 1.4  # seconds a line stays after it finishes typing
const QUIP_COOLDOWN: float = 4.0  # random lines wait this long after any quip
const QUIP_MAX_WIDTH: float = 280.0
const QUIP_FONT_SIZE: int = 20

# Floating text on pickup (each PICKUPS entry's `text`).
const POPUP_RISE: float = 70.0  # px it drifts up
const POPUP_TIME: float = 0.9  # seconds until gone
const POPUP_FONT_SIZE: int = 24

# --- Bird -------------------------------------------------------------------

const GRAVITY: float = 1000.0
const MAX_FALL_SPEED: float = 600.0
const FLAP_SPEED: float = -500.0
const BIRD_START: Vector2 = Vector2(100, 400)
const LIVES: int = 3
const INVULN_TIME: float = 1.5  # seconds of blinking after a hit

# --- Lasers -----------------------------------------------------------------

const AUTO_FIRE: bool = true  # false = hold J / X / right-click to shoot
const FIRE_DELAY: float = 0.35  # base seconds between shots (weapons multiply this)
const MIN_FIRE_DELAY: float = 0.08

# Player weapons. Picked up via PICKUPS entries of type "weapon"; "single" is the default.
#   shots     angle in degrees of each bullet per trigger pull
#   delay     multiplier on FIRE_DELAY
#   damage    hp removed per hit (pipes have PIPE_HP, enemies their type hp)
#   pierce    extra targets a bullet passes through
#   size      bullet scale
#   wave_amp / wave_freq   sideways wobble in px / cycles per second
#   color     tint (placeholder rectangle, or the sprite: use white to keep its colors)
#   sprite    optional texture path, drawn pointing right; empty = placeholder rectangle
const WEAPONS = {
	"single":
	{
		shots = [0.0],
		speed = 900.0,
		delay = 1.0,
		damage = 1,
		pierce = 0,
		size = 1.0,
		color = Color(1, 0.3, 0.3)
	},
	"triple":
	{
		shots = [-12.0, 0.0, 12.0],
		speed = 850.0,
		delay = 1.3,
		damage = 1,
		pierce = 0,
		size = 0.9,
		color = Color(1, 0.55, 0.2)
	},
	"big":
	{
		shots = [0.0],
		speed = 550.0,
		delay = 2.0,
		damage = 3,
		pierce = 2,
		size = 2.6,
		color = Color(1, 0.2, 0.5)
	},
	"flowy":
	{
		shots = [0.0],
		speed = 650.0,
		delay = 0.45,
		damage = 1,
		pierce = 0,
		size = 0.6,
		wave_amp = 45.0,
		wave_freq = 2.0,
		color = Color(0.3, 0.95, 1)
	},
}

# Enemy bullets (all enemy types). `speed` is the default; a type's gun can override it.
const ENEMY_BULLET = {speed = 450.0, color = Color(1, 0.75, 0.1), size = 1.0, sprite = ""}

# --- Pipes ------------------------------------------------------------------

const SCROLL_SPEED: int = 4  # px per physics tick, pipes and ground
const PIPE_SPAWN_DELAY: float = 1.5
const PIPE_GAP: float = 200.0  # vertical opening between halves
const PIPE_GAP_RANGE: int = 200  # how far the gap can move up/down
const PIPE_HP: int = 3  # laser hits per half
const PIPE_COLOR: Color = Color(0.45, 0.75, 0.25)  # break splash
const PIPE_BREAK_PARTICLES: int = 70

# --- Score ------------------------------------------------------------------

const POINTS_PIPE: int = 1  # classic mode only
const POINTS_ENEMY: int = 1  # shooter mode scores only enemy kills

# --- Waves (Space Invaders, sideways) ---------------------------------------

# Every enemy joins the formation and can be picked by its row's formation fire.
#   hp, tint      tint colors the sprite (use white to keep its colors)
#   sprite        optional texture path, drawn facing left; empty = tinted bird placeholder
#   scale         size of sprite and hitbox
#   gun           fires on its own too: delay = [min, max] s between volleys,
#                 shots = angles in degrees, aim = aim at the bird, speed = bullet speed
#   dive          leaves the formation to swoop at the bird, then loops back in from the right:
#                 delay = [min, max] s in formation before each dive, windup = s of shaking first,
#                 speed = px/s, turn = homing in rad/s (until it passes the bird)
const ENEMY_TYPES = {
	"grunt": {hp = 1, tint = Color(0.4, 1, 0.4)},
	"tank": {hp = 2, tint = Color(0.45, 0.65, 1)},
	"brute": {hp = 3, tint = Color(0.85, 0.45, 1), scale = 1.25},
	"diver":
	{
		hp = 1,
		tint = Color(1, 0.4, 0.3),
		dive = {delay = [2.5, 6.0], windup = 0.5, speed = 420.0, turn = 2.2},
	},
	"gunner":
	{
		hp = 2,
		tint = Color(1, 0.85, 0.3),
		gun = {delay = [1.8, 3.0], shots = [-12.0, 0.0, 12.0], aim = true, speed = 380.0},
	},
}
# `rows` = enemy type per row, top to bottom. After the last wave it repeats with +1 hp per wave.
const WAVES = [
	{rows = ["grunt", "grunt", "grunt"], cols = 1, fire_delay = 2.0},
	{rows = ["grunt", "tank", "tank", "grunt"], cols = 2, fire_delay = 1.6},
	{rows = ["diver", "grunt", "grunt", "diver"], cols = 2, fire_delay = 1.6},
	{rows = ["tank", "grunt", "gunner", "grunt", "tank"], cols = 2, fire_delay = 1.3},
	{rows = ["diver", "tank", "brute", "tank", "diver"], cols = 2, fire_delay = 1.2},
	{rows = ["brute", "gunner", "diver", "gunner", "brute"], cols = 3, fire_delay = 1.0},
]
const ROW_GAP: float = 90.0
const COL_GAP: float = 90.0
const RIGHT_MARGIN: float = 80.0
const MARCH_RANGE: float = 80.0  # formation sways this far up and down
const MARCH_SPEED: Vector2 = Vector2(3.0, 0.9)  # sway speed, rad/s: (one enemy left, full wave)
const ADVANCE_SPEED: float = 4.0  # px/s the formation creeps left (scales with sway speed)
const FIRE_SPEEDUP: float = 0.4  # fire delay multiplier with one enemy left
const NEXT_WAVE_DELAY: float = 1.5
const ENEMY_FLY_IN_EASE: float = 3.5  # higher = faster fly-in (eased, slows into its slot)
const ENEMY_WANDER: Vector2 = Vector2(14, 10)  # idle drift around the formation slot

# --- Pickups ----------------------------------------------------------------

# One entry per pickup. `type` picks the effect (see scripts/powerups.gd, one
# `_apply_<type>()` per type); every other value is that effect's setting.
# New pickup of an existing type = new entry here. New type = new function there.
#   chance           chance a killed enemy drops this one (rolled per pickup, at most one
#                    drop per kill); also its weight for the timed spawns
#   text             floats up when collected
#   letter / color   look of the placeholder diamond
#   sprite           optional texture path; replaces the diamond
const PICKUPS = {
	"triple":
	{
		type = "weapon",
		weapon = "triple",
		duration = 12.0,
		chance = 0.04,
		text = "TRIPLE SHOT",
		letter = "3",
		color = Color(1, 0.55, 0.2),
		sprite = "",
	},
	"big":
	{
		type = "weapon",
		weapon = "big",
		duration = 12.0,
		chance = 0.04,
		text = "BIG GUN",
		letter = "B",
		color = Color(1, 0.3, 0.55),
		sprite = "",
	},
	"flowy":
	{
		type = "weapon",
		weapon = "flowy",
		duration = 12.0,
		chance = 0.04,
		text = "WAVE BEAM",
		letter = "~",
		color = Color(0.3, 0.95, 1),
		sprite = "",
	},
	"rapid_fire":
	{
		type = "rapid_fire",
		factor = 0.75,
		chance = 0.04,
		text = "FIRE RATE UP",
		letter = "R",
		color = Color(1, 0.85, 0.2),
		sprite = "",
	},
	"extra_life":
	{
		type = "extra_life",
		chance = 0.02,
		text = "+1 LIFE",
		letter = "+",
		color = Color(1, 0.45, 0.6),
		sprite = "",
	},
	"shield":
	{
		# Bubble that soaks hits. Bullets cost 1 hp each; touching enemies/pipes costs 1 hp per contact_cooldown.
		type = "shield",
		hp = 3,
		duration = 12.0,
		radius = 44.0,
		contact_cooldown = 0.6,
		chance = 0.04,
		text = "SHIELD",
		letter = "S",
		color = Color(0.45, 0.8, 1),
		sprite = "",
	},
	"reflector":
	{
		# Breakout paddle in front of the bird. Enemy bullets bounce back, angled by where they hit,
		# and ricochet off the top/bottom until they hit an enemy or leave on the right.
		type = "reflector",
		duration = 10.0,
		height = 110.0,
		offset = 50.0,
		speed = 700.0,
		max_angle = 55.0,
		damage = 2,
		bullet_color = Color(1, 1, 1),
		chance = 0.04,
		text = "PADDLE",
		letter = "P",
		color = Color(0.9, 0.9, 1),
		sprite = "",
	},
	"invincible":
	{
		type = "invincible",
		duration = 6.0,
		chance = 0.02,
		text = "INVINCIBLE",
		letter = "*",
		color = Color(1, 0.9, 0.4),
		sprite = "",
	},
}
const PICKUP_SPAWN_DELAY: float = 6.0
const PICKUP_SPEED: float = 180.0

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
	"enemy_dive": "",
	"blip": "",  # dialogue typing
	"game_over": "",
}
# Music loops. Played by game state.
const MUSIC = {
	"classic": "",
	"dialogue": "",
	"shooter": "",
	"game_over": "",
}
const MUSIC_VOLUME_DB: float = -6.0
const SFX_VOLUME_DB: float = 0.0
const MUSIC_FADE: float = 0.6  # seconds to fade between tracks
const SFX_PITCH_JITTER: float = 0.05  # random pitch variation per sound
