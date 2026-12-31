"""story_sheet.py folder: a before/after sheet for each car and one of the new rims, from the pictures of dev/car_story in folder/parts."""
import sys,os
from PIL import Image,ImageDraw,ImageFont
D=sys.argv[1]; P=D+'/parts/'; F=lambda s:ImageFont.truetype(os.path.dirname(__file__)+'/../assets/fonts/Cairo.ttf',s)
N={'carens':'KIA CARENS','corolla22':'COROLLA 2022','aveo':'AVEO','p508':'PEUGEOT 508','fortuner':'FORTUNER','vaz2104':'LADA 2104'}
W,H,T=640,384,54
def cell(im,x,y,f):
    if os.path.exists(P+f): im.paste(Image.open(P+f).convert('RGB').resize((W,H),Image.LANCZOS),(x,y))
def head(d,x,y,w,t): d.text((x+w/2,y+T/2-4),t,font=F(26),fill=(255,225,130),anchor='mm')
for i,(k,n) in enumerate(N.items(),1):
    rows=[('w','before','after','FRONT WHEEL'),('r','before','after','REAR WHEEL'),('x','before','after','EXHAUST'),('b','before','after','BACK'),('f','before','after','FRONT'),('x','kitbefore','kitafter','WORKSHOP TIPS')]
    im=Image.new('RGB',(W*4+20,T+(H+T)*3),(18,20,26)); d=ImageDraw.Draw(im); d.text((W*2+10,T/2-4),n,font=F(32),fill='white',anchor='mm')
    for j,(v,a,b,t) in enumerate(rows):
        x=(j%2)*(W*2+20); y=T+(j//2)*(H+T); head(d,x,y,W,t+'  -  BEFORE'); head(d,x+W,y,W,t+'  -  AFTER'); cell(im,x,y+T,f'{k}_{v}_{a}.jpg'); cell(im,x+W,y+T,f'{k}_{v}_{b}.jpg')
    im.save(f'{D}/{i}-{k}.jpg',quality=90)
im=Image.new('RGB',(W*3,T+(H)*6),(18,20,26)); d=ImageDraw.Draw(im)
for c,t in enumerate(['BBS RS','BBS LM','Volk TE37']): d.text((c*W+W/2,T/2-4),t,font=F(30),fill=(255,225,130),anchor='mm')
for r,k in enumerate(N):
    for c in range(3): cell(im,c*W,T+r*H,f'{k}_w_rim{5+c}.jpg')
im.save(D+'/7-new-rims.jpg',quality=90)
