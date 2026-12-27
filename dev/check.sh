#!/bin/zsh
# Parses the world scripts without opening a window.
for f in world/build.gd world/stretch.gd world/corridor.gd ${@}; do /Users/mohamedhany/Games/OctoberHunters/dev/godot_nvk.sh --headless --check-only --script res://$f 2>&1 | grep -A1 "SCRIPT ERROR"; done
