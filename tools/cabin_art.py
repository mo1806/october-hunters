# Draws the panels inside each car (radio or screen, climate panel, switches, gear gate, badge, wheel buttons) into one 1024 picture per car.
import sys,math,os; sys.path.insert(0,os.path.dirname(__file__))
from PIL import Image,ImageDraw,ImageFont,ImageFilter
from cabin_conf import C
from dash_conf import D
import dash_draw,json
F='/System/Library/Fonts/Supplemental/'; SS=2
def f(n,b=0): return ImageFont.truetype(F+('Arial Bold.ttf' if b else 'Arial.ttf'),int(n*SS))
def cairo(n): return ImageFont.truetype('assets/fonts/Cairo.ttf',int(n*SS))
class P:
    def __init__(s,w,h,bg): s.w,s.h=w,h; s.i=Image.new('RGB',(w*SS,h*SS),bg); s.d=ImageDraw.Draw(s.i)
    def _(s,b): return [v*SS for v in b]
    def r(s,x,y,w,h,c,rad=4,o=None,ow=1): s.d.rounded_rectangle(s._([x,y,x+w,y+h]),rad*SS,fill=c,outline=o,width=int(ow*SS))
    def c(s,x,y,r,c,o=None,ow=2): s.d.ellipse(s._([x-r,y-r,x+r,y+r]),fill=c,outline=o,width=int(ow*SS))
    def l(s,p,c,w=2): s.d.line([(x*SS,y*SS) for x,y in p],fill=c,width=int(w*SS),joint='curve')
    def p(s,p,c): s.d.polygon([(x*SS,y*SS) for x,y in p],fill=c)
    def t(s,x,y,txt,n,c,b=0,a='mm',ft=None): s.d.text((x*SS,y*SS),txt,font=ft or f(n,b),fill=c,anchor=a)
    def a(s,x,y,r,a0,a1,c,w=3): s.d.arc(s._([x-r,y-r,x+r,y+r]),a0,a1,fill=c,width=int(w*SS))
    def done(s): return s.i.resize((s.w,s.h),Image.LANCZOS)
def dim(c,k): return tuple(int(v*k) for v in c)
WH=(214,216,220)
# this PIL cannot join Arabic letters, so the two names are given as joined shapes, right to left
MEHWAR='\uFEEE\uFEF4\uFEDF\uFEEE\uFEF3 \u0662\u0666 \uFEAD\uFEEE\uFEA4\uFEE3'; ZAYED='\uFEAA\uFEF3\uFE8D\uFEAF \uFEA6\uFEF4\uFEB8\uFEDF\uFE8D'
def fan(p,x,y,r,c):
    for i in range(3): a=i*120; p.d.pieslice(p._([x-r,y-r,x+r,y+r]),a,a+62,fill=c)
    p.c(x,y,r*.22,c)
def snow(p,x,y,r,c):
    for i in range(3): a=math.radians(i*60); p.l([(x-math.cos(a)*r,y-math.sin(a)*r),(x+math.cos(a)*r,y+math.sin(a)*r)],c,1.6)
def heat(p,x,y,r,c,front=1):
    p.l([(x-r,y+r*.7),(x-r*.8,y-r*.7),(x+r*.8,y-r*.7),(x+r,y+r*.7),(x-r,y+r*.7)],c,1.6)
    for k in(-.4,0,.4): p.l([(x+k*r,y+r*.45),(x+k*r-2,y+r*.1),(x+k*r+2,y-r*.15),(x+k*r,y-r*.5)],c,1.4)
def face(p,x,y,r,c,feet=0):
    p.c(x-r*.2,y-r*.6,r*.24,c); p.l([(x-r*.2,y-r*.2),(x-r*.1,y+r*.4),(x+r*.5,y+r*.4),(x+r*.5,y+r*.9)],c,2); p.l([(x-r,y-r*.5),(x-r*.55,y-r*.5)],c,1.6)
    if feet: p.l([(x-r,y+r*.8),(x+r*.2,y+r*.8)],c,1.6)
def home():   # JAC S3: the start page with its eight coloured keys over a star field
    import random; random.seed(3); p=P(640,360,(5,8,18))
    for k in range(26): t=k/25; p.l([(0,300-t*70+k*2),(200,330-t*110),(420,150-t*120),(640,120-t*150)],(6+int(20*(1-t)),30+int(70*t*(1-t)*4),70+int(150*t*(1-t)*4)),6)
    p.i=p.i.filter(ImageFilter.GaussianBlur(16)); p.d=ImageDraw.Draw(p.i)
    for _ in range(170): x,y,c=random.random()*640,random.random()*360,random.randint(70,220); p.c(x,y,random.choice((.6,.8,1.3)),(c,c,min(255,c+25)))
    p.r(0,0,640,44,(8,10,18),0); p.c(34,22,9,None,WH,2); p.c(34,22,3,WH); p.t(320,22,'12:47',25,WH,1); p.t(585,22,'31°C',23,WH,1); p.l([(508,13),(520,29),(514,34),(514,9),(520,15),(508,30)],(120,180,255),2)
    N=(('TPMS',(226,74,40)),('BT Phone',(70,176,74)),('iPod',(120,86,200)),('USB',(222,60,44)),('Settings',(126,136,150)),('Radio',(236,158,34)),('BT Music',(44,150,214)),('Carbit',(52,86,168)))
    for i,(t,c) in enumerate(N):
        x=92+(i%4)*152; y=118+(i//4)*150; p.r(x-43,y-43,86,86,c,19); p.r(x-41,y-41,82,38,tuple(min(255,int(q*1.16)) for q in c),17); p.t(x,y+61,t,19,WH)
        if i==0: p.c(x,y,24,None,WH,6); p.c(x,y,7,WH); [p.l([(x+math.cos(a*1.257)*7,y+math.sin(a*1.257)*7),(x+math.cos(a*1.257)*22,y+math.sin(a*1.257)*22)],WH,4) for a in range(5)]
        elif i==1: p.a(x+8,y-8,26,90,180,WH,13); p.c(x-18,y-14,8,WH); p.c(x+14,y+18,8,WH)
        elif i==2: p.r(x-16,y-26,26,52,WH,5); p.r(x-11,y-20,16,16,c,2); p.c(x-3,y+12,7,c); p.t(x+22,y+8,'♪',30,WH,ft=f(30))
        elif i==3: p.r(x-13,y-8,26,34,WH,5); p.r(x-9,y-25,18,16,WH,2); p.t(x,y+9,'↕',22,c,ft=f(22))
        elif i==4: [p.l([(x,y),(x+math.cos(a*.785)*27,y+math.sin(a*.785)*27)],WH,10) for a in range(8)]; p.c(x,y,19,WH); p.c(x,y,9,c)
        elif i==5: p.l([(x-30,y),(x+30,y)],WH,3); [p.l([(x-28+q*7,y-(13 if q%2==0 else 8)),(x-28+q*7,y+(13 if q%2==0 else 8))],WH,3) for q in range(9)]; p.c(x,y,6,(220,40,30))
        elif i==6: p.t(x,y,'♫',56,WH,ft=f(56))
        else: p.a(x,y,24,180,360,WH,6); p.r(x-29,y-2,13,24,WH,5); p.r(x+16,y-2,13,24,WH,5)
    return p.done()
def clim_s3(L):
    p=P(640,240,(12,12,14)); G=(24,24,27); E=(58,58,62); S_=(176,178,184)
    for i in range(7): p.r(22+i*86,8,80,38,G,6,E,1.5); p.r(22+i*86,184,80,38,G,6,E,1.5)
    ic=[lambda x,y:heat(p,x,y,12,WH),lambda x,y:face(p,x,y,12,WH),lambda x,y:p.t(x,y,'AUTO',17,WH,1),lambda x,y:p.t(x,y,'OFF',17,WH,1),lambda x,y:p.t(x,y,'A/C',17,WH,1),lambda x,y:snow(p,x,y,11,WH),lambda x,y:heat(p,x,y,12,WH)]; lo=[lambda x,y:fan(p,x,y,11,WH),lambda x,y:face(p,x,y,11,WH),lambda x,y:face(p,x,y,11,WH,1),lambda x,y:face(p,x,y,11,WH,1),lambda x,y:heat(p,x,y,10,WH),lambda x,y:p.t(x,y,'REAR',14,WH,1),lambda x,y:fan(p,x,y,11,WH)]
    for i in range(7): ic[i](62+i*86,28); lo[i](62+i*86,203)
    p.r(28+4*86,42,20,3,(40,190,210),1); p.r(52+86,218,20,3,(40,190,210),1); p.l([(24,72),(616,72)],E,2); p.l([(24,160),(616,160)],E,2)
    p.r(150,80,340,70,(150,153,160),6,S_,3); p.r(158,87,324,56,dim(L,.10),4); p.t(214,115,'22°',40,L,1); p.t(426,115,'AUTO',25,L,1); fan(p,296,115,14,L)
    for i in range(6): p.r(322+i*10,128-i*4,6,8+i*4,L if i<3 else dim(L,.28),1)
    for x in(86,554): p.c(x,112,58,(28,28,31),S_,4); p.c(x,112,46,(14,14,16))
    return p.done()
def row_s3():   # the two rows of keys under the vents and the round switch between them
    p=P(640,120,(12,12,14)); G=(26,26,29); E=(60,60,64)
    for r,t in enumerate((('FM/AM','◀◀','▶▶','BACK'),('PHONE','HOME','MEDIA','SET UP'))):
        for i in range(4): x=(10,144,352,486)[i]; p.r(x,8+r*56,130+(14 if i in(0,3) else 0)*0,48,G,6,E,1.5); d_={'◀◀':-1,'▶▶':1}.get(t[i]); [p.p([(x+65+d_*(q+9),32),(x+65+d_*(q-7),23),(x+65+d_*(q-7),41)],WH) for q in (-8,9)] if d_ else p.t(x+65,32+r*56,t[i],19,WH,1)
    p.l([(4,60),(270,60)],(176,178,184),3); p.l([(370,60),(636,60)],(176,178,184),3); p.c(320,60,50,(32,32,35),(186,188,192),5); p.c(320,60,33,(14,14,16),(90,90,94),2); p.a(320,61,12,-55,235,WH,3); p.l([(320,44),(320,59)],WH,3)
    return p.done()
def gate_s3():
    p=P(256,384,(6,6,7)); p.r(5,5,246,374,(9,9,11),18,(176,178,184),5); p.r(16,40,60,300,(20,20,23),8,(80,80,84),2)
    for i,t in enumerate(('P','R','N','D/S')): p.t(46,80+i*73,t,36 if i<3 else 26,(255,255,255) if t=='D/S' else (150,152,156),1)
    p.r(92,60,150,264,(14,14,16),40,(70,70,74),3); return p.done()
def pod_s3(left):   # lies on its side in the picture: Cabin turns it back
    p=P(256,128,(14,14,16)); p.r(3,3,250,122,(20,20,23),30,(176,178,184),4); p.r(72,22,112,84,(8,8,9),12,(70,70,74),2)
    if left: p.t(128,40,'RES +',22,WH,1); p.t(128,88,'SET –',22,WH,1); p.t(36,64,'OFF',19,WH,1); p.t(220,64,'CRS',19,WH,1)
    else: p.t(128,40,'VOL +',22,WH,1); p.t(128,88,'VOL –',22,WH,1); p.t(36,64,'TEL',19,WH,1); p.t(220,64,'SRC',19,WH,1)
    return p.done().rotate(-90,expand=True)
def air_s3():
    p=P(256,128,(2,3,5)); p.r(2,2,252,124,(3,4,7),34,(120,122,128),4); C_=(120,225,245); p.t(74,46,'Air Speed',21,C_); p.t(72,88,'PM2.5:',21,C_); p.t(168,88,'11 µg/m³',21,C_)
    for i in range(9): p.r(130+i*11,54-i*2.6,7,8+i*2.6,C_,1)
    return p.done()
def sign_s3():   # the sewn S on the seats
    p=P(128,128,(0,0,0)); p.t(64,66,'S',118,(150,16,20),1); a=p.done(); return a
def radio(k,v):
    L=v['lit']; own=v.get('s3'); k=v['radio']
    if own: return home()
    if k=='din1':
        p=P(640,360,(12,12,13)); p.r(6,60,628,240,(20,20,22),8,(46,46,48),2); p.r(150,84,330,96,dim(L,.16),4,(5,5,5),2); p.t(232,130,'98.8',52,L,1); p.t(392,112,'FM1 ST',22,L); p.t(392,146,'NOGOUM',22,L)
        for x in(74,560): p.c(x,150,46,(34,34,36),(70,70,72)); p.c(x,150,36,(24,24,26)); p.l([(x,150),(x+20,122)],WH,3)
        p.t(74,216,'VOL',15,WH); p.t(560,216,'TUNE',15,WH)
        for i in range(6): p.r(150+i*56,206,50,34,(38,38,41),4,(60,60,63)); p.t(175+i*56,223,str(i+1),19,WH)
        p.r(150,256,330,20,(4,4,4),3); p.t(560,262,'AM  FM  CD',14,WH); p.t(74,262,'PIONEER' if v['brand'] in('lada','toyota','daewoo') else v['brand'].upper(),14,WH,1)
    elif k=='din2':
        p=P(640,360,(16,16,18)); p.r(8,8,624,344,(26,26,28),10,(60,60,63),2); p.r(110,26,420,104,dim(L,.14),6,(4,4,4),3); p.t(230,78,'100.6',58,L,1); p.t(424,56,'FM  RDS',22,L); p.t(424,98,'12:47',30,L,1)
        p.r(110,142,420,16,(3,3,3),3)
        for x in(58,582): p.c(x,250,44,(44,44,47),(110,110,114)); p.c(x,250,32,(30,30,32)); p.l([(x,250),(x,224)],WH,3)
        for i,t in enumerate(['CD','AM','FM','AUX','SEEK','MUTE']): x=122+(i%3)*134; y=172+(i//3)*52; p.r(x,y,124,42,(42,42,45),5,(70,70,74)); p.t(x+62,y+21,t,20,WH)
        for i in range(6): p.r(122+i*66,282,60,44,(42,42,45),5,(70,70,74)); p.t(152+i*66,304,str(i+1),22,WH)
        p.t(58,320,'PWR',14,WH); p.t(582,320,'TUNE',14,WH); p.t(58,60,'▲',22,WH,ft=f(22)); p.t(582,60,'SCAN',14,WH)
    else:   # a screen with the map of the corridor
        p=P(640,360,(6,8,12)); p.r(0,0,640,360,(14,19,28),0); g=(28,38,52)
        for i in range(9): p.l([(i*90-60,360),(i*90+120,40)],g,5); p.l([(0,70+i*48),(640,30+i*48)],g,4)
        p.p([(420,360),(640,240),(640,360)],(20,42,30)); p.p([(0,60),(120,40),(90,140),(0,170)],(20,42,30))
        p.l([(120,372),(300,190),(560,30)],(70,84,104),26); p.l([(120,372),(300,190),(560,30)],dim(L,.95),13); p.p([(276,196),(300,160),(322,204),(300,192)],(255,255,255))
        p.r(0,0,640,42,(9,12,18),0); p.t(60,21,'12:47',24,WH,1); p.t(330,21,MEHWAR,22,WH,1); p.t(580,21,'31°C',22,WH)
        p.r(18,58,176,86,(18,28,44),10); p.p([(50,128),(50,86),(38,86),(58,66),(78,86),(66,86),(66,128)],WH); p.t(134,90,'2.4 km',24,WH,1); p.t(134,120,ZAYED,18,L,1)
        p.r(0,304,640,56,(9,12,18),0)
        for i,t in enumerate(['♪ Media','Phone','Map','Car','Menu']): p.r(8+i*126,310,118,42,(24,32,46) if i!=2 else dim(L,.45),8); p.t(67+i*126,331,t,19,WH)
        p.r(452,224,176,68,(18,28,44),10); p.t(540,244,'Nogoum FM',18,WH,1); p.r(466,266,148,6,(60,72,92),3); p.r(466,266,84,6,L,3)
    return p.done()
def clim(v):
    if v.get('s3'): return clim_s3(v['lit'])
    k=v['clim']; L=v['lit']; p=P(640,240,(22,22,24)); p.r(4,4,632,232,(30,30,33),12,(58,58,61),2)
    if k=='knob3':
        for i,x in enumerate((112,320,528)):
            p.c(x,112,84,(20,20,22),(70,70,73),2)
            for a in range(9):
                q=math.radians(150+a*30); col=(70,130,255) if i==0 and a<4 else ((240,60,40) if i==0 and a>4 else WH); p.l([(x+math.cos(q)*70,112+math.sin(q)*70),(x+math.cos(q)*80,112+math.sin(q)*80)],col,4)
        for a in range(5): q=math.radians(150+a*60); p.t(320+math.cos(q)*96,112+math.sin(q)*92,str(a),17,WH,1)
        fan(p,320,216,12,WH); face(p,440,60,13,WH); face(p,616,60,13,WH,1); heat(p,616,170,12,WH); face(p,440,170,13,WH,1); snow(p,216,40,12,L); p.r(196,186,40,24,(44,44,47),4,(80,80,84)); p.t(216,198,'A/C',13,L,1); heat(p,424,214,10,WH)
    elif k=='slider':
        for i,(t,a) in enumerate((('COLD',0),('AIR',1),('FAN',2))):
            y=52+i*62; p.r(110,y-5,330,10,(6,6,6),4); p.r(150+i*96,y-16,26,32,(70,70,73),4,(120,120,123))
            if i==0: p.l([(110,y+20),(275,y+20)],(70,130,255),5); p.l([(275,y+20),(440,y+20)],(240,60,40),5)
            else:
                for q in range(5): p.t(118+q*78,y+22,str(q) if i==2 else '·',15,WH)
        snow(p,62,52,16,(110,160,255)); face(p,62,114,17,WH); fan(p,62,176,17,WH)
        for i,t in enumerate(('A/C','REC','DEF')): p.r(478,30+i*64,130,48,(44,44,47),5,(80,80,84)); p.t(530,54+i*64,t,20,WH,1); p.c(590,54+i*64,5,L if i==0 else (60,60,60))
    elif k=='keys':
        for i in range(7):
            p.r(20+i*87,40,78,150,(120,123,130),8,(30,30,33),3); p.r(26+i*87,46,66,60,(150,153,160),6); x=59+i*87
            [lambda:fan(p,x,130,18,(20,20,22)),lambda:snow(p,x,130,18,(20,20,22)),lambda:heat(p,x,130,16,(20,20,22)),lambda:p.t(x,130,'!',34,(200,30,20),1),lambda:p.t(x,130,'♪',34,(20,20,22)),lambda:p.t(x,130,'NAV',20,(20,20,22),1),lambda:p.t(x,130,'TEL',20,(20,20,22),1)][i]()
    else:
        p.r(170,24,300,84,dim(L,.13),6,(4,4,4),2); p.t(236,66,'22°',44,L,1); p.t(404,66,'22°',44,L,1); fan(p,320,56,14,L)
        for i in range(5): p.r(294+i*11,84,8,12,L if i<3 else dim(L,.3),1)
        for x in(86,554): p.c(x,72,50,(46,46,49),(150,152,156),4); p.c(x,72,36,(28,28,30))
        ic=[lambda x,y:p.t(x,y,'AUTO',17,WH,1),lambda x,y:snow(p,x,y,13,WH),lambda x,y:face(p,x,y,14,WH),lambda x,y:face(p,x,y,14,WH,1),lambda x,y:heat(p,x,y,13,WH),lambda x,y:fan(p,x,y,13,WH),lambda x,y:p.t(x,y,'OFF',17,WH,1)]
        for i in range(7): p.r(20+i*87,150,80,56,(46,46,49),6,(78,78,82)); ic[i](60+i*87,174); p.r(48+i*87,196,24,3,L if i in(0,1) else (60,60,62),1)
    return p.done()
def badge(b):
    p=P(256,256,(0,0,0)); m=(206,208,212); d=(120,122,126); x=y=128; I=p.i
    if b=='bmw':
        p.c(x,y,122,(12,12,14),m,8); 
        for i,cc in enumerate(((240,240,242),(30,110,200),(240,240,242),(30,110,200))): p.d.pieslice(p._([x-72,y-72,x+72,y+72]),i*90,i*90+90,fill=cc)
        p.a(x,y,76,0,360,m,5); [p.t(x+dx,y+dy,t,30,(240,240,242),1) for t,dx,dy in(('B',-62,-76),('M',0,-97),('W',62,-76))]
    elif b=='mercedes':
        p.a(x,y,118,0,360,m,12)
        for i in range(3):
            a=math.radians(-90+i*120); n=(math.cos(a+1.57)*13,math.sin(a+1.57)*13); t=(x+math.cos(a)*112,y+math.sin(a)*112); p.p([t,(x+n[0],y+n[1]),(x,y)],m); p.p([t,(x-n[0],y-n[1]),(x,y)],d)
    elif b=='mitsubishi':
        for i in range(3):
            a=math.radians(-90+i*120); s=62; u=(math.cos(a),math.sin(a)); n=(-u[1],u[0]); p.p([(x,y),(x+u[0]*s*.86+n[0]*s*.5,y+u[1]*s*.86+n[1]*s*.5),(x+u[0]*s*1.72,y+u[1]*s*1.72),(x+u[0]*s*.86-n[0]*s*.5,y+u[1]*s*.86-n[1]*s*.5)],(200,22,28))
    elif b=='toyota':
        for bx,w in(((8,50,248,206),13),((86,54,170,200),12),((44,54,212,122),12)): p.d.ellipse(p._(bx),outline=m,width=w*SS)
    elif b=='kia': p.d.ellipse(p._([6,62,250,194]),fill=(150,16,22),outline=m,width=9*SS); p.t(x,y,'KIA',84,(240,240,242),1)
    elif b=='mazda': p.d.ellipse(p._([10,44,246,212]),outline=m,width=12*SS); p.l([(26,96),(84,92),(128,158),(172,92),(230,96)],m,13); p.l([(84,92),(128,140)],m,12)
    elif b=='peugeot': p.p([(128,14),(226,46),(214,170),(128,242),(42,170),(30,46)],(18,20,24)); p.l([(128,14),(226,46),(214,170),(128,242),(42,170),(30,46),(128,14)],m,8); p.p([(120,70),(170,88),(150,112),(176,130),(140,140),(150,190),(112,160),(84,176),(96,132),(76,104)],m)
    elif b=='nissan': p.a(x,y,108,195,345,m,15); p.a(x,y,108,15,165,m,15); p.r(4,102,248,52,m,4); p.t(x,y,'NISSAN',46,(16,16,18),1)
    elif b=='hyundai': p.d.ellipse(p._([8,56,248,200]),outline=m,width=12*SS); p.l([(96,78),(76,178)],m,22); p.l([(182,78),(160,178)],m,22); p.l([(84,144),(172,112)],m,16)
    elif b=='ford': p.d.ellipse(p._([6,74,250,182]),fill=(12,44,116),outline=m,width=9*SS); p.t(x,y,'Ford',72,(240,240,242),1)
    elif b=='renault':
        p.p([(128,6),(204,128),(128,250),(52,128)],m); p.p([(128,62),(168,128),(128,194),(88,128)],(0,0,0)); p.l([(128,6),(204,128)],d,4)
    elif b=='suzuki': p.p([(128,20),(226,86),(200,106),(128,66),(100,84),(228,166),(128,236),(30,170),(56,150),(128,190),(156,172),(28,90)],(206,24,30))
    elif b=='chevrolet': p.p([(4,150),(36,98),(92,98),(92,76),(164,76),(164,98),(252,98),(220,150),(164,150),(164,176),(92,176),(92,150)],(206,164,60)); p.l([(4,150),(36,98),(92,98),(92,76),(164,76),(164,98),(252,98),(220,150),(164,150),(164,176),(92,176),(92,150),(4,150)],m,7)
    elif b=='daewoo':
        for i in(-2,-1,0,1,2): p.p([(128+i*9,200),(128+i*46-9,60+abs(i)*16),(128+i*46+9,60+abs(i)*16)],m)
        p.a(128,60,150,60,120,m,10)
    elif b=='lada': p.d.ellipse(p._([40,8,216,248]),outline=m,width=12*SS); p.l([(76,150),(180,150)],m,12); p.p([(84,142),(128,54),(150,96),(172,142)],m); p.l([(128,54),(128,150)],(0,0,0),6)
    elif b=='fiat': p.c(x,y,118,(130,20,26),m,10); p.t(x,y,'FIAT',86,(236,236,240),1)
    elif b=='vw': p.a(x,y,112,0,360,m,12); p.l([(88,34),(128,116),(168,34)],m,14); p.l([(36,84),(88,212),(128,130),(168,212),(220,84)],m,14)
    elif b=='opel': p.a(x,y,104,0,360,m,14); p.p([(4,150),(150,112),(118,142),(252,106),(106,146),(138,116)],m)
    elif b=='porsche': p.p([(44,26),(212,26),(216,120),(188,190),(128,244),(68,190),(40,120)],(176,140,60)); p.p([(56,62),(200,62),(200,120),(178,180),(128,226),(78,180),(56,120)],(110,18,20)); p.p([(96,92),(160,92),(158,140),(128,172),(98,140)],(196,164,80)); p.t(x,46,'PORSCHE',30,(20,18,14),1)
    elif b=='jacword': p.d.ellipse(p._([4,66,252,190]),fill=(10,10,12),outline=m,width=13*SS); p.t(x,y,'JAC',78,(238,240,244),1)
    elif b=='jac':
        q=[(128+(92 if k%2==0 else 37)*math.sin(k*math.pi/5),128-(92 if k%2==0 else 37)*math.cos(k*math.pi/5)) for k in range(10)]; p.p(q,m)
    elif b=='cupra':
        for e in(-1,1): q=[(0,18),(30,-14),(98,-66),(112,-20),(64,40),(40,46),(58,8),(30,26),(26,84),(0,62)]; p.p([(128+e*x*.98,128+y) for x,y in q],(196,128,92))
    elif b=='ssangyong': p.a(x,y,112,100,440-20,m,13); p.a(88,128,42,60,300,m,13); p.a(168,128,42,240,480,m,13); p.l([(108,92),(148,164)],m,13); p.l([(148,92),(108,164)],m,13)
    elif b=='jeep': p.t(x,y,'Jeep',104,m,1)
    return p.done()
def gate(v):
    if v.get('s3'): return gate_s3()
    p=P(256,384,(14,14,15)); g=v['gear']; p.r(6,6,244,372,(26,26,28),16,(110,112,116),4); L=v['lit']
    if g=='man': 
        for x in(64,128,192): p.l([(x,130),(x,254)],WH,9)
        p.l([(64,192),(192,192)],WH,9)
        for t,x,y in(('1',64,100),('2',64,286),('3',128,100),('4',128,286),('5',192,100),('R',192,286)): p.t(x,y,t,40,WH if t!='R' else (240,60,50),1)
    else:
        p.r(150,40,34,300,(3,3,3),14,(90,92,96),3)
        for i,t in enumerate('PRND' if g=='sport' else ['P','R','N','D','2','L']): n=4 if g=='sport' else 6; p.t(82,66+i*(260/(n-1)),t,38,L if t=='D' else WH,1)
        if g=='sport': p.t(218,150,'+',44,WH,1); p.t(218,232,'–',44,WH,1)
    return p.done()
def row(v):   # hazard switch and its neighbours
    if v.get('s3'): return row_s3()
    p=P(640,120,(20,20,22)); L=v['lit']
    for i in range(5):
        x=10+i*126; p.r(x,10,116,100,(38,38,41) if i!=2 else (54,22,22),8,(74,74,78),2)
        if i==2: p.p([(x+58,24),(x+92,86),(x+24,86)],(220,40,30)); p.p([(x+58,42),(x+76,76),(x+40,76)],(54,22,22))
        elif i==0: heat(p,x+58,56,24,WH)
        elif i==1: p.t(x+58,58,'ESP',30,WH,1)
        elif i==3: p.t(x+58,58,'P',38,WH,1); p.a(x+58,58,30,0,360,WH,3)
        else: [p.l([(x+30,40+q*16),(x+62,40+q*16)],WH,4) for q in range(3)]; p.d.pieslice(p._([x+58,34,x+104,86]),-90,90,fill=WH)
    return p.done()
def door(v):
    p=P(384,280,(18,18,20))
    for i in range(4): x=20+(i%2)*176; y=16+(i//2)*128; p.r(x,y,164,112,(40,40,43),12,(84,84,88),3); p.r(x+52,y+26,60,42,(40,40,43),4,WH,3); p.l([(x+52,y+47),(x+112,y+47)],WH,2); p.p([(x+72,y+84),(x+92,y+84),(x+82,y+98)],WH); p.r(x+66,y+8,32,4,v['lit'],2)
    return p.done()
def keys(v,left):
    if v.get('s3'): return pod_s3(left)
    p=P(128,256,(24,24,26)); p.r(4,4,120,248,(34,34,37),26,(96,98,102),3); t=('+','–','SRC','MODE') if left else ('RES','SET','CNL','TEL')
    for i,s in enumerate(t): p.r(18,20+i*56,92,46,(46,46,50),12,(82,82,86),2); p.t(64,43+i*56,s,24 if len(s)<3 else 19,WH,1)
    return p.done()
AT=dict(badge=[640,384,256,256],left=[640,640,128,256],right=[768,640,128,256]); real={}
def panels(k,a):                                             # the drawn panels of a real dashboard, and where they are
    d=D[k]; s,at=dash_draw.layout([(q[1],q[2]) for q in d.art]); o=json.loads(json.dumps(d.d)); n={}; seen={}
    for i,(name,w,h,ops,bg,rad) in enumerate(d.art): x,y,W,H=at[i]; a and a.paste(dash_draw.draw(sys.modules[__name__],ops,w,h,W,H,bg,rad,C[k]['lit']),(x,y)); n.setdefault(name,[]).append([x,y,W,H])
    for q in o['parts']:
        if q['t'] in('art','screen'): j=seen.get(q['name'],0); seen[q['name']]=j+1; q['uv']=n[q['name']][j]; del q['name']
    for q in o['wheel']['arts']: q[0]=AT[q[0]]
    return o
for k,v in C.items():
    if k=='elantrahd': continue                              # not a car of the game any more
    if len(sys.argv)>2 and k not in sys.argv[2:]:
        if k in D: real[k]=panels(k,None)
        continue
    a=Image.new('RGB',(1024,1024)); a.paste(door(v),(0,720)); a.paste(gate(v),(640,0)); a.paste(badge(v['brand']),(640,384)); a.paste(keys(v,1),(640,640)); a.paste(keys(v,0),(768,640))
    if k in D: real[k]=panels(k,a)
    else: a.paste(radio(k,v),(0,0)); a.paste(clim(v),(0,360)); a.paste(row(v),(0,600))
    p=P(256,64,(20,20,22)); p.t(128,32,'AIRBAG' if v['btn'] or v['metal'] else v['brand'].upper(),30,(90,90,94),1); a.paste(p.done(),(384,720))
    if v.get('s3'): a.paste(air_s3(),(384,800)); a.paste(sign_s3(),(896,0))
    a.save(f'assets/cabin/{k}.webp',quality=90,method=4)
json.dump(real,open('data/dash.json','w'),separators=(',',':')); print(len(real),'real dashboards')
q=[k for k in (sys.argv[2:] or D) if k in C]; n=math.ceil(math.sqrt(len(q))); s=Image.new('RGB',(n*512,n*512)); [s.paste(Image.open(f'assets/cabin/{k}.webp').resize((512,512)),((i%n)*512,(i//n)*512)) for i,k in enumerate(q)]; s.save(sys.argv[1])
