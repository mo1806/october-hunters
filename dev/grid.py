# grid.py out cols width files…: pictures side by side
import sys
from PIL import Image
o,c,w=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); im=[Image.open(f).convert("RGB") for f in sys.argv[4:]]; im=[i.resize((w,i.height*w//i.width)) for i in im]
h=max(i.height for i in im); r=(len(im)+c-1)//c; g=Image.new("RGB",(c*w,r*h))
for n,i in enumerate(im): g.paste(i,(n%c*w,n//c*h))
g.save(o,quality=90)
