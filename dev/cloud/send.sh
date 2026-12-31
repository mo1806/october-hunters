#!/bin/zsh
# Sends the project to GitHub; starts the builds there only when told to. Usage: dev/cloud/send.sh owner/name [build|update]
# PARTS=2 before it: the update of the computers comes in two files (dev/cloud/split_pack.py), for more than 400 MB.
# build = a new whole game for the phones (first raise VERSION); update = a small file with what changed since the last whole game.
# Computers: as long as dev/cloud/windows.json is there they get a small update either way, counted from the whole version named in it ("base"),
# and new players a zip with everything in it. When the Windows engine or ui/boot.gd changes, take that file away: then they get a whole game too.
# The code goes with git. The big files (cars, pictures, engines) are not in git: they wait in a release called "files",
# in a few packs named after their content, so only a pack that changed is sent again.
set -e; R=${0:A:h:h:h}; cd $R
! git rev-list --objects HEAD | grep -q ^239f61bdf716f6f4f179416da5b7ec1565cc0e78 || { echo "this branch still carries the song we may not give away: send from release-07"; exit 1; }
 H=~/Games/tools/gh/gh; repo=$1; T=$(mktemp -d); L=dev/cloud/packs.txt; export COPYFILE_DISABLE=1
if [[ $2 == build || $2 == update ]]; then   # which version this is, for the game itself
	git diff --quiet HEAD || { echo "some changes are not committed, and only commits are sent:"; git diff --stat HEAD | tail -5; exit 1; }
	python3 - $2 <<'P'
import json,os,sys
v=open("VERSION").read().strip(); d=json.load(open("data/build.json"))
if v=="0.5": sys.exit("the games of 0.5 cannot read these updates: raise VERSION to 0.6 and build the whole game")
if sys.argv[1]=="build" and d["base"]==v: sys.exit("VERSION is still "+v+", which players already have: raise it first")
if sys.argv[1]=="update" and d["base"]!=v: sys.exit("VERSION and data/build.json do not agree: build the whole game first")
n=d["n"]+1 if sys.argv[1]=="update" else 0; json.dump({"base":v,"n":n},open("data/build.json","w"),separators=(",",":"))
W="dev/cloud/windows.json"
if os.path.exists(W): w=json.load(open(W)); p=int(os.environ.get("PARTS","1")); json.dump({"base":w["base"],"n":w["n"]+p,"name":v+(".%d"%n if n else ""),**({"parts":p} if p>1 else {})},open(W,"w"),separators=(",",":"))
P
	git diff --quiet -- data/build.json dev/cloud/windows.json || git -c user.name="October Hunters" -c user.email="dev@localhost" commit -qm "Version $(cat data/build.json)" -- data/build.json dev/cloud/windows.json
fi
$H repo view $repo --json visibility -q .visibility   # the owner opened it to everyone on 2026-12-28
$H release view files -R $repo >/dev/null 2>&1 || $H release create files -R $repo --title "Files for the builds" --notes "Cars, pictures and engines. Not for playing." >/dev/null
have=$($H release view files -R $repo --json assets -q '.assets[].name'); : > $T/list
pack() {   # name, folder the paths start from; paths come on stdin
	local n=$1 from=$2 f=$T/$1.lst; sort > $f; [[ -s $f ]] || return 0
	local h=$( (cd $from; tr '\n' '\0' < $f | xargs -0 shasum -a 256) | shasum -a 256 | cut -c1-12 ) p; p=$n-$h.tar.gz; echo $p >> $T/list
	if ! grep -qx $p <<< $have; then (cd $from; tar --no-xattrs -cf - -T $f | gzip -1 > $T/$p); echo "sending $p $(du -h $T/$p | cut -f1)"; local k; for k in 1 2 3 4; do $H release upload files $T/$p -R $repo --clobber && break; echo "the line broke, try $((k + 1))"; sleep 5; done; rm $T/$p; else echo "already there: $p"; fi
}
own() { git ls-files -o -i --exclude-standard assets | grep -vE '^assets/(cars/src/|models/|cars/CarConcept)|_disp|\.DS_Store|"' }
OLD=cars-cc7f717ded14.tar.gz   # the big pack of 2026-12-28 stays as it is; every car made or changed after it goes into the smaller second pack, which is unpacked over it
grep -qx $OLD <<< $have || { echo "the big car pack is gone from GitHub"; exit 1; }; echo $OLD >> $T/list
OLD2=cars2-7d5a54f4f29e.tar.gz   # the same for the pack of update 0.5.1 (2026-12-29): only cars made or changed after it are sent, in a third pack
touch -t 202612291345 $T/since2
grep -qx $OLD2 <<< $have || { echo "the second car pack is gone from GitHub"; exit 1; }; echo $OLD2 >> $T/list
own | grep '^assets/cars/' | grep -v elantrahd | while read -r f; do if [[ $f -nt $T/since2 ]]; then echo $f; fi; done | pack cars3 $R   # elantrahd: its licence is not clear, it never leaves this computer
own | grep '^assets/tex/' | pack pictures $R; own | grep -vE '^assets/(cars|tex)/' | pack rest $R || true
K=$T/kit; mkdir -p $K/win/plain; cp -c ~/Games/tools/src/eng/bin/godot.windows.template_release.x86_64.llvm.exe $K/engine.exe 2>/dev/null || cp ~/Games/tools/src/eng/bin/godot.windows.template_release.x86_64.llvm.exe $K/engine.exe
cp ~/Games/tools/dl/templates/templates/windows_release_x86_64.exe $K/win/plain/OctoberHunters.exe; cp ~/Games/tools/dl/streamline/* $K/win/; cp ~/Games/tools/dl/templates/templates/android_release.apk $K/
KIT=engines-78aa0f49e8bd.tar.gz   # the DLSS files and the ready-made engines, sent once; our own engine changes more often and is unpacked over it
if $H release view files -R $repo --json assets -q '.assets[].name' | grep -qx $KIT; then echo $KIT >> $T/list; echo engine.exe | pack engine $K; else (cd $K; find . -type f) | pack engines $K; fi
have=$($H release view files -R $repo --json assets -q '.assets[] | select(.state == "uploaded") | .name'); while read -r p; do grep -qx "$p" <<< $have || { echo "$p did not arrive: nothing is built, run this again"; exit 1; }; done < $T/list   # on 2026-12-30 a build started without a pack
if ! cmp -s $T/list $L; then cp $T/list $L; git add $L; git -c user.name="October Hunters" -c user.email="dev@localhost" commit -qm "Packs for the cloud builds" -- $L; fi
rm -rf $T; git -c http.postBuffer=209715200 -c credential.helper= -c credential.helper="!$H auth git-credential" push -q https://github.com/$repo.git HEAD:main; echo "code sent"
[[ $2 != build && $2 != update ]] || {
	go() { $H workflow run build.yml -R $repo --ref main -f for=$1 -f kind=$2; echo "$1 $2 started"; }
	go android ${2/build/full}
	if [[ -f dev/cloud/windows.json ]]; then go windows update; go windows whole; else go windows ${2/build/full}; fi
}
