#!/bin/sh
# Packs the tutorial as a QBJS project, web/shadyblocks-tutorial-web.zip, to open on qbjs.org:
# https://qbjs.org/?mode=auto&src=<address of the zip>
# The songs are not in the zip: they are played from GitHub, as in qbjs-org.js.
set -e
cd "$(dirname "$0")/.."
OUT="$PWD/${1:-web/shadyblocks-tutorial-web.zip}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/assets" "$(dirname "$OUT")"
{
    echo '$IF JAVASCRIPT THEN'
    grep 'const SONGS = ' web/qbjs-org.js
    echo 'if (!window.tutorialSongs) {'
    echo '    const open = window.tutorialSongs = QB.func__SndOpen;'
    echo '    QB.func__SndOpen = name => open.call(QB, /\/music\//.test(name) ? SONGS + name : name);'
    echo '}'
    echo '$END IF'
    node web/build.js --source shadyblocksTutorial.bas
} > "$WORK/main.bas"
cp -R assets/fonts assets/sounds "$WORK/assets/"
cp LICENSE credits.txt "$WORK/"
rm -f "$OUT"
(cd "$WORK" && zip -qrX "$OUT" main.bas LICENSE credits.txt assets)
echo "Built $OUT ($(($(wc -c < "$OUT") / 1024)) KB)"
