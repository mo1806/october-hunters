#!/bin/bash
# On the build machine: the Windows game in a zip.
set -euo pipefail; W=$RUNNER_TEMP; N=OctoberHunters-Windows-$V; O=$W/$N; mkdir -p $O out
godot --headless --path . --import 2>&1 | grep -E "ERROR|SCRIPT" | sort | uniq -c | head -20 || true
python3 dev/cloud/check_pack.py programs $W/godot.txt
if [ "$KIND" = update ]; then   # only the files that are not the same as in the last whole game
  gh release download v$V -R $GITHUB_REPOSITORY -p "$N.zip" -D $W; unzip -q -j $W/$N.zip '*/OctoberHunters.pck' -d $W/base; rm $W/$N.zip
  godot --headless --path . --export-patch Windows out/update.pck --patches $W/base/OctoberHunters.pck 2>&1 | grep -E "ERROR|rror:" | sort | uniq -c | head -20 || true
  python3 dev/cloud/check_pack.py update out/update.pck; ls -la out; exit 0
fi
godot --headless --path . --export-release Windows $O/OctoberHunters.exe 2>&1 | grep -E "ERROR|rror:" | sort | uniq -c | head -20 || true
cp -r $W/kit/win/. $O/; cp dev/cloud/READ-ME-ARABIC.txt $O/; printf '@echo off\r\nstart "" "%%~dp0plain\\OctoberHunters.exe" --main-pack "%%~dp0OctoberHunters.pck"\r\n' > $O/Plain-Start.bat
ls -la $O; python3 dev/cloud/check_pack.py whole $O/OctoberHunters.pck; test $(stat -c %s $O/OctoberHunters.pck) -gt 300000000   # a pack that lost its cars is small
(cd $W; zip -q -r $GITHUB_WORKSPACE/out/$N.zip $N)
