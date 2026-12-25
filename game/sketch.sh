#!/bin/sh
# Draws parts of the display into builds/sketch without opening the game: sh game/sketch.sh
cd "$(dirname "$0")" || exit 1
GODOT="${GODOT:-$HOME/Downloads/Godot_v4.8-stable_win64_console.exe}"
mkdir -p ../builds/sketch
"$GODOT" --headless --audio-driver Dummy --path . -s tests/sketch.gd -- ../builds/sketch && python ../tools/sketch.py ../builds/sketch
