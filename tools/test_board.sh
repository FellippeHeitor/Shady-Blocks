#!/bin/sh
# Compiles and runs the tests for the rules of the game (tools/test_board.bas).
# Usage: tools/test_board.sh [path/to/qb64pe]
set -e
cd "$(dirname "$0")/.."
ROOT="$PWD"
QB64="$(command -v "${1:-qb64pe}")"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

(cd "$(dirname "$QB64")" && "$QB64" -q -x "$ROOT/tools/test_board.bas" -o "$WORK/test") > "$WORK/build.log" 2>&1 || { cat "$WORK/build.log"; exit 1; }
"$WORK/test"
