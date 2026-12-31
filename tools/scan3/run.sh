#!/bin/zsh
# run.sh <car> <work folder> <python> <node> <meshoptimizer> : cut and finish one car, writes assets/cars/src/<car>.glb. JAC_WORK is the work folder
cd ${0:A:h}; export JAC_WORK=$2 PYTHONPATH=$PWD; W=$2/car; [ -e $W/a.npz ] || ln -s $2/w/a.npz $W/a.npz
[ "$6" = finish ] || { $3 prep.py $1 $W && $3 split.py $1 $W; } || exit 1
$3 finish.py $1 $W $2/w $4 $5 $W/$1.glb && cp $W/$1.glb ../../assets/cars/src/$1.glb
