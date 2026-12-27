#!/bin/zsh
# fast.sh <seconds> <args>: runs the exported game with the release engine (much quicker scripts). Export first with dev/export.sh
t=$1; shift; L=$(mktemp); R=${0:A:h:h}
export DYLD_LIBRARY_PATH=/Library/GPUBundles/nvmtl VK_ICD_FILENAMES=/Library/GPUBundles/nvmtl/nvk_icd.json VK_DRIVER_FILES=/Library/GPUBundles/nvmtl/nvk_icd.json
"$R/build/mac/October Hunters.app/Contents/MacOS/game" --rendering-driver vulkan "$@" > $L 2>&1 & p=$!
for i in $(seq 1 $((t*2))); do kill -0 $p 2>/dev/null || break; sleep 0.5; done
kill $p 2>/dev/null && echo "STOPPED"; grep -vE "RIDs? |ObjectDB|^nv|^Godot|^Vulkan|^$|^ +at:|p_size|_shaped" $L | cut -c1-260 | uniq -c | sed 's/^ *1 //' | head -50; rm -f $L
