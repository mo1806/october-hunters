#!/bin/zsh
# Packs the game and makes the Mac app (own release engine + native Vulkan driver).
set -e; R=${0:A:h:h}; V=$(cat $R/VERSION); O="$R/build/$V"; mkdir -p "$O/windows" "$O/mac"   # every version in its own folder; build/mac, build/windows (0.2) and build/next (0.3) are never written to
A="$O/mac/October Hunters.app/Contents"; mkdir -p "$A/MacOS" "$A/Resources"
$R/dev/godot_nvk.sh --headless --export-release Windows $O/windows/OctoberHunters.exe </dev/null 2>&1 | grep -E "ERROR" | grep -vE "RID|resources still|leaked" | head -5 || true; cp -c ~/Games/tools/dl/streamline/* $O/windows/; mkdir -p $O/windows/plain; cp -c ~/Games/tools/dl/templates/templates/windows_release_x86_64.exe $O/windows/plain/OctoberHunters.exe   # NVIDIA's files, and the stock engine in case ours will not start
cp $R/dev/cloud/Plain-Start.bat $O/windows/Plain-Start.bat
cp -c $O/windows/OctoberHunters.pck "$A/Resources/game.pck"
cp -c ~/Games/tools/src/godot-4.8-talk/bin/godot.macos.template_release.x86_64 "$A/MacOS/game" 2>/dev/null || cp ~/Games/tools/src/godot-4.8-talk/bin/godot.macos.template_release.x86_64 "$A/MacOS/game"
cat > "$A/MacOS/start" <<'S'
#!/bin/zsh
export DYLD_LIBRARY_PATH=/Library/GPUBundles/nvmtl VK_ICD_FILENAMES=/Library/GPUBundles/nvmtl/nvk_icd.json VK_DRIVER_FILES=/Library/GPUBundles/nvmtl/nvk_icd.json
exec "${0:A:h}/game" --rendering-driver vulkan "$@"
S
chmod +x "$A/MacOS/start"
cat > "$A/Info.plist" <<'S'
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>CFBundleName</key><string>October Hunters</string><key>CFBundleExecutable</key><string>start</string><key>CFBundleIdentifier</key><string>local.october.hunters</string><key>CFBundlePackageType</key><string>APPL</string><key>CFBundleShortVersionString</key><string>VERSION_</string><key>NSHighResolutionCapable</key><false/><key>LSMinimumSystemVersion</key><string>12.0</string><key>NSMicrophoneUsageDescription</key><string>عشان تكلم صحابك جوه اللعبة لما تفتح المايك</string><key>NSLocalNetworkUsageDescription</key><string>عشان تلعب مع أصحابك على نفس الواي فاي</string></dict></plist>
S
sed -i "" "s/VERSION_/$V/" "$A/Info.plist"; cp $R/dev/cloud/READ-ME-ARABIC.txt $O/windows/; ls -la "$A/Resources"
