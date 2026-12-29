# On the build machine, read into another script: fetches the small updates of this whole version that are already out.
# Arguments: windows|android, the highest number wanted. Gives PREV (their files, oldest first, with commas) and LAST (the newest number, 0 when there is none).
prev() {
  local v=$(cat VERSION) d=$RUNNER_TEMP/prev; mkdir -p $d; PREV=; LAST=0
  gh release download updates -R $GITHUB_REPOSITORY -p "update-$1.json" -D $d --clobber   # no list = something is wrong: stop here
  local list; list=$(python3 dev/cloud/chain.py list $d/update-$1.json $v $2)
  while read -r n f sum; do [ -n "$n" ] || continue
    gh release download updates -R $GITHUB_REPOSITORY -p "$f" -D $d --clobber; echo "$sum  $d/$f" | sha256sum -c -; PREV=$PREV${PREV:+,}$d/$f; LAST=$n
  done <<< "$list"
}
