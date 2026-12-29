#!/bin/zsh
# gd.sh <seconds> <log> args…: runs our engine, ends at once on a script error. ENGINE= another engine binary.
ps -axo comm= | grep -qE "MacOS/(game|October Hunters)$" && { echo "USER IS PLAYING"; exit 3; }
t=$1; L=$2; shift 2; ${0:A:h}/godot_nvk.sh "$@" </dev/null > $L 2>&1 & p=$!
for i in $(seq 1 $((t*2))); do kill -0 $p 2>/dev/null || break; grep -qaE 'SCRIPT ERROR|Failed to load' $L && { sleep 0.3; break; }; sleep 0.5; done
kill $p 2>/dev/null && echo "STOPPED"
grep -a -A2 -E "SCRIPT ERROR" $L | head -14
