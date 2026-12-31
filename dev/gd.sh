#!/bin/zsh
# gd.sh <seconds> <log> args…: runs our engine, ends at once on a script error. ENGINE= another engine binary.
# The user's own game always goes first: nothing starts while it is open, and a check that is running stops itself when it is opened. Never close the game.
# BESIDE=1: the user has said that work may go on while they play (31 December 2026): then one light check at a time, at low priority.
playing() { [ -n "$BESIDE" ] && return 1; ps -axo comm= | grep -qE "MacOS/(game|October Hunters)$"; }
playing && { echo "USER IS PLAYING"; exit 3; }
[ -n "$BESIDE" ] && renice 15 $$ >/dev/null 2>&1
t=$1; L=$2; shift 2; ${0:A:h}/godot_nvk.sh "$@" </dev/null > $L 2>&1 & p=$!
for i in $(seq 1 $((t*2))); do kill -0 $p 2>/dev/null || break; playing && { kill $p 2>/dev/null; echo "USER IS PLAYING: check stopped"; exit 3; }; grep -qaE 'SCRIPT ERROR|Failed to load' $L && { sleep 0.3; break; }; sleep 0.5; done
kill $p 2>/dev/null && echo "STOPPED"
grep -a -A2 -E "SCRIPT ERROR" $L | head -14
