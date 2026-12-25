#!/bin/sh
# Imports the project, then runs the tests: sh game/check.sh [filter] [expected]
cd "$(dirname "$0")" || exit 1
GODOT="${GODOT:-$HOME/Downloads/Godot_v4.8-stable_win64_console.exe}"
[ -n "$NO_IMPORT" ] || "$GODOT" --headless --audio-driver Dummy --path . --import 2>&1 | grep -E "SCRIPT ERROR|Parse Error" -A1 | awk '!seen[$0]++' | head -${LINES_MAX:-24}
# Other maps and depths have a log of their own, so that several can run at once.
LOG="../builds/tests-${1:-all}${FIRST_MAP:+-$FIRST_MAP}${DEPTH:+-$DEPTH}.log"
"$GODOT" --headless --audio-driver Dummy --path . -s tests/run.gd -- "${1:-}" "${2:-1}" > "$LOG" 2>&1
code=$?
grep -q "SCRIPT ERROR" "$LOG" && { echo "FAIL a script error happened"; code=1; }
grep -vE "^\s*$|^Godot Engine|GDScript backtrace|^ +\[" "$LOG" | awk '!seen[$0]++' | cut -c1-220 | head -${LINES_MAX:-24}
grep "tests, " "$LOG"
exit $code
