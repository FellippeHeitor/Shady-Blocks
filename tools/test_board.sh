#!/bin/sh
# Runs the rules tests (tools/test_board.bas) against the routines in shades.bas.
# Usage: tools/test_board.sh [path/to/qb64pe] [path/to/shades.bas]
set -e
cd "$(dirname "$0")/.."
ROOT="$PWD"
QB64="${1:-qb64pe}"
SOURCE="${2:-shades.bas}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

python3 - "$SOURCE" tools/test_board.bas "$WORK/test.bas" <<'PY'
import re, sys
game, test, out = (open(p).read() for p in sys.argv[1:3]), None, sys.argv[3]
game, test = game
start = game.index("CONST False")
decl = game[start:game.index("'Screen initialization")]
data = game[game.index("\nGreens:"):game.index("'SUBs and FUNCTIONs")]
subs = game[game.index("SUB GenerateNewBlock"):]
subs = re.sub(r"(SUB UpdateScreen\n).*?(END SUB)", r"\1\2", subs, flags=re.S)
subs = subs.replace("INKEY$", "TestKey$").replace("_MOUSEINPUT", "0")
subs = re.sub(r"_MOUSE(X|Y|BUTTON\(1\))", "0", subs)
subs = re.sub(r"_(LIMIT|DELAY) [\w.]+", "", subs)
subs = re.sub(r"_ICON \w+|TIMER\(\w+\) (ON|OFF|FREE)", "_DEST _DEST", subs) # does nothing
subs = re.sub(r"ON ERROR GOTO \w+", "", subs)
decl = re.sub(r"^DIM (?!SHARED).*$", "", decl, flags=re.M)
for mark, text in (("DECLARATIONS", "OPTION _EXPLICIT\n" + decl), ("DATA", data), ("ROUTINES", subs)):
    test = test.replace("\n'@GAME " + mark + "\n", "\n" + text + "\n")
open(out, "w").write(test)
PY

QB64="$(command -v "$QB64")"
(cd "$(dirname "$QB64")" && "$QB64" -q -x "$WORK/test.bas" -o "$WORK/test") > "$WORK/build.log" 2>&1 || { cat "$WORK/build.log"; exit 1; }

# The groups don't depend on each other, so they run at the same time
PIDS=""
for GROUP in 1 2 3 4 5 6; do
    "$WORK/test" $GROUP > "$WORK/$GROUP.log" 2>&1 &
    PIDS="$PIDS $!"
done
STATUS=0
for PID in $PIDS; do wait "$PID" || STATUS=1; done
for GROUP in 1 2 3 4 5 6; do echo "Group $GROUP:"; cat "$WORK/$GROUP.log"; done
exit $STATUS
