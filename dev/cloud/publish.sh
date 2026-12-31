#!/bin/bash
# On the build machine: puts what was built where the players get it. Arguments: windows|android, full|update|whole
set -euo pipefail
whole() {   # the phones fetch this APK from inside the game. dev/cloud/need.txt: from which number of this version on the APK itself is new enough
  local f=$(ls out/*.apk); [ "$2" = fresh ] || gh release download updates -R $R -p update-android.json --clobber
  python3 dev/cloud/chain.py whole update-android.json $V $N $f https://github.com/$R/releases/download/v$1/${f##*/} $(awk -v v=$V '$1==v{print $2;f=1} END{if(!f)print 0}' dev/cloud/need.txt)
}
 V=$(cat VERSION); R=$GITHUB_REPOSITORY; N=$(python3 -c 'import json;print(json.load(open("data/build.json"))["n"])'); F=update-$1-$V-$N.pck
gh release view updates -R $R >/dev/null 2>&1 || gh release create updates -R $R --prerelease --latest=false --title "Small updates" --notes "The game fetches these by itself." || sleep 5
if [ "$2" = update ]; then
  test -s out/update.pck; mv out/update.pck out/$F; ls -la out
  gh release download updates -R $R -p "update-$1.json" --clobber; P=$(python3 -c 'import json;print(json.load(open("data/build.json")).get("parts",1))'); L=()   # a big one comes in parts, with a number for each
  if [ $P -gt 1 ]; then for ((i=N-P+1; i<=N; i++)); do L+=(out/update-$1-$V-$i.pck.part); done; python3 dev/cloud/split_pack.py out/$F "${L[@]}"; rm out/$F; for f in "${L[@]}"; do mv $f ${f%.part}; done; fi
  for ((i=N-P+1; i<=N; i++)); do F=update-$1-$V-$i.pck; test $(stat -c %s out/$F) -lt 400000000   # as big as the game: something is wrong with the comparison
    python3 dev/cloud/chain.py add update-$1.json $V $i out/$F $F; done
  gh release upload updates out/*.pck -R $R --clobber
elif [ "$2" = whole ]; then T=$V.$N; [ ! -f NAME ] || T=$(cat NAME);   # for new players: the last update is already inside. The old whole version stays: updates are still compared with it
  gh release view v$T -R $R >/dev/null 2>&1 || gh release create v$T -R $R --target $GITHUB_SHA --latest --title "October Hunters $T" --notes "Windows: ZIP. Android: APK." || sleep 5
  gh release upload v$T out/*.zip -R $R --clobber 2>/dev/null || gh release upload v$T out/*.apk -R $R --clobber
  if [ $1 = android ]; then whole $T old; gh release upload updates update-$1.json -R $R --clobber; cat update-$1.json; fi
  ls -la out; exit 0
else
  gh release view v$V -R $R >/dev/null 2>&1 || gh release create v$V -R $R --target $GITHUB_SHA --latest --title "October Hunters $V" --notes "Windows: ZIP. Android: APK." || sleep 5
  gh release upload v$V out/* -R $R --clobber
  printf '{"base":"%s","n":0,"packs":[]}' $V > update-$1.json; [ $1 != android ] || whole $V fresh
fi
[ ! -s $RUNNER_TEMP/cars_now.txt ] || { cp $RUNNER_TEMP/cars_now.txt cars-$1-$V-$N.txt; gh release upload files cars-$1-$V-$N.txt -R $R --clobber; }   # which cars are in it, for the next update
gh release upload updates update-$1.json -R $R --clobber   # last: from now on the games out there see it
cat update-$1.json; ls -la out
