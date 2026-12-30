#!/bin/zsh
# Launch the current build from this working copy.
root=${0:A:h}
open "$root/build/$(cat "$root/VERSION")/mac/October Hunters.app"
