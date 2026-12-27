#!/bin/zsh
# usage: run_fx.sh <driver> <effects...>
G=~/Games/tools/godot/Godot.app/Contents/MacOS/Godot; d=$1; shift
L=/private/tmp/claude-501/s/204728460007/scratchpad/fx_${d}_${(j:_:)@}.log
"$G" --path ~/Games/OctoberHunters --rendering-driver $d res://dev/gpu_test.tscn -- $@ > $L 2>&1 & p=$!
for i in {1..45}; do kill -0 $p 2>/dev/null || break; sleep 1; done
kill $p 2>/dev/null && echo "TIMEOUT"
echo "[$d ${*:-base}] pipeline errors: $(grep -c 'pipelines (VkResult\|ERROR' $L) | $(grep -E '^size' $L)"
