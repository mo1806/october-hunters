#!/bin/zsh
# shoot.sh <seconds> [camera names]: runs the look scene and copies small versions of the pictures.
S=/private/tmp/claude-501/s/204728460007/scratchpad
U="/Users/mohamedhany/Library/Application Support/Godot/app_userdata/October Hunters"
t=$1; shift
/Users/mohamedhany/Games/OctoberHunters/dev/godot_nvk.sh res://dev/shoot.tscn -- "$@" > $S/shoot.log 2>&1 &
p=$!
for i in $(seq 1 $t); do kill -0 $p 2>/dev/null || break; grep -q 'SCRIPT ERROR' $S/shoot.log && break; sleep 1; done
kill $p 2>/dev/null && echo "STOPPED after $t s"
grep -vE "^nvrm|^nvk|^Godot|^Vulkan" $S/shoot.log | cut -c1-220 | uniq -c | head -40
for n in "$@"; do sips -Z 1400 "$U/look_$n.png" --out $S/fx/look_$n.png > /dev/null; ls -la "$U/look_$n.png" | cut -c30-80; done
