#!/bin/zsh
# Runs our own Godot build straight on the card's native Vulkan (NVK), skipping MoltenVK.
B=/Users/mohamedhany/Games/tools/src/godot-4.8-stable/bin/godot.macos.editor.x86_64
export DYLD_LIBRARY_PATH=/Library/GPUBundles/nvmtl
export VK_ICD_FILENAMES=/Library/GPUBundles/nvmtl/nvk_icd.json
export VK_DRIVER_FILES=$VK_ICD_FILENAMES
exec $B --path /Users/mohamedhany/Games/OctoberHunters --rendering-driver vulkan "$@"
