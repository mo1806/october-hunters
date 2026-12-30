# The moving picture behind the menu, from the user's own picture (picture.jpg): takes the lane dashes out of the road (the shader draws them running)
# and paints the masks of what moves. python make.py  ->  assets/ui/menu/back.webp, back_a.png (road, kerb, barrier), back_b.png (smoke, fire, neon + car)
# Needs numpy, opencv, pillow. Coordinates are pixels of 1920 x 1080; the shader shaders/menu_back.gdshader uses the same vanishing point.
import os, cv2, numpy as np
from PIL import Image
H=os.path.dirname(os.path.abspath(__file__)); O=os.path.join(H,'../../assets/ui/menu/')
im=cv2.resize(cv2.imread(H+'/picture.jpg'),(1920,1080),interpolation=cv2.INTER_AREA).astype(np.float32)
VX,VY=1445.,415.; Y,X=np.mgrid[0:1080,0:1920].astype(np.float32); dy=np.maximum(Y-VY,1); u=(X-VX)/dy; v=1000./dy
def poly(p,blur=0):
    m=np.zeros((1080,1920),np.uint8); cv2.fillPoly(m,[np.array(p,np.int32)],255,cv2.LINE_AA); m=m.astype(np.float32)/255
    return cv2.GaussianBlur(m,(0,0),blur) if blur else m
def gauss(x,y,rx,ry,a=0):
    c,s=np.cos(np.radians(a)),np.sin(np.radians(a)); p=(X-x)*c+(Y-y)*s; q=-(X-x)*s+(Y-y)*c; return np.exp(-(p/rx)**2-(q/ry)**2)
# ---- the road without its dashes
out=im.copy(); rng=np.random.default_rng(3)
def across(y0,y1,left,right,pad):   # every row: from the asphalt left of the paint to the asphalt right of it, with the grain of its neighbour
    for y in range(y0,y1):
        a=int(left(y))-pad; b=int(right(y))+pad; a=max(a,6); b=min(b,1913); w=b-a
        if w<4: continue
        l=out[y-1:y+2,a-6:a].reshape(-1,3).mean(0); r=out[y-1:y+2,b:b+6].reshape(-1,3).mean(0); k=np.linspace(0,1,w)[:,None]
        s=slice(a-w,a) if y<700 or b+w>=1920 else slice(b,b+w); g=im[y,s]; g=g-cv2.GaussianBlur(g[None],(0,0),9)[0]; out[y,a:b]=l*(1-k)+r*k+g*.8
ray=lambda c,h: (lambda y: VX+(c-h)*(y-VY), lambda y: VX+(c+h)*(y-VY))
for y0,y1 in ((782,1000),(622,692),(560,600)): across(y0,y1,*ray(-1.0,.058),4)
across(890,1080,lambda y:1512+(y-895)*.19,lambda y:1548+(y-895)*.27,8)
for x in range(0,204):   # the left dash lies flat: column by column
    c=838-x*.232; a=int(c-24); b=int(c+24); k=np.linspace(0,1,b-a)[:,None]; g=im[b+4:b+4+b-a,x]; g=g-cv2.GaussianBlur(g[:,None],(0,0),7)[:,0]
    out[a:b,x]=out[a-5:a,x].mean(0)*(1-k)+out[b:b+5,x].mean(0)*k+g*.8
# ---- what moves
kia=[(187,597),(255,603),(300,628),(332,640),(365,610),(440,572),(500,556),(600,548),(700,552),(800,566),(850,585),(920,628),(948,640),(985,660),(1005,690),(1012,735),(1010,770),(995,800),(960,806),(900,832),(790,900),(775,930),(752,962),(725,968),(700,955),(545,975),(505,985),(470,982),(440,965),(370,945),(250,915),(212,915),(196,880),(196,800),(220,770),(222,700),(250,670),(186,636)]
road=poly([(0,668),(186,636),(222,690),(196,800),(196,880),(212,915),(250,915),(370,945),(470,982),(545,975),(700,955),(752,962),(790,900),(900,832),(995,800),(1012,740),(1012,680),(1090,628),(1200,592),(1262,562),(1310,562),(1262,610),(1236,650),(1233,715),(1290,724),(1395,792),(1410,822),(1440,826),(1480,806),(1560,832),(1690,826),(1756,800),(1762,770),(1920,840),(1920,1080),(0,1080)],2.0)
road*=1-poly(kia,1.5)
kerb=poly([(0,606),(200,573),(400,540),(560,517),(740,498),(750,508),(560,534),(400,566),(300,583),(187,602),(187,612),(0,640)],1.0)*np.clip((640-X)/200,0,1)
bar=poly([(0,490),(140,484),(400,466),(580,456),(750,449),(750,494),(560,512),(400,533),(200,563),(0,592)],1.5)*np.clip((560-X)/220,0,1)
wing=poly([(180,590),(262,598),(330,640),(180,650)],2); kerb*=1-wing; bar*=1-wing
smoke=np.zeros_like(X)
for g in ((90,935,170,75,-20),(200,1000,150,55,-15),(560,1030,170,60,-15),(690,980,110,45,-30),(780,960,70,40,-40),(700,890,35,60,0),(420,1065,120,40,0),(930,570,70,32,-10),(1085,600,65,26,-10),(1560,860,150,45,25),(1660,930,110,45,30),(1800,850,95,60,20),(1880,900,80,50,20)): smoke=np.maximum(smoke,gauss(*g))
keep=1-poly(kia,2)*np.where((X<240)|(X>640),.75,1.); smoke*=keep
fire=np.maximum.reduce([gauss(178,905,75,24,-18),gauss(212,900,24,18),gauss(430,985,75,30,-35),gauss(470,964,26,20)])
lum=out[:,:,::-1]; hot=np.clip((lum[...,0]-lum[...,2]-25)/90,0,1); fire=np.maximum(fire*hot,.35*fire)
red=np.clip((lum[...,0]-np.maximum(lum[...,1],lum[...,2])-50)/110,0,1); blu=np.clip((lum[...,2]-lum[...,0]-45)/110,0,1)*np.maximum.reduce([gauss(360,1000,170,50,8),gauss(500,975,90,40),gauss(860,870,95,40,-30)])
grn=np.clip((lum[...,1]-np.maximum(lum[...,0],lum[...,2])-25)/90,0,1)*gauss(1350,765,90,45,28); tail=red*np.maximum.reduce([gauss(250,728,60,45),gauss(520,770,110,45),gauss(1520,695,75,45),gauss(1737,705,35,40)])
neon=cv2.GaussianBlur(np.maximum.reduce([blu,grn,tail*.6]),(0,0),2.5)
# cracks and stains would stand still under the running dashes: the asphalt is drawn out along the way, like in a photo at speed
hard=(road>.97).astype(np.float32); hard=cv2.erode(hard,np.ones((5,5))); tot=np.zeros_like(out); wt=np.full_like(X,1e-4)
for q in np.linspace(-.30,.30,25).astype(np.float32):
    f=1/(1+q*dy/1000*1.0); mx,my=VX+(X-VX)*f,VY+(Y-VY)*f; c=cv2.remap(out,mx,my,cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE); w=cv2.remap(hard,mx,my,cv2.INTER_LINEAR,borderValue=0)
    tot+=c*w[...,None]; wt+=w
far=np.clip((Y-560)/40,0,1)*np.clip(wt/6,0,1)*road*(1-np.clip(np.maximum.reduce([smoke*1.5,gauss(150,915,150,75,-18)*2,gauss(420,1000,190,90,-15)*2,gauss(860,870,120,50,-30)*1.6,gauss(1350,765,100,50,28)*1.6]),0,1)); out=out*(1-far[...,None])+tot/wt[...,None]*far[...,None]
Image.fromarray(np.clip(out,0,255).astype(np.uint8)[:,:,::-1]).save(O+'back.webp',quality=88,method=6)
def put(n,ch):
    a=np.clip(np.dstack(ch)*255,0,255).astype(np.uint8); Image.fromarray(a).resize((960,540),Image.BOX).save(O+n,optimize=True)
put('back_a.png',[road,kerb,bar]); put('back_b.png',[smoke,fire,neon])
if os.environ.get('SEE'):
    s=np.clip(out[:,:,::-1]*.55,0,255); s[...,0]+=road*70+fire*120; s[...,1]+=kerb*140+smoke*90; s[...,2]+=bar*140+neon*160; Image.fromarray(np.clip(s,0,255).astype(np.uint8)).save(os.environ['SEE'])
# a soft noise that repeats on every side
g=np.random.default_rng(8); n=np.zeros((256,256)); fx,fy=np.meshgrid(np.fft.fftfreq(256)*256,np.fft.fftfreq(256)*256); r=np.hypot(fx,fy); r[0,0]=1
n=np.real(np.fft.ifft2(np.fft.fft2(g.normal(size=(256,256)))*(r**-1.25)*(r<90))); n=(n-n.mean())/n.std(); Image.fromarray(np.clip(127+n*46,0,255).astype(np.uint8)).save(O+'back_n.png',optimize=True)
