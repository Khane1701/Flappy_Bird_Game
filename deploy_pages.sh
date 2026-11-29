#!/usr/bin/env bash
# Exports the web build and publishes it to GitHub Pages:
#   https://tonasthesecond.github.io/literally-just-flappy-bird/
# The Pages repo holds only the exported files (one commit, force-pushed), never the source.
#   ./deploy_pages.sh
set -euo pipefail
cd "$(dirname "$0")"

REPO="tonasthesecond/literally-just-flappy-bird"
WEB="build/web"
STAGE="build/pages"

echo "Exporting web build..."
rm -rf "$WEB" && mkdir -p "$WEB"
godot --headless --export-release "Web" "$WEB/index.html" >/dev/null 2>&1 || true
[[ -f "$WEB/index.html" && -f "$WEB/index.pck" ]] || { echo "Web export failed (run it by hand to see errors)"; exit 1; }

rm -rf "$STAGE" && cp -r "$WEB" "$STAGE"
touch "$STAGE/.nojekyll"   # serve files as-is

if ! gh repo view "$REPO" >/dev/null 2>&1; then
	echo "Creating $REPO..."
	gh repo create "$REPO" --public --description "Literally Just Flappy Bird (web build)" >/dev/null
fi

echo "Pushing..."
(
	cd "$STAGE"
	git init -q -b main
	git add -A
	git -c user.name="$(git -C ../.. config user.name)" -c user.email="$(git -C ../.. config user.email)" \
		commit -qm "Web build $(date -u +%Y-%m-%dT%H:%MZ)"
	git push -qf "https://github.com/$REPO.git" main
)

if ! gh api "repos/$REPO/pages" >/dev/null 2>&1; then
	echo "Enabling Pages..."
	gh api -X POST "repos/$REPO/pages" -f "source[branch]=main" -f "source[path]=/" >/dev/null
fi

echo "Done: https://${REPO%%/*}.github.io/${REPO#*/}/  (takes a minute or two to update)"
