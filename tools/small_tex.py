#!/usr/bin/env python3
"""Smaller copies of the ground and wall pictures, for Build.tex: assets/tex/m (2048, medium level) of the 4096 ones, assets/tex/s (1024, the light levels) of all.
On phones the build machine keeps assets/tex at 1024 and assets/tex/s at 512 (dev/cloud/android.sh). Then run --import. Needs Pillow."""
import glob, os
from PIL import Image
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'tex')
for d, size in (('m', 2048), ('s', 1024)):
    os.makedirs(f'{R}/{d}', exist_ok=True)
    for f in sorted(glob.glob(R + '/*.jpg')):
        if '_disp' in f: continue
        im = Image.open(f).convert('RGB')
        if im.width <= size: continue
        im.resize((size, size), Image.LANCZOS).save(f'{R}/{d}/{os.path.basename(f)}', quality=94, subsampling=0); print(d, os.path.basename(f))
