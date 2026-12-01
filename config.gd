class_name Config

# Everything meant for tweaking lives here: text, balance, waves, pickups and audio.
# Systems read these at runtime, so tuning never needs edits in their scripts.

# --- Text -------------------------------------------------------------------

# Said by the bird after the first (classic) death, one bubble per line.
const INTRO_DIALOGUE = [
	"...",
	"I've been flapping my whole life.",
	"Only to slam into a stupid pipe.",
	"I've had enough.",
]
const DIALOGUE_CHARS_PER_SEC: float = 40.0

# Hints use %s for the input verb, picked by device (scripts/controls.gd).
const INPUT_VERB = {"touch": "Tap", "keys": "Press Space"}

# Title screen. The subtitle is the setup for the twist.
const GAME_TITLE = "LITERALLY JUST FLAPPY BIRD"
const TITLE_SUBTITLE = "No funny business here. Promise."
const TITLE_HINT = "%s to flap"
const TITLE_FADE: float = 0.35  # seconds the title takes to fade out
const HOVER_RANGE: float = 10.0  # px the bird bobs on the title / ready screen
const HOVER_SPEED: float = 3.0  # rad/s

const HINT_CLASSIC = "%s to flap"
const HINT_SHOOTER = ""
const WAVE_BANNER = "WAVE %d"
const GAME_OVER_TITLE = "GAME OVER"
const RETRY_HINT = "%s to retry"
const SCORE_TEXT = "SCORE %d"
const BEST_TEXT = "BEST %d"
const NEW_BEST_TEXT = "NEW BEST!"
const COMBO_TEXT = "x%d COMBO"
const BOSS_BANNER = "WARNING\n%s"
const BOSS_PROGRESS_TEXT = "DANGER METER"  # bar at the bottom, fills toward the next boss
const BOSS_PROGRESS_COLOR: Color = Color(1, 0.75, 0.2)
const BOSS_PROGRESS_FADE = 0.5   # seconds; the meter fades out while a boss is up, back in after

# Quips: short lines the bird says in a small bubble, without pausing the game.
#   at       key -> line, always said when the event fires with that key
#   chance   probability of saying one of `lines` for any other key
#   lines    random pool
#   interrupt   cuts off the current line; random lines also ignore QUIP_COOLDOWN
# Otherwise lines never cut each other off: a random line is skipped while the bubble
# is busy, and an `at` line waits (only the newest one, for up to QUIP_PENDING_TIME).
# A line is a String, an Array of Strings said one after another, or {one_of = [...]}
# to say just one of them, picked at random.
# What the key is, per event:
#   pipes / kills   score reached (classic / shooter); milestones fire once per run
#   wave            wave number
#   start           (none) each shooter run
#   retry           retries so far this session
#   hurt            lives left
#   death           final score
#   pickup          pickup name from PICKUPS
#   combo           combo multiplier reached
#   boss            boss name, when its wave starts
#   boss_down       boss name, when it dies
#   best            new best score, said instead of a death line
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
	"wave":
	{at = {2: "There's MORE of them?", 4: "Who keeps sending these?", 6: "I want a raise."}},
	"start": {chance = 0.35, lines = ["Round two.", "Let's go!", "Spicy mode."]},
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
	"hurt":
	{
		at = {1: {one_of = ["Last feather!", "Emergency alert!", "Not panicking at all."]}},
		chance = 0.2,
		lines = ["Ouch!", "Hey!", "Watch it!", "My wing!", "F*CK!"]
	},
	"death":
	{
		at = {0: "Not even ONE?"},
		chance = 0.7,
		interrupt = true,
		lines = ["That was your fault.", "My feathers...", "I blame the controls.", "Ow."]
	},
	"pickup":
	{
		at =
		{
			"extra_life":
			{
				one_of =
				[
					"Spare bird!",
					"Backup feathers!",
					"Extra me. Nice.",
					"I'm invincible! (Not really.)",
					"One more try in the bank.",
					"Ha! Can't kill me now.",
				]
			}
		},
		chance = 0.12,
		lines = ["Ooh, shiny.", "Mine!", "Yoink."]
	},
	"combo": {at = {3: "I'm on fire!", 5: "MAXIMUM BIRD."}},
	"boss":
	{
		interrupt = true,
		lines = ["That's a big one.", ["Oh no.", "Oh no no no."], "Is that... my landlord?"]
	},
	"boss_down":
	{interrupt = true, lines = ["Who's the boss now?", "Big bird wins.", "And STAY down."]},
	"best":
	{
		interrupt = true,
		lines = ["New record. Obviously.", "Frame that score.", "Told you I'm good."]
	},
}
const QUIP_TIME: float = 2.0  # seconds a line stays after it finishes typing
const QUIP_COOLDOWN: float = 8.0  # random lines wait this long after any quip
const QUIP_GAP: float = 0.8  # quiet time between two lines
const QUIP_PENDING_TIME: float = 4.0  # a fixed line that has to wait is dropped after this
const QUIP_MAX_WIDTH: float = 280.0
const QUIP_FONT_SIZE: int = 20

# Floating text on pickup (each PICKUPS entry's `name`).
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
#   color     tint of the placeholder rectangle (drawn art "bullet_<name>" keeps its colors)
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
const ENEMY_BULLET = {speed = 450.0, color = Color(1, 0.75, 0.1), size = 1.0}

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

# The setup for the joke: classic always ends. Its pipes follow CLASSIC_PIPES (gap offsets
# from the middle, - is up). Once pipe RIGGED_PIPE is RIGGED_DISTANCE px ahead of the bird,
# flap input quietly stops working: too close to fall under it, so the bird runs into it.
const CLASSIC_PIPES = [0, 90, -60, 40, -100, -180]
const RIGGED_PIPE: int = 6
const RIGGED_DISTANCE: float = 220.0
const POINTS_ENEMY: int = 1  # shooter mode scores only enemy kills; ENEMY_TYPES / BOSSES can set `points`

# Best score per mode. On web, user:// is the browser's IndexedDB, so it survives reloads.
const SAVE_PATH = "user://save.cfg"
# Dev key: wipes the save and restarts at the title in classic. Off in web builds.
const DEV_CLEAR_SAVE_KEY: Key = KEY_F3

# --- Leaderboard --------------------------------------------------------------

# Online scores, served by server/ (a Cloudflare Worker, see server/README.md). Shown on the
# shooter game over and on the title once the shooter is unlocked. Players sign in with a
# name + password, so their scores follow them across browsers.
# Off when the URL is empty or res://secrets.gd (the signing key, gitignored) is missing.
const LEADERBOARD_URL = "https://flappy-leaderboard.tonasthesecond.workers.dev"  # e.g. "https://flappy-leaderboard.<you>.workers.dev", no trailing /
const LEADERBOARD_MODE = "shooter"  # only the shooter is ranked (classic is rigged to end)
const LEADERBOARD_SIZE: int = 50  # rows fetched; the list scrolls
const LEADERBOARD_TIMEOUT: float = 8.0  # seconds per request
const BOARD_TITLE = "LEADERBOARD"
const BOARD_DEADZONE: int = 40  # px around the panel where taps don't flap/restart
const BOARD_NAME_HINT = "name"
const BOARD_PASSWORD_HINT = "password"
const BOARD_SIGN_IN = "SIGN IN"
const BOARD_SIGN_OUT = "sign out"
const BOARD_SIGNED_IN = "Playing as %s"
const BOARD_SIGN_IN_TO_POST = "Sign in to post your %d"  # a finished run waits for sign-in
const BOARD_SIGN_IN_PROMPT = "New name = new account"
const BOARD_CREATED = "Welcome, %s!"
const BOARD_LOADING = "Loading..."
const BOARD_SENDING = "Posting score..."
const BOARD_RANK = "You're #%d  (best %d)"
const BOARD_NEW_BEST = "New best! You're #%d"
const BOARD_EMPTY = "No scores yet. Be the first!"
const BOARD_OFFLINE = "Leaderboard offline"
const BOARD_ROW = "%d.  %s"  # rank, name (score is right-aligned)
const BOARD_ERROR_COLOR: Color = Color8(200, 40, 30)
# Board look, picked from the sprites: sand from the ground, orange + brown from the restart button.
const BOARD_SAND: Color = Color8(222, 215, 152)
const BOARD_SAND_DARK: Color = Color8(204, 194, 128)  # every other row, scrollbar track
const BOARD_BROWN: Color = Color8(85, 48, 6)  # borders, text outlines
const BOARD_ORANGE: Color = Color8(230, 97, 29)  # buttons
const BOARD_ORANGE_DARK: Color = Color8(189, 78, 21)  # pressed buttons

# Combo (shooter): a kill streak with no timeout. Every COMBO_STEP kills in a streak
# the next kills score 1 more (2 in a row -> next kill is worth 2), up to COMBO_MAX.
# Only getting hurt resets it.
const COMBO_STEP: int = 2
const COMBO_MAX: int = 20
const COMBO_COLOR: Color = Color(1, 0.85, 0.2)  # combo label and "+N" popups

# --- Waves (Space Invaders, sideways) ---------------------------------------

# Every enemy joins the formation and can be picked by its row's formation fire.
#   hp, tint      tint colors the placeholder bird and the death burst (not drawn art)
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
# Waves 1..WAVES.size() are hand-made: `rows` = enemy type per row, top to bottom.
# After them, waves are generated from WAVE_GEN and get harder every wave.
# Every BOSS_EVERY-th wave is a boss fight instead (a random one from BOSS_POOL).
const WAVES = [
	{rows = ["grunt", "grunt", "grunt"], cols = 1, fire_delay = 2.0},
	{rows = ["grunt", "tank", "tank", "grunt"], cols = 2, fire_delay = 1.6},
	{rows = ["diver", "grunt", "grunt", "diver"], cols = 2, fire_delay = 1.6},
]
# Generated waves. `level` = waves past the hand-made ones (1, 2, 3...).
#   types           weight of each enemy type; rows are rolled for the top half and mirrored
#   rows / cols     [start, max]; +1 every `rows_every` / `cols_every` levels
#   fire_delay      [start, min] formation fire delay; multiplied by fire_decay each level
#   bullet_speedup  enemy bullets +this much speed per level (1.0 = Config speed), up to bullet_max
#   hp_every        every enemy gets +1 hp every this many levels
const WAVE_GEN = {
	types = {"grunt": 4.0, "tank": 3.0, "diver": 2.0, "gunner": 1.5, "brute": 1.0},
	rows = [4, 6],
	rows_every = 2,
	cols = [2, 4],
	cols_every = 3,
	fire_delay = [1.4, 0.55],
	fire_decay = 0.92,
	bullet_speedup = 0.04,
	bullet_max = 1.5,
	hp_every = 4,
}
const BOSS_EVERY: int = 5
# Testing: a BOSSES name (e.g. "pipe_king") skips Flappy mode and opens the shooter on that
# boss, and every boss wave is that boss. Leaderboard and best score are off. "" = normal game.
const DEBUG_BOSS: String = ""
# Bosses come in laps: each lap is BOSS_POOL in a random order (never the same boss twice
# in a row), so every boss shows up once per lap.
const BOSS_POOL = ["mothership", "overlord", "pipe_king"]
const BOSS_TELEGRAPH: float = 0.5  # s a boss flashes before each attack
const BOSS_FLASH: float = 0.45  # telegraph flash brightness (0 = none, 0.9 = blown out)
const BOSS_RAGE_TINT: float = 0.25  # how strongly `rage_tint` colors a raging boss (0..1)

# A boss is one big enemy with an hp bar. It sweeps up and down near the right edge and runs
# its `attacks` in order, waiting `pause` [min, max] s between them. Before each attack it
# flashes for BOSS_TELEGRAPH s.
# Below `rage_at` of its hp it turns `rage_tint` and attacks `rage_speedup` x faster.
# Bosses come in random laps (BOSS_POOL). Each time one comes back its hp is multiplied by
# `hp_growth`, and BOSS_LOOP scales the rest. `drops` = guaranteed pickups.
#   spread   one volley: `shots` angles (aimed at the bird if `aim`)
#   burst    `count` aimed shots, `interval` s apart
#   spiral   `count` shots, `interval` s apart, angle going from `from` by `step` degrees
#   summon   `count` enemies of `type` join the fight (never more than `max_minions` alive)
#   beam     slides toward the bird's lane at `track` px/s while a warning line flashes for
#            `warn` s, then fires a `width` px laser to the left edge for `time` s
#            optional `pods`: points on the art (art px from its centre); one laser fires
#            from the centre outward through each instead, behind the boss (see OVERLORD_PODS)
#   charge   shakes for `windup` s with a warning line along its lane, lining up with the bird
#            (`track` px/s) for the first `lock` fraction of it, then holding that lane; then
#            rams left at `speed` px/s until its centre reaches x = `reach`, and eases back
#   wall     `count` full-height walls of bullets, `interval` s apart: one every `spacing` px,
#            except a `gap` px opening at a random height (fly through it, like a pipe)
#   pipes    `count` pipe pairs, `interval` s apart, launched from the boss with a `gap` px
#            opening at a random height. Each fades in as a harmless ghost for `fade` s, then
#            turns solid and scrolls like a normal pipe (and can be shot apart). They appear
#            `back` px behind the boss's mouth (further right = more room).
#   crusher  a ghost pipe pair appears on the bird's column for `warn` s, showing a `gap` px
#            opening at a random height, then turns solid for `time` s and fades away
# Normal pipes stop spawning during boss fights.
# The overlord's six laser pods on its art (art pixels from the sprite's center):
# the side cannons and the centres of the four corner pods. Its beams fire
# from the core outward through each.
const OVERLORD_PODS = [
	Vector2(-24, 0),
	Vector2(24, 0),
	Vector2(-12.4, -14.3),
	Vector2(11.8, -14.3),
	Vector2(-11.8, 14.3),
	Vector2(11.8, 14.3),
]
const BOSSES = {
	"mothership":
	{
		name = "THE MOTHERSHIP",
		hp = 40,
		hp_growth = 1.5,
		points = 20,
		drops = 2,
		tint = Color(1, 0.4, 0.35),
		rage_tint = Color(1, 0.15, 0.6),
		scale = 3.0,
		sweep_speed = 0.7,
		sweep_range = 220.0,
		pause = [1.1, 1.7],
		rage_at = 0.5,
		rage_speedup = 1.4,
		max_minions = 4,
		attacks =
		[
			{kind = "spread", shots = [-40.0, -20.0, 0.0, 20.0, 40.0], aim = false, speed = 290.0},
			{kind = "burst", count = 5, interval = 0.2, speed = 400.0},
			{kind = "summon", type = "diver", count = 2},
			{
				kind = "spiral",
				count = 14,
				interval = 0.09,
				from = -65.0,
				step = 10.0,
				speed = 270.0
			},
		],
	},
	"overlord":
	{
		name = "THE OVERLORD",
		hp = 55,
		hp_growth = 1.5,
		points = 30,
		drops = 3,
		tint = Color(0.55, 0.45, 1),
		rage_tint = Color(0.95, 0.3, 1),
		scale = 3.4,
		sweep_speed = 0.9,
		sweep_range = 200.0,
		pause = [1.0, 1.5],
		rage_at = 0.5,
		rage_speedup = 1.35,
		max_minions = 3,
		attacks =
		[
			{
				kind = "beam",
				warn = 1.3,
				time = 0.7,
				width = 25.0,
				track = 220.0,
				color = Color(1, 0.3, 0.9),
				pods = OVERLORD_PODS,
			},
			{
				kind = "spread",
				shots = [-30.0, -18.0, -6.0, 6.0, 18.0, 30.0],
				aim = true,
				speed = 330.0
			},
			{
				kind = "charge",
				windup = 1.3,
				lock = 0.55,
				track = 260.0,
				speed = 620.0,
				reach = 150.0
			},
			{kind = "summon", type = "gunner", count = 2},
			{
				kind = "beam",
				warn = 1.1,
				time = 0.7,
				width = 28.0,
				track = 260.0,
				color = Color(1, 0.3, 0.9),
				pods = OVERLORD_PODS,
			},
			{kind = "spiral", count = 18, interval = 0.07, from = 80.0, step = -9.0, speed = 280.0},
		],
	},
	"pipe_king":
	{
		name = "THE PIPE KING",
		hp = 70,
		hp_growth = 1.5,
		points = 40,
		drops = 3,
		tint = Color(0.45, 0.85, 0.3),
		rage_tint = Color(0.9, 1, 0.2),
		scale = 3.8,
		sweep_speed = 0.6,
		sweep_range = 240.0,
		pause = [1.2, 1.8],
		rage_at = 0.5,
		rage_speedup = 1.3,
		max_minions = 4,
		attacks =
		[
			{kind = "pipes", count = 3, interval = 1.1, gap = 230.0, fade = 0.7, back = 120.0},
			{kind = "spread", shots = [-30.0, -15.0, 0.0, 15.0, 30.0], aim = true, speed = 310.0},
			{kind = "crusher", warn = 1.4, time = 0.7, gap = 220.0},
			{kind = "wall", count = 2, interval = 1.0, gap = 210.0, spacing = 42.0, speed = 250.0},
			{kind = "summon", type = "diver", count = 3},
			{kind = "pipes", count = 4, interval = 0.85, gap = 220.0, fade = 0.6, back = 120.0},
			{kind = "burst", count = 6, interval = 0.18, speed = 410.0},
			{kind = "crusher", warn = 2.2, time = 0.7, gap = 210.0},
			{
				kind = "charge",
				windup = 1.3,
				lock = 0.55,
				track = 240.0,
				speed = 600.0,
				reach = 180.0
			},
		],
	},
}
# Per lap through BOSS_POOL (multiplied once per lap): bosses fire faster bullets, wait
# less between attacks, sweep faster and are worth more points.
const BOSS_LOOP = {bullet_speed = 1.12, pause = 0.88, sweep_speed = 1.1, points = 1.5}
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
#   last_life_mult   optional: chance x this while the bird has 1 life left
#   name             what the player sees: floats up when collected, and labels the effect's
#                    timer in the HUD (keep the key matching the art file, not this)
#   letter / color   look of the placeholder diamond (drawn art: "<name>.png")
const PICKUPS = {
	"triple":
	{
		type = "weapon",
		weapon = "triple",
		duration = 12.0,
		chance = 0.04,
		name = "TRIPLE SHOT",
		letter = "3",
		color = Color(1, 0.55, 0.2),
	},
	"big":
	{
		type = "weapon",
		weapon = "big",
		duration = 12.0,
		chance = 0.04,
		name = "BIG GUN",
		letter = "B",
		color = Color(1, 0.3, 0.55),
	},
	"flowy":
	{
		type = "weapon",
		weapon = "flowy",
		duration = 12.0,
		chance = 0.04,
		name = "WAVE BEAM",
		letter = "~",
		color = Color(0.3, 0.95, 1),
	},
	"rapid_fire":
	{
		type = "rapid_fire",
		factor = 0.75,
		chance = 0.04,
		name = "FIRE RATE UP",
		letter = "R",
		color = Color(1, 0.85, 0.2),
	},
	"extra_life":
	{
		type = "extra_life",
		chance = 0.02,
		last_life_mult = 1.5,  # chance x this while the bird is on its last life
		name = "+1 LIFE",
		letter = "+",
		color = Color(1, 0.45, 0.6),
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
		name = "SHIELD",
		letter = "S",
		color = Color(0.45, 0.8, 1),
	},
	"reflector":
	# Breakout paddle in front of the bird. Enemy bullets bounce back, angled by where they hit,
	{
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
		name = "PADDLE",
		letter = "P",
		color = Color(0.9, 0.9, 1),
	},
	"invincible":
	{
		type = "invincible",
		duration = 6.0,
		chance = 0.02,
		name = "INVINCIBLE",
		letter = "*",
		color = Color(1, 0.9, 0.4),
	},
}
const PICKUP_SPAWN_DELAY: float = 7.0
const PICKUP_SPEED: float = 180.0

# --- Sprites ----------------------------------------------------------------
# Drawn art is found by file name in ART_DIR; a missing file keeps the placeholder.
# Draw at art size (the bird is 17x12); it is shown ART_SCALE x bigger, whatever the node's scale.
#   enemies   <ENEMY_TYPES name>.png    facing left (grunt.png, tank.png, ...)
#   bosses    <BOSSES name>.png         facing left (mothership.png, ...)
#   pickups   <PICKUPS name>.png        (shield.png, extra_life.png, ...)
#   bullets   bullet_<WEAPONS name>.png, bullet_enemy.png   pointing right
const ART_DIR: String = "res://assets/drawn_assets/"
const ART_SCALE: float = 3.0

# --- Audio ------------------------------------------------------------------
# Put files anywhere under res:// (e.g. assets/sfx/flap.wav) and set the path.
# Empty paths stay silent, so you can fill these in one at a time.
# SFX: an array of paths picks a random variant each play.

const SFX = {
	"flap":
	[
		"res://assets/Sound assets/SFX/sfxBird flap1.wav",
		"res://assets/Sound assets/SFX/sfxBird flap2.wav"
	],
	"score": "",  # passing a pipe
	"shoot": "res://assets/Sound assets/SFX/sfxLASER.wav",
	"enemy_shoot": "res://assets/Sound assets/SFX/sfxLASER.wav",
	"enemy_hit": "res://assets/Sound assets/SFX/sfxHit.wav",
	"enemy_die": "res://assets/Sound assets/SFX/sfxHit.wav",
	"pipe_hit": "res://assets/Sound assets/SFX/sfxHit.wav",
	"pipe_break": "",
	"pickup": "res://assets/Sound assets/SFX/sfxCoin.wav",
	"shield_hit": "",
	"shield_break": "",
	"reflect": "",
	"powerup_end": "",
	"hurt": "res://assets/Sound assets/SFX/sfxBird get hit.wav",
	"death": "",
	"wave": "",
	"enemy_dive": "",
	"beam_warn": "",
	"beam": "",
	"blip": "",  # dialogue typing
	"game_over": "",
}
# Music loops. Played by game state. [intro, loop] plays the intro once, then loops.
# Classic is silent. The first shooter run plays "shooter_intro"; its first wave starts on
# the drop (intro -> loop). Every later run (retries too) uses "shooter" and starts at once.
const MUSIC = {
	"title": "res://assets/Sound assets/Menu BGM.wav",
	"classic": "",
	"shooter_intro":
	[
		"res://assets/Sound assets/Main BGM-First_transition.wav",
		"res://assets/Sound assets/Main BGM Loop.wav"
	],
	"dialogue": "",
	"shooter": "res://assets/Sound assets/Main BGM Loop.wav",
	"game_over": "",
}
const MUSIC_VOLUME_DB: float = -6.0
const SFX_VOLUME_DB: float = 0.0
const MUSIC_FADE: float = 0.6  # seconds to fade between tracks
const SFX_PITCH_JITTER: float = 0.05  # random pitch variation per sound
