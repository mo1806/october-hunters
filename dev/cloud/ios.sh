#!/bin/bash
# On a Mac build machine: the light phone copy as an iPhone app WITHOUT a signature. Whoever installs it signs it with their own Apple ID (Sideloadly, AltStore).
set -euo pipefail; W=$RUNNER_TEMP; V=$(cat VERSION); B=https://github.com/godotengine/godot/releases/download/4.8-stable
curl -fsSL --retry 4 -o $W/g.zip $B/Godot_v4.8-stable_macos.arm64.zip & curl -fsSL --retry 4 -o $W/t.tpz $B/Godot_v4.8-stable_export_templates.tpz & wait
curl -fsSL -o $W/sums $B/SHA512-SUMS.txt; for p in "g.zip macos.arm64.zip" "t.tpz export_templates.tpz"; do set -- $p; test "$(shasum -a 512 $W/$1 | cut -d' ' -f1)" = "$(grep "Godot_v4.8-stable_$2" $W/sums | cut -d' ' -f1)"; done
unzip -q $W/g.zip -d $W/godot; G=$W/godot/Godot.app/Contents/MacOS/Godot; T="$HOME/Library/Application Support/Godot/export_templates/4.8.stable"; mkdir -p "$T"; unzip -q -j $W/t.tpz templates/ios.zip templates/version.txt -d "$T"; rm $W/t.tpz $W/g.zip
xcodebuild -version; xcrun --sdk iphoneos --show-sdk-version | grep -qE "^(2[6-9]|[3-9][0-9])" || { echo "this machine has an older iOS SDK than 26"; exit 1; }   # known before the long part
while read -r p; do case $p in engine*) continue;; esac; gh release download files -R $GITHUB_REPOSITORY -p "$p" -D $W --clobber; tar -xzf $W/$p; rm $W/$p; done < dev/cloud/packs.txt
rm -f assets/cars/nexia.* assets/cars/elantrahd.* assets/cars/gentra.*; rm -rf assets/tex/m assets/light/*_mid.scn assets/cars/CarConcept* world/stretch.tscn tools
python3 - <<'P'
import glob,re
def ed(p,*q):
    t=open(p).read()
    for a,b in q: t=t.replace(a,b)
    open(p,'w').write(t)
ed('project.godot',('import_etc2_astc=false','import_etc2_astc=true'),('[input_devices]','[audio]\n\ndriver/enable_input=true\ngeneral/ios/session_category=2\n\n[input_devices]'))   # an iPhone prepares the microphone when the game starts, and needs to be told that it plays and listens
for p in glob.glob('assets/tex/*.import'): ed(p,('process/size_limit=0','process/size_limit=1024'))
for p in glob.glob('assets/tex/s/*.import'): ed(p,('process/size_limit=0','process/size_limit=512'))
for p in glob.glob('assets/sky/*.import'): ed(p,('compress/mode=2','compress/mode=0'),('size_limit=0','size_limit=2048'))
v=open('VERSION').read().strip()
open('export_presets.cfg','a').write(f'''
[preset.2]
name="iOS"
platform="iOS"
runnable=true
export_filter="all_resources"
include_filter="data/*.json"
exclude_filter="tools/*,dev/*,build/*,out/*,assets/icon/art.png,assets/ui/menu/career.webp,assets/ui/menu/crew.webp,assets/ui/menu/friends.webp,assets/ui/menu/garage.webp,assets/ui/menu/meet.webp,assets/ui/menu/roam.webp,assets/ui/menu/solo.webp,assets/ui/menu/split.webp,assets/ui/menu/visits.webp"
export_path="out/ios/OctoberHunters.xcodeproj"
script_export_mode=2

[preset.2.options]
architectures/arm64=true
application/app_store_team_id="ABCDE12345"
application/bundle_identifier="local.october.hunters"
application/short_version="{v}"
application/version="{v}"
application/export_project_only=true
application/targeted_device_family=2
application/additional_plist_content="<key>NSLocalNetworkUsageDescription</key><string>عشان تلعب مع صحابك على نفس الواي فاي</string>"
privacy/microphone_usage_description="عشان تكلم صحابك جوه اللعبة لما تفتح المايك"
icons/icon_1024x1024="res://assets/icon/icon.png"
''')
P
find dev -type f ! -name 'phone_cars.*' ! -path 'dev/cloud/*' -delete
$G --headless --path . --import 2>&1 | grep -E "ERROR|SCRIPT" | sort | uniq -c | head -20 || true
$G --headless --path . res://dev/phone_cars.tscn 2>&1 | grep -E "ERROR|SCRIPT" | sort | uniq -c | head -20 || true
rm -rf dev/phone_cars.*; mkdir -p out/ios
$G --headless --path . --export-release iOS out/ios/OctoberHunters.xcodeproj 2>&1 | tee $W/ios.log | grep -E "ERROR|rror:|WARN" | sort | uniq -c | head -30 || true
ls -la out/ios; cd out/ios; xcodebuild -version; xcodebuild -list -project OctoberHunters.xcodeproj | tail -8
xcodebuild -project OctoberHunters.xcodeproj -scheme OctoberHunters -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath $W/dd CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build > $W/x.log 2>&1 || { grep -E "error:" $W/x.log | head -20; tail -30 $W/x.log; exit 1; }
A=$(find $W/dd/Build/Products -name "*.app" -maxdepth 3 | head -1); mkdir Payload; cp -R "$A" Payload/; ls -la Payload/*.app; test $(stat -f %z Payload/*.app/*.pck) -gt 300000000   # a pack that lost its cars is small
mkdir -p ../ipa; zip -q -r ../ipa/OctoberHunters-iOS-$V-unsigned.ipa Payload; ls -la ../ipa
