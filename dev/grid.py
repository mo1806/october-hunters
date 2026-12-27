"""grid.py out.jpg name name ... : small sheet of the last pictures (look_<name>.png)."""
import sys, os
from PIL import Image
U = os.path.expanduser('~/Library/Application Support/Godot/app_userdata/October Hunters/look_%s.png'); n = sys.argv[2:]; o = Image.new('RGB', (1920, 540 * ((len(n) + 1) // 2)))
for i, k in enumerate(n): o.paste(Image.open(U % k).convert('RGB').resize((960, 540)), (i % 2 * 960, i // 2 * 540))
o.save(sys.argv[1], quality=88)
