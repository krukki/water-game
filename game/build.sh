#!/bin/sh
# Makes builds/WaterGame.exe: sh game/build.sh
# Needs windows_release_x86_64.exe from Godot's export templates in builds/templates.
cd "$(dirname "$0")" || exit 1
GODOT="${GODOT:-$HOME/Downloads/Godot_v4.8-stable_win64_console.exe}"
"$GODOT" --headless --path . --export-release Windows "$(cd .. && pwd -W 2>/dev/null || pwd)/builds/WaterGame.exe" 2>&1 | grep -E "ERROR|WARNING|error" 
ls -l ../builds/WaterGame.exe
