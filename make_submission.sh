#!/usr/bin/env bash
# Builds the Break the Classic jam submission: web export, ZIP, and the email text.
#   ./make_submission.sh [hosted-link]
# Output goes to build/submission/ (gitignored). Edit the details below as needed.
set -euo pipefail
cd "$(dirname "$0")"

# ---- Details --------------------------------------------------------------
TEAM="No Funny Business"
TITLE="Literally Just Flappy Bird"
VERSION="v1"
MEMBERS=(
	"Lê Quang Khải"
	"Jonas Anansi (Đoàn Ngọc Khánh Quan)"
	"Dana Difilipantonio"
)
LINK="${1:-<HOSTED LINK HERE>}"   # e.g. the itch.io page, passed as the first argument

DESCRIPTION="It starts as a faithful, plain Flappy Bird: tap, flap, dodge pipes. \
But after your first death, the bird has had enough. It complains, breaks out of its \
own classic, and the game turns into a sideways Space Invaders shooter: you still have \
to flap to stay airborne while blasting waves of enemies, grabbing power-ups and \
fighting bosses. The classic doesn't just get a twist, the bird breaks it from the inside."

HOW_TO_PLAY="Survive the pipes in classic mode. Once the game changes, keep flapping to \
stay in the air: your gun fires automatically. Dodge bullets, enemies and pipes, collect \
power-ups, chain kills for a combo multiplier, and fill the Danger Meter to face a boss. \
Sign in on the title or game-over screen to post your score to the online leaderboard."

CONTROLS_DESKTOP="Flap: Space, W, Up arrow or left click. Shooting is automatic."
CONTROLS_MOBILE="Flap: tap anywhere on the screen. Shooting is automatic."

CREDITS=(
	"Lê Quang Khải: programming"
	"Jonas Anansi (Đoàn Ngọc Khánh Quan): programming and art"
	"Dana Difilipantonio: audio and sound effects"
	"Classic Flappy Bird sprites: Dong Nguyen (.GEARS)"
	"Made with Godot Engine 4.7"
)

# ---- Build ----------------------------------------------------------------
slug() { tr -cd '[:alnum:]' <<<"$1"; }   # "No Funny Business" -> NoFunnyBusiness
ZIP_NAME="$(slug "$TEAM")_$(slug "$TITLE")_${VERSION}.zip"
OUT="build/submission"
WEB="build/web"

echo "Exporting web build..."
rm -rf "$WEB" && mkdir -p "$WEB" "$OUT"
godot --headless --export-release "Web" "$WEB/index.html" >/dev/null 2>&1 || true
[[ -f "$WEB/index.html" && -f "$WEB/index.pck" ]] || { echo "Web export failed (run it by hand to see errors)"; exit 1; }

echo "Zipping $ZIP_NAME..."
rm -f "$OUT/$ZIP_NAME"
(cd "$WEB" && zip -qr9 "../../$OUT/$ZIP_NAME" .)   # contents at the top level, not in a folder
unzip -l "$OUT/$ZIP_NAME" | grep -q " index.html$" || { echo "index.html is not at the ZIP's top level"; exit 1; }

# Only the export's own files may be in the ZIP, and no dev files packed into index.pck.
EXTRA=$(unzip -Z1 "$OUT/$ZIP_NAME" | grep -vxE 'index\.(html|js|wasm|pck|png|icon\.png|apple-touch-icon\.png|audio\.worklet\.js|audio\.position\.worklet\.js)' || true)
[[ -z "$EXTRA" ]] || { echo "Unexpected files in the ZIP:"; echo "$EXTRA"; exit 1; }
LEAKED=$(strings -n 4 "$WEB/index.pck" | grep -oiE '[^ ]*(\.git|\.claude|CLAUDE\.md|AGENTS\.md|README\.md|\.aseprite|\.sh|server/|build/|\.dev\.vars)\b' | sort -u || true)
[[ -z "$LEAKED" ]] || { echo "Dev files packed into index.pck (add them to the Web preset's exclude filter):"; echo "$LEAKED"; exit 1; }

# ---- Email ----------------------------------------------------------------
bullets() { for x in "$@"; do echo "- $x"; done; }

cat >"$OUT/email.txt" <<EOF
Subject: Break the Classic submission - $TEAM - $TITLE

Hi,

Here is our submission for Break the Classic.

Team: $TEAM
Members:
$(bullets "${MEMBERS[@]}")

Game: $TITLE
$DESCRIPTION

How to play:
$HOW_TO_PLAY
- Desktop: $CONTROLS_DESKTOP
- Mobile: $CONTROLS_MOBILE

Play it here (desktop and mobile): $LINK

The game ZIP ($ZIP_NAME) is attached, with index.html at the top level.

Credits:
$(bullets "${CREDITS[@]}")

Thank you!
$TEAM
EOF

SIZE=$(du -m "$OUT/$ZIP_NAME" | cut -f1)
echo
echo "Done:"
echo "  $OUT/$ZIP_NAME  (${SIZE} MB)"
echo "  $OUT/email.txt"
(( SIZE >= 20 )) && echo "  ! ZIP is ${SIZE} MB: may be too big to attach; send a download link instead."
[[ "$LINK" == "<"* ]] && echo "  ! No hosted link yet: rerun with ./make_submission.sh https://your-page"
exit 0
