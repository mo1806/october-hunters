# Egyptian number plates, made up numbers: 4 x 8 cells. 0-15 private (blue), 16-23 taxi (orange), 24-27 lorry (red), 28-31 bus (grey)
import random
from PIL import Image, ImageDraw, ImageFont
random.seed(26); W,H=512,256; im=Image.new("RGB",(W*4,H*8)); F="assets/fonts/Cairo.ttf"
def font(n):
    f=ImageFont.truetype(F,n)
    try: f.set_variation_by_axes([800])
    except Exception: pass
    return f
L="ابجدرسصطعفقلمنهوي"; D="١٢٣٤٥٦٧٨٩"
for i in range(32):
    band=(38,150,205) if i<16 else (236,120,24) if i<24 else (200,34,30) if i<28 else (120,124,128)
    c=Image.new("RGB",(W,H),(20,20,20)); d=ImageDraw.Draw(c); d.rounded_rectangle((5,5,W-6,H-6),22,fill=(236,238,238)); d.rounded_rectangle((12,12,W-13,84),16,fill=band)
    if i==15:   # empty: the owner's own words go here
        f=font(58); d.text((36,46),"EGYPT",font=f,fill=(12,14,18),anchor="lm"); d.text((W-36,42),"\uFEE3\uFEBC\uFEAE"[::-1],font=f,fill=(12,14,18),anchor="rm"); im.paste(c,((i%4)*W,(i//4)*H)); continue
    f=font(58); d.text((36,46),"EGYPT",font=f,fill=(12,14,18),anchor="lm"); d.text((W-36,42),"\uFEE3\uFEBC\uFEAE"[::-1],font=f,fill=(12,14,18),anchor="rm")
    n=random.choice([3,4]); num="".join(random.choice(D) for _ in range(n)); let=random.sample(L,3 if n==3 or random.random()<.5 else 2)
    d.line((W//2+4,96,W//2+4,H-20),fill=(60,60,60),width=4); f=font(104 if n==3 else 88); d.text((134,166),num,font=f,fill=(16,17,20),anchor="mm")
    f=font(66); w=[d.textlength(ch,font=f) for ch in let]; gap=(218-sum(w))/(len(let)+1); x=W-20
    for ch,q in zip(let,w): x-=gap+q; d.text((x,160),ch,font=f,fill=(16,17,20),anchor="lm")
    im.paste(c,((i%4)*W,(i//4)*H))
im=im.resize((1024,1024),Image.LANCZOS); im.save("assets/ui/plates.webp",quality=92)
