#!/bin/bash
# On the build machine: turns the checkout into the light phone copy and makes the APK.
set -euo pipefail; W=$RUNNER_TEMP
sed -i 's/import_etc2_astc=false/import_etc2_astc=true/' project.godot
sed -i 's/process\/size_limit=0/process\/size_limit=1024/' assets/tex/*.import
sed -i -e 's/compress.mode=2/compress\/mode=0/' -e 's/size_limit=0/size_limit=2048/' assets/sky/*.import
rm -rf assets/cars/CarConcept* world/stretch.tscn tools; find dev -type f ! -name 'phone_cars.*' ! -path 'dev/cloud/*' -delete
godot --headless --path . --import 2>&1 | grep -E "ERROR|SCRIPT" | sort | uniq -c | head -20 || true
if [ "$KIND" = update ]; then gh release download files -R $GITHUB_REPOSITORY -p "base-android-$V.pck" -D $W; python3 dev/cloud/cars_base.py take $W/base-android-$V.pck; fi
godot --headless --path . res://dev/phone_cars.tscn 2>&1 | grep -E "ERROR|SCRIPT" | sort | uniq -c | head -20 || true
if [ "$KIND" = update ]; then python3 dev/cloud/cars_base.py back $W/base-android-$V.pck; fi
rm -rf dev/phone_cars.*; mkdir -p ~/.config/godot out
printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\nexport/android/java_sdk_path = "%s"\nexport/android/android_sdk_path = "%s"\n' "$JAVA_HOME_17_X64" "$ANDROID_HOME" > ~/.config/godot/editor_settings-4.8.tres
if [ "$KIND" = update ]; then
  godot --headless --path . --export-patch Android out/update.pck --patches $W/base-android-$V.pck 2>&1 | grep -E "ERROR|rror:" | sort | uniq -c | head -20 || true
  ls -la out; exit 0
fi
godot --headless --path . --export-pack Android $W/base-android-$V.pck 2>&1 | grep -E "ERROR|rror:" | sort | uniq -c | head -20 || true   # what later small updates are compared with
gh release upload files $W/base-android-$V.pck -R $GITHUB_REPOSITORY --clobber
godot --headless --path . --export-release Android out/OctoberHunters-Android-$V.apk 2>&1 | tee $W/apk.log | grep -E "ERROR|rror:" | sort | uniq -c | head -20 || true
A=$(ls -d $ANDROID_HOME/build-tools/* | sort -V | tail -1); $A/apksigner verify --print-certs out/*.apk | head -3; $A/aapt2 dump badging out/*.apk | grep -E "^package|native-code|sdkVersion"
unzip -l out/*.apk | grep -cE "assets/.*\.(scn|gdc)"
