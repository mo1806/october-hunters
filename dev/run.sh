#!/bin/zsh
# run.sh <seconds> <godot args>: runs the game with a time limit; stops at the first script error.
t=$1; shift; L=$(mktemp); D=${0:A:h}
$D/godot_nvk.sh "$@" > $L 2>&1 & p=$!
for i in $(seq 1 $((t*2))); do kill -0 $p 2>/dev/null || break; grep -q "SCRIPT ERROR" $L && sleep 0.5 && break; sleep 0.5; done
kill $p 2>/dev/null && echo "STOPPED"
grep -vE "RIDs? |rendering_device.cpp|ObjectDB|object.cpp|resources still|resource.cpp|shader_rd|never freed|PagedAlloc|paged_alloc|Leaked inst|utilities.cpp|backtrace|^ +\[|p_size <= 0|_shaped_text|^nvrm|^nvk|^Godot|^Vulkan|^$|^WARNING: .*nvk" $L | cut -c1-260 | uniq -c | sed 's/^ *1 //' | head -${LINES_MAX:-60}; rm -f $L
