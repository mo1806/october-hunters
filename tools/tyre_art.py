# The raised writing on the side of our tyres: assets/tex/tyre_side.png, grey = height. Round the tyre once from left to right, bead at the bottom, tread at the top. Our own words, no maker's name.
import sys
from PIL import Image, ImageDraw, ImageFont
W,H=4096,256
im=Image.new('L',(W,H),0); d=ImageDraw.Draw(im)
f=lambda s:ImageFont.truetype(sys.argv[1],s)
def text(x,y,t,s,gap=0,c=255):
    fo=f(s)
    for ch in t:
        d.text((x,y),ch,font=fo,fill=c,anchor='lm'); x+=fo.getlength(ch)+gap
    return x
for k in range(2):
    o=k*W//2
    text(o+120,122,'OCTOBER',104,16); text(o+760,122,'HUNTERS',104,16)
    text(o+1430,96,'26 JULY SPORT',44,6); text(o+1430,152,'205/55 R16  91V',40,4,200)
for x in range(0,W,16): d.rectangle((x,214,x+6,238),fill=120)      # fine ribs under the shoulder
for y,h in ((20,5),(44,3),(204,4)): d.rectangle((0,y,W,y+h),fill=210)
im.save(sys.argv[2])
