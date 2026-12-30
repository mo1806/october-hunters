#!/bin/bash
# On the build machine: the engine, the big files and the settings the exports need.
set -euo pipefail; W=$RUNNER_TEMP; Z=Godot_v4.8-stable_linux.x86_64.zip
curl -fsSL --retry 4 -o $W/$Z https://github.com/godotengine/godot/releases/download/4.8-stable/$Z
echo "3b56f9fe8f0ea24c9af9ed820d6f7897664aef4aa0fba5fa8cfc2ed6022782bba1a7a1ca69b940e680b0e942b3e154c651db1609c9eb9c96f31f2fad8352193b  $W/$Z" | sha512sum -c
unzip -q -o $W/$Z -d $W/godot; mv $W/godot/Godot_v4.8-stable_linux.x86_64 $W/godot/godot; mkdir -p $W/kit
while read -r p; do gh release download files -R $GITHUB_REPOSITORY -p "$p" -D $W --clobber; case $p in engine*) tar -xzf $W/$p -C $W/kit;; *) tar -xzf $W/$p;; esac; rm $W/$p; done < dev/cloud/packs.txt
rm -f assets/cars/nexia.* assets/cars/elantrahd.* assets/cars/gentra.*   # not in the game any more
python3 - "$W" <<'P'
import re,sys
W=sys.argv[1]; s=open("export_presets.cfg").read()
s=re.sub(r'custom_template/release="[^"]*\.exe"',f'custom_template/release="{W}/kit/engine.exe"',s); s=re.sub(r'custom_template/release="[^"]*\.apk"',f'custom_template/release="{W}/kit/android_release.apk"',s)
s=re.sub(r'custom_template/debug="[^"]*"','custom_template/debug=""',s); s=re.sub(r'keystore/release="[^"]*"',f'keystore/release="{W}/october.keystore"',s)
v=open("VERSION").read().strip(); s=re.sub(r'version/name="[^"]*"',f'version/name="{v}"',s); s=re.sub(r'version/code=\d+',f'version/code={int(float(v)*100)}',s); open("export_presets.cfg","w").write(s)
P
echo "$W/godot" >> $GITHUB_PATH
