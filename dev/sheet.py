"""sheet.py out.png name name ... : puts the last pictures side by side."""
import sys, os
from PIL import Image
U = os.path.expanduser('~/Library/Application Support/Godot/app_userdata/October Hunters/look_%s.png'); n = sys.argv[2:]; W, H = 960, 540
o = Image.new('RGB', (W * 2, H * ((len(n) + 1) // 2)))
for i, k in enumerate(n): o.paste(Image.open(U % k).convert('RGB').resize((W, H)), (i % 2 * W, i // 2 * H))
o.save(sys.argv[1])
