"""sheet.py out.png name name ... : puts the last pictures side by side."""
import sys, os
from PIL import Image
U = os.path.expanduser('~/Library/Application Support/Godot/app_userdata/October Hunters/look_%s.png'); n = sys.argv[2:]; W, H = 640, 360
o = Image.new('RGB', (W * 3, H * ((len(n) + 2) // 3)))
for i, k in enumerate(n): o.paste(Image.open(U % k).convert('RGB').resize((W, H)), (i % 3 * W, i // 3 * H))
o.save(sys.argv[1])
