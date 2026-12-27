"""car_sheet.py out.jpg name name ... : puts car pictures on one sheet, three in a row."""
import os, sys
from PIL import Image, ImageDraw
U = os.path.expanduser('~/Library/Application Support/Godot/app_userdata/October Hunters/look_car_%s.png'); n = sys.argv[2:]
o = Image.new('RGB', (640 * 3, 360 * ((len(n) + 2) // 3))); d = ImageDraw.Draw(o)
for i, k in enumerate(n):
    p = (i % 3 * 640, i // 3 * 360); o.paste(Image.open(U % k).convert('RGB').resize((640, 360)), p); d.text((p[0] + 8, p[1] + 8), k, fill='yellow')
o.save(sys.argv[1])
