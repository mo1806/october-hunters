#!/bin/bash
# On the build machine: puts what was built where the players get it. Arguments: windows|android, full|update
set -euo pipefail; V=$(cat VERSION); R=$GITHUB_REPOSITORY; N=$(python3 -c 'import json;print(json.load(open("data/build.json"))["n"])'); F=update-$1-$V-$N.pck
gh release view updates -R $R >/dev/null 2>&1 || gh release create updates -R $R --prerelease --latest=false --title "Small updates" --notes "The game fetches these by itself." || sleep 5
if [ "$2" = update ]; then
  test -s out/update.pck; mv out/update.pck out/$F; S=$(stat -c %s out/$F)
  test $S -lt 400000000   # as big as the game: something is wrong with the comparison
  gh release upload updates out/$F -R $R --clobber
  printf '{"base":"%s","n":%s,"file":"%s","size":%s,"sha256":"%s"}' $V $N $F $S $(sha256sum out/$F | cut -d' ' -f1) > update-$1.json
elif [ "$2" = whole ]; then   # for new players: the last update is already inside. The old whole version stays: updates are still compared with it
  gh release view v$V.$N -R $R >/dev/null 2>&1 || gh release create v$V.$N -R $R --target $GITHUB_SHA --latest --title "October Hunters $V.$N" --notes "Windows: ZIP. Android: APK." || sleep 5
  gh release upload v$V.$N out/*.zip -R $R --clobber 2>/dev/null || gh release upload v$V.$N out/*.apk -R $R --clobber
  ls -la out; exit 0
else
  gh release view v$V -R $R >/dev/null 2>&1 || gh release create v$V -R $R --target $GITHUB_SHA --latest --title "October Hunters $V" --notes "Windows: ZIP. Android: APK." || sleep 5
  gh release upload v$V out/* -R $R --clobber
  printf '{"base":"%s","n":0}' $V > update-$1.json
fi
gh release upload updates update-$1.json -R $R --clobber   # last: from now on the games out there see it
cat update-$1.json; ls -la out
