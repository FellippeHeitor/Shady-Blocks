#!/bin/sh
# Packs the trial as a QBJS project, trial/shades-trial.zip, to play on qbjs.org:
# https://qbjs.org/?mode=auto&src=<address of the zip>
# main.bas is trial.bas with the two web/ scripts in front, since qbjs.org has its own page.
set -e
cd "$(dirname "$0")"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir "$WORK/assets"
{ echo '$IF JAVASCRIPT THEN'; cat web/qbjs-org.js web/platform.js; echo 'Platform.fitScreen();'; echo '$END IF'; cat trial.bas; } > "$WORK/main.bas"
cp ../assets/bg.png ../assets/drop1.ogg ../assets/quick.ogg "$WORK/assets/"
cp ../LICENSE ../credits.txt "$WORK/"
rm -f shades-trial.zip
OUT="$PWD/shades-trial.zip"
(cd "$WORK" && zip -qrX "$OUT" main.bas LICENSE credits.txt assets)
echo "Built trial/shades-trial.zip"
