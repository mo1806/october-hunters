#!/bin/zsh
# many.sh <seconds> <scene> <parts> args…: one headless check cut into parts that run at the same time (the scene understands "part/of").
t=$1; S=$2; n=$3; shift 3; D=$(mktemp -d); H=${0:A:h}
for i in $(seq 0 $((n-1))); do $H/gd.sh $t $D/$i.log --headless --fixed-fps 60 res://dev/$S.tscn -- $i/$n "$@" > $D/$i.err & done; wait
cat $D/*.err; grep -ahE "^(SP|ST|FL|BAD|DONE|TU) ?" $D/*.log; rm -rf $D
