# Draws the app icon: a car's tail lights on the corridor at dusk.
import sys
from PIL import Image, ImageDraw, ImageFilter
S=1024
def lerp(a,b,t): return tuple(int(a[i]+(b[i]-a[i])*t) for i in range(3))
im=Image.new("RGB",(S,S)); d=ImageDraw.Draw(im); h=int(S*.50)
for y in range(h): d.line([(0,y),(S,y)],fill=lerp((38,46,92),(255,150,62),(y/h)**1.5))
for y in range(h,S): d.line([(0,y),(S,y)],fill=lerp((120,86,58),(66,48,38),(y-h)/(S-h)))
g=Image.new("RGB",(S,S)); ImageDraw.Draw(g).ellipse([S*.36,h-S*.17,S*.64,h+S*.11],fill=(255,214,130)); g=g.filter(ImageFilter.GaussianBlur(26))
sky=Image.new("L",(S,S),0); ImageDraw.Draw(sky).rectangle([0,0,S,h],fill=255)
from PIL import ImageChops
im=Image.composite(ImageChops.lighter(im,g),im,sky); d=ImageDraw.Draw(im)
for x,w,t in [(60,90,120),(170,70,70),(260,60,150),(700,70,95),(790,95,165),(905,80,80)]: d.rectangle([x,h-t,x+w,h],fill=(58,42,62))
d.polygon([(S*.47,h),(S*.53,h),(S*1.12,S),(-S*.12,S)],fill=(40,40,46))
def P(u,t): z=t**2.0; return (S*.5+u*(S*.03+S*.59*z),h+(S-h)*z)
for u in(-.5,0,.5):
    for k in range(6):
        a,b=.12+k*.155,.12+k*.155+.085; d.polygon([P(u-.018,a),P(u+.018,a),P(u+.018,b),P(u-.018,b)],fill=(240,236,220))
# car from behind
def B(a,**k): d.rounded_rectangle([S*v for v in a],**k)
sh=Image.new("L",(S,S),0); ImageDraw.Draw(sh).ellipse([S*.17,S*.82,S*.83,S*.93],fill=210); im.paste((10,10,12),mask=sh.filter(ImageFilter.GaussianBlur(18))); d=ImageDraw.Draw(im)
B([.22,.76,.33,.89],radius=20,fill=(14,14,16)); B([.67,.76,.78,.89],radius=20,fill=(14,14,16))
d.polygon([(S*.32,S*.46),(S*.68,S*.46),(S*.76,S*.62),(S*.24,S*.62)],fill=(196,28,30)); d.polygon([(S*.345,S*.485),(S*.655,S*.485),(S*.715,S*.605),(S*.285,S*.605)],fill=(26,32,44))
B([.19,.59,.81,.84],radius=52,fill=(214,32,34)); B([.21,.77,.79,.85],radius=34,fill=(150,20,24)); B([.17,.535,.83,.565],radius=14,fill=(150,20,24))
for x in(.26,.71): B([x,.56,x+.03,.61],radius=4,fill=(120,16,20))
B([.40,.675,.60,.745],radius=12,fill=(240,240,236)); B([.40,.675,.60,.697],radius=8,fill=(50,120,200))
gl=Image.new("RGB",(S,S)); q=ImageDraw.Draw(gl)
for a in([.215,.635,.355,.71],[.645,.635,.785,.71]): q.rounded_rectangle([S*v for v in a],radius=24,fill=(255,60,30))
im=ImageChops.add(im,gl.filter(ImageFilter.GaussianBlur(40))); d=ImageDraw.Draw(im)
for a in([.215,.635,.355,.71],[.645,.635,.785,.71]): B(a,radius=24,fill=(255,70,48)); B([a[0]+.02,a[1]+.018,a[2]-.02,a[3]-.03],radius=14,fill=(255,190,160))
o=sys.argv[1]; im.resize((512,512),Image.LANCZOS).save(o+"/icon.png")
im.resize((432,432),Image.LANCZOS).save(o+"/icon_back.png"); im.resize((192,192),Image.LANCZOS).save(o+"/icon_192.png")
Image.new("RGBA",(432,432),(0,0,0,0)).save(o+"/icon_front.png")
