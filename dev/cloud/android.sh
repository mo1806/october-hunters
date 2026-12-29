#!/bin/bash
# On the build machine: turns the checkout into the light phone copy and makes the APK.
set -euo pipefail; W=$RUNNER_TEMP; B=$(cat VERSION)   # B: the last whole version; V: the same, or with the number of the update (0.5.2) when KIND is whole
sed -i 's/import_etc2_astc=false/import_etc2_astc=true/' project.godot
sed -i 's/process\/size_limit=0/process\/size_limit=1024/' assets/tex/*.import
sed -i -e 's/compress.mode=2/compress\/mode=0/' -e 's/size_limit=0/size_limit=2048/' assets/sky/*.import
sed -i 's/process\/size_limit=0/process\/size_limit=512/' assets/tex/s/*.import; rm -rf assets/tex/m   # the smaller ones are for phones of 3 GB
rm -rf assets/light/*_mid.scn assets/cars/CarConcept* world/stretch.tscn tools; find dev -type f ! -name 'phone_cars.*' ! -path 'dev/cloud/*' -delete
godot --headless --path . --import 2>&1 | grep -E "ERROR|SCRIPT" | sort | uniq -c | head -20 || true
python3 dev/cloud/cars_base.py write $W/cars_now.txt
if [ "$KIND" != full ]; then
  N=$(python3 -c 'import json;print(json.load(open("data/build.json"))["n"])'); [ "$KIND" = whole ] || N=$((N - 1)); . dev/cloud/prev.sh; prev android $N; echo "compared with: whole $B, updates: ${PREV:-none}"
  gh release download files -R $GITHUB_REPOSITORY -p "base-android-$B.pck" -p "cars-android-$B-$LAST.txt" -D $W; OLD="$W/base-android-$B.pck ${PREV//,/ }"
  python3 dev/cloud/cars_base.py take $W/cars-android-$B-$LAST.txt $OLD
fi
godot --headless --path . res://dev/phone_cars.tscn 2>&1 | grep -E "ERROR|SCRIPT" | sort | uniq -c | head -20 || true
if [ "$KIND" != full ]; then python3 dev/cloud/cars_base.py back - $OLD; fi
python3 dev/cloud/check_pack.py programs $W/godot.txt; rm -rf dev/phone_cars.*; mkdir -p ~/.config/godot out
printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\nexport/android/java_sdk_path = "%s"\nexport/android/android_sdk_path = "%s"\n' "$JAVA_HOME_17_X64" "$ANDROID_HOME" > ~/.config/godot/editor_settings-4.8.tres
if [ "$KIND" = update ]; then
  godot --headless --path . --export-patch Android out/update.pck --patches $W/base-android-$B.pck${PREV:+,$PREV} 2>&1 | grep -E "ERROR|rror:" | sort | uniq -c | head -20 || true
  python3 dev/cloud/check_pack.py update out/update.pck; ls -la out; exit 0
fi
if [ "$KIND" = full ]; then
godot --headless --path . --export-pack Android $W/base-android-$B.pck 2>&1 | grep -E "ERROR|rror:" | sort | uniq -c | head -20 || true   # what later small updates are compared with
python3 dev/cloud/check_pack.py whole $W/base-android-$B.pck
gh release upload files $W/base-android-$B.pck -R $GITHUB_REPOSITORY --clobber
fi
sed -i "s/version\/name=\"[^\"]*\"/version\/name=\"$V\"/" export_presets.cfg
godot --headless --path . --export-release Android out/OctoberHunters-Android-$V.apk 2>&1 | tee $W/apk.log | grep -E "ERROR|rror:" | sort | uniq -c | head -20 || true
python3 dev/cloud/check_pack.py whole out/OctoberHunters-Android-$V.apk
A=$(ls -d $ANDROID_HOME/build-tools/* | sort -V | tail -1); $A/apksigner verify --print-certs out/*.apk | head -3; $A/aapt2 dump badging out/*.apk | grep -E "^package|native-code|sdkVersion"
unzip -l out/*.apk | grep -cE "assets/.*\.(scn|gdc)"
