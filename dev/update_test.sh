#!/bin/zsh
# Builds a trial version with two small updates and plays through them, with no window. dev/update_test.sh FOLDER [ws://test server]
# Changes VERSION, build.json and two scripts for a moment and puts them back: only in a working copy nobody else uses.
R=${0:A:h:h}; cd $R; T=$1; srv=${2:-ws://127.0.0.1:8799}; rm -rf $T/home $T/srv; mkdir -p $T/srv $T/keep $T/home; F=(VERSION data/build.json ui/notice.gd)
for f in $F; do cp $f $T/keep/${f:t}; done; back() { for f in $F; do cp $T/keep/${f:t} $f; done; rm -f data/trial.json }; trap back EXIT
ex() { dev/godot_nvk.sh --headless $@ </dev/null >/dev/null 2>&1 }
b() { printf '{"base":"0.6","n":%s}' $1 > data/build.json }
echo 0.6 > VERSION; b 0; ex --export-pack Windows $T/base.pck
b 1; echo '["تجربة واحد"]' > data/trial.json; ex --export-patch Windows $T/srv/u1.pck --patches $T/base.pck; python3 dev/cloud/chain.py add $T/srv/update-windows.json 0.6 1 $T/srv/u1.pck u1.pck; cp $T/srv/update-windows.json $T/one.json
b 2; sed -i '' 's/STAY := 7.0/STAY := 7.5/' ui/notice.gd; ex --export-patch Windows $T/srv/u2.pck --patches $T/base.pck,$T/srv/u1.pck; python3 dev/cloud/chain.py add $T/srv/update-windows.json 0.6 2 $T/srv/u2.pck u2.pck
back; trap - EXIT; ls -l $T/srv | awk '{print $5,$9}'; cp $T/srv/update-windows.json $T/two.json
(cd $T/srv; exec python3 -m http.server 8123 --bind 127.0.0.1 >/dev/null 2>&1) & H=$!; sleep 1
G=/Users/mohamedhany/Games/tools/src/godot-4.8-stable/bin/godot.macos.editor.x86_64; D="$T/home/Library/Application Support/Godot/app_userdata/October Hunters"
g() { (cd $T; HOME=$T/home perl -e "alarm 20; exec @ARGV" $G --headless --main-pack $T/base.pck -- --dev update_test --update-test --crash-test --updates=http://127.0.0.1:8123/ --server $srv --do $1 2>&1) | grep -E "^UPD|SCRIPT ERROR" }
s() { echo "== $1" }
s "version numbers"; g names
s "one update out"; cp $T/one.json $T/srv/update-windows.json; g get
s "it is in"; g good; s "second comes, only that one is fetched"; cp $T/two.json $T/srv/update-windows.json; g get; s "both in"; g good; g look
s "a cut file: back to the whole game, then all again"; truncate -s 1000 "$D/update/u1.pck"; g look
s "a changed file on the way is refused"; cp $T/srv/u2.pck $T/u2; printf x >> $T/srv/u2.pck; g get; cp $T/u2 $T/srv/u2.pck; g get
s "twice dead before the menu: updates go"; g names >/dev/null; g names > /dev/null; g look
s "crash"; HOME=$T/home $G --headless --main-pack $T/base.pck -- --dev update_test --crash-test --do hang > $T/hang.log 2>&1 & P=$!; for i in {1..20}; do grep -q READY $T/hang.log && break; sleep 0.5; done; kill -9 $P; wait $P 2>/dev/null
g died; g send; g died
kill $H
