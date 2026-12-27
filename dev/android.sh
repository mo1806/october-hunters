#!/bin/zsh
# Makes the Android file from a separate light copy of the project (smaller pictures, phone texture format).
# Needs /Volumes/DevTools mounted (Android SDK + Java). Steps: copy | cars | import | apk
set -e; R=${0:A:h:h}; P=~/Games/tools/android_src; B=~/Games/tools/src/godot-4.8-stable/bin/godot.macos.editor.x86_64
export JAVA_HOME=/Volumes/DevTools/java/Contents/Home; mkdir -p $P $R/build/android
for step in "$@"; do case $step in
copy) rsync -a --delete --exclude .godot --exclude .git --exclude build --exclude 'assets/cars/*.scn' --exclude 'assets/cars/src' --exclude 'assets/cars/CarConcept*' --exclude 'assets/models' --exclude 'assets/tex/*_disp.jpg*' --exclude 'world/stretch.tscn' --exclude 'dev/*' --exclude 'tools' --exclude '*.command' $R/ $P/
  mkdir -p $P/dev; cp $R/dev/phone_cars.* $P/dev/
  sed -i '' 's/import_etc2_astc=false/import_etc2_astc=true/' $P/project.godot
  for f in $P/assets/tex/*.import; do sed -i '' -e 's/process\/size_limit=0/process\/size_limit=1024/' $f; done ;;
sky) sed -i '' -e 's/compress.mode=2/compress\/mode=0/' -e 's/size_limit=0/size_limit=2048/' $P/assets/sky/*.import ;;
cars) rsync -a --exclude src --include '*.scn' --exclude '*' $R/assets/cars/ $P/assets/cars/; $B --headless --path $P res://dev/phone_cars.tscn 2>&1 | grep -vE "RID|^$|^Godot|at:" | head -40 ;;
import) $B --headless --path $P --import 2>&1 | grep -E "ERROR|WARN" | sort | uniq -c | head -12 || true ;;
apk) rm -rf $P/dev; $B --headless --path $P --export-release Android $R/build/android/OctoberHunters.apk 2>&1 | grep -E "ERROR|WARN|rror" | sort | uniq -c | head -30 || true; ls -la $R/build/android ;;
esac; done
