#!/bin/zsh
# Sends the project to GitHub; starts the builds there only when told to. Usage: dev/cloud/send.sh owner/name [build]
# The code goes with git. The big files (cars, pictures, engines) are not in git: they wait in a release called "files",
# in a few packs named after their content, so only a pack that changed is sent again.
set -e; R=${0:A:h:h:h}; cd $R; H=~/Games/tools/gh/gh; repo=$1; T=$(mktemp -d); L=dev/cloud/packs.txt; export COPYFILE_DISABLE=1
$H repo view $repo --json visibility -q .visibility   # the owner opened it to everyone on 2026-12-28
$H release view files -R $repo >/dev/null 2>&1 || $H release create files -R $repo --title "Files for the builds" --notes "Cars, pictures and engines. Not for playing." >/dev/null
have=$($H release view files -R $repo --json assets -q '.assets[].name'); : > $T/list
pack() {   # name, folder the paths start from; paths come on stdin
	local n=$1 from=$2 f=$T/$1.lst; sort > $f; [[ -s $f ]] || return 0
	local h=$( (cd $from; tr '\n' '\0' < $f | xargs -0 shasum -a 256) | shasum -a 256 | cut -c1-12 ) p; p=$n-$h.tar.gz; echo $p >> $T/list
	if ! grep -qx $p <<< $have; then (cd $from; tar --no-xattrs -cf - -T $f | gzip -1 > $T/$p); echo "sending $p $(du -h $T/$p | cut -f1)"; $H release upload files $T/$p -R $repo --clobber; rm $T/$p; else echo "already there: $p"; fi
}
own() { git ls-files -o -i --exclude-standard assets | grep -vE '^assets/(cars/src/|models/|cars/CarConcept)|_disp|\.DS_Store|"' }
NEW='^assets/cars/(elantra|elantrahd|jact5|xlv|sunny16|sunny17)\.'   # cars that came after the big pack: a small pack of their own, so the big one is not sent again
own | grep '^assets/cars/' | grep -vE $NEW | pack cars $R; own | grep -E $NEW | pack cars2 $R; own | grep '^assets/tex/' | pack pictures $R; own | grep -vE '^assets/(cars|tex)/' | pack rest $R || true
K=$T/kit; mkdir -p $K/win/plain; cp -c ~/Games/tools/src/eng/bin/godot.windows.template_release.x86_64.llvm.exe $K/engine.exe 2>/dev/null || cp ~/Games/tools/src/eng/bin/godot.windows.template_release.x86_64.llvm.exe $K/engine.exe
cp ~/Games/tools/dl/templates/templates/windows_release_x86_64.exe $K/win/plain/OctoberHunters.exe; cp ~/Games/tools/dl/streamline/* $K/win/; cp ~/Games/tools/dl/templates/templates/android_release.apk $K/
(cd $K; find . -type f) | pack engines $K
if ! cmp -s $T/list $L; then cp $T/list $L; git add $L; git -c user.name="October Hunters" -c user.email="dev@localhost" commit -qm "Packs for the cloud builds" -- $L; fi
rm -rf $T; git -c http.postBuffer=209715200 -c credential.helper= -c credential.helper="!$H auth git-credential" push -q https://github.com/$repo.git HEAD:main; echo "code sent"
[[ $2 != build ]] || { $H workflow run build.yml -R $repo --ref main; echo "build started"; }
