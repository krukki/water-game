#!/bin/sh
# Imports the project, then runs the tests: sh game/check.sh [filter] [expected]
cd "$(dirname "$0")" || exit 1
GODOT="${GODOT:-$HOME/Downloads/Godot_v4.8-stable_win64_console.exe}"
"$GODOT" --headless --audio-driver Dummy --path . --import 2>&1 | grep -E "SCRIPT ERROR|Parse Error" -A1 | awk '!seen[$0]++' | head -${LINES_MAX:-24}
"$GODOT" --headless --audio-driver Dummy --path . -s tests/run.gd -- "${1:-}" "${2:-1}" > ../builds/tests.log 2>&1
code=$?
grep -q "SCRIPT ERROR" ../builds/tests.log && { echo "FAIL a script error happened"; code=1; }
grep -vE "^\s*$|^Godot Engine" ../builds/tests.log | awk '!seen[$0]++' | cut -c1-220 | tail -${LINES_MAX:-24}
exit $code
