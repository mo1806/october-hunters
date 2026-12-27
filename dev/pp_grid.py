"""pp_grid.py out.jpg suffix ids... : people-in-cars pictures on one sheet."""
import os, sys
from PIL import Image, ImageDraw
U = os.path.expanduser('~/Library/Application Support/Godot/app_userdata/October Hunters/look_pp_%s.png'); n = [i + s for i in sys.argv[2:] for s in ('_f', '_t')]
o = Image.new('RGB', (640 * 4, 360 * ((len(n) + 3) // 4))); d = ImageDraw.Draw(o)
for i, k in enumerate(n): p = (i % 4 * 640, i // 4 * 360); o.paste(Image.open(U % k).convert('RGB').resize((640, 360)), p); d.text((p[0] + 8, p[1] + 8), k, fill='yellow')
o.save(sys.argv[1])
