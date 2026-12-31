"""contact.py out.jpg folder width id,id… view_tag,view_tag…: the pictures of dev/car_story side by side, a car a row."""
import sys
from PIL import Image
o,F,w,ids,vs=sys.argv[1:]; w=int(w); h=w*3//5; ids=ids.split(','); vs=vs.split(',')
im=Image.new('RGB',(w*len(vs),h*len(ids)))
for r,i in enumerate(ids):
    for c,v in enumerate(vs):
        try: im.paste(Image.open(f'{F}/{i}_{v}.jpg').convert('RGB').resize((w,h),Image.LANCZOS),(c*w,r*h))
        except FileNotFoundError: pass
im.save(o,quality=90)
