#!/bin/zsh
set -e
cd "${0:A:h:h}"
export OUT="$PWD/../OctoberHunters-VisualShots/$1"
mkdir -p "$OUT"
export OH_CHECK=1
exec dev/godot_nvk.sh --windowed --resolution 1600x900 --audio-driver Dummy --disable-vsync res://visual/pump_check.tscn -- --lab --server ws://127.0.0.1:18789 >"$OUT/log.txt" 2>&1
