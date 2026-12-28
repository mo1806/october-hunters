#!/bin/zsh
set -e
cd "${0:A:h:h:h}"
export OUT="$PWD/../OctoberHunters-VisualShots/$1"
mkdir -p "$OUT"
export RENDER="${2:-0}"
resolution=1280x720
if [[ "$RENDER" = 1 ]]; then resolution=1920x1080; fi
exec dev/godot_nvk.sh --windowed --resolution "$resolution" --audio-driver Dummy --disable-vsync --fixed-fps 60 res://visual/film/render.tscn -- --lab --server ws://127.0.0.1:18789 >"$OUT/log.txt" 2>&1
