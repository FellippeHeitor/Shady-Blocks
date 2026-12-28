#!/bin/sh
# Packs the game as a QBJS project, web/shades-web.zip, to play on qbjs.org:
# https://qbjs.org/?mode=auto&src=<address of the zip>
# main.bas is the whole source with the two scripts in front, since qbjs.org has its own
# page. The three long songs are not in the zip: qbjs-org.js plays them from GitHub.
set -e
cd "$(dirname "$0")/.."
OUT="$PWD/${1:-web/shades-web.zip}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/assets" "$(dirname "$OUT")"
{ echo '$IF JAVASCRIPT THEN'; cat web/qbjs-org.js web/platform.js; echo 'await Platform.start();'; echo '$END IF'; node web/build.js --source; } > "$WORK/main.bas"
cp -R assets/fonts "$WORK/assets/"
for FILE in assets/*.ogg; do
    case "$FILE" in *Water_Prelude*|*Crowd_Hammer*|*Upbeat_Forever*) ;; *) cp "$FILE" "$WORK/assets/" ;; esac
done
cp LICENSE credits.txt "$WORK/"
rm -f "$OUT"
(cd "$WORK" && zip -qrX "$OUT" main.bas LICENSE credits.txt assets)
echo "Built $OUT ($(($(wc -c < "$OUT") / 1024)) KB)"
