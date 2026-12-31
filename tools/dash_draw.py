# Draws the panels of tools/dash_conf.py (radio, climate, keys, screens; sizes in centimetres) and packs them into one corner of the car's picture.
import math
from PIL import Image
AREA=(640,720); FIX={'◀':'◄','▶':'►','▮':'▌'}
def pack(rects,k):                                            # shelves: tallest first
    o={}; x=y=h=0
    for i in sorted(range(len(rects)),key=lambda i:-rects[i][1]):
        w,t=max(4,round(rects[i][0]*k)),max(4,round(rects[i][1]*k))
        if w>AREA[0]: return None
        if x+w>AREA[0]: x=0; y+=h+2; h=0
        if y+t>AREA[1]: return None
        o[i]=(x,y,w,t); x+=w+2; h=max(h,t)
    return o
def layout(rects):
    k=34.0
    while not (o:=pack(rects,k)): k*=.975
    return k,o
def draw(A,op,w,h,W,H,bg,rad,L):                              # A: tools/cabin_art.py
    p=A.P(W,H,(0,0,0)); s=W/w; WH=A.WH; dim=A.dim; mix=lambda c,d:tuple(max(0,min(255,v+d)) for v in c); light=sum(bg)>240; ink=(28,28,31) if light and sum(bg)>330 else WH
    p.r(0,0,W,H,bg,0)
    if rad: p.r(.5,.5,W-1,H-1,bg,rad*s,mix(bg,16),1.2)
    def txt(x,y,t,n,c,b=1,mw=None):
        t=''.join(FIX.get(q,q) for q in t); n=max(5,n)
        if mw:
            q=A.f(n,b).getlength(t)/A.SS
            if q>mw: n=max(4,n*mw/q)
        p.t(x,y,t,n,c,b)
    def sign(x,y,r,t,c,mw):                                   # a picture or a word on a key
        if t=='tri': q=lambda k:[(x,y-r*k),(x+r*k,y+r*.8*k),(x-r*k,y+r*.8*k)]; p.p(q(1.05),(226,44,32)); p.p([(a,b+r*.08) for a,b in q(.62)],mix(bg,10)); p.p([(a,b+r*.08) for a,b in q(.36)],(226,44,32))
        elif t=='fan': A.fan(p,x,y,r,c)
        elif t=='snow': A.snow(p,x,y,r,c)
        elif t in('heat','rear'):
            p.r(x-r,y-r*.75,r*2,r*1.5,None,r*.2,c,max(1,r*.16)); [p.l([(x+k*r,y+r*.45),(x+k*r-r*.14,y+r*.1),(x+k*r+r*.14,y-r*.15),(x+k*r,y-r*.45)],c,max(1,r*.14)) for k in(-.45,0,.45)]
        elif t=='def': p.l([(x-r,y+r*.7),(x-r*.7,y-r*.6),(x,y-r*.8),(x+r*.7,y-r*.6),(x+r,y+r*.7)],c,max(1,r*.16)); [p.l([(x+k*r,y+r*.8),(x+k*r-r*.14,y+r*.3),(x+k*r+r*.14,y),(x+k*r,y-r*.4)],c,max(1,r*.14)) for k in(-.35,0,.35)]
        elif t=='face': A.face(p,x,y,r*.9,c)
        elif t=='feet': A.face(p,x,y,r*.9,c,1)
        elif t=='rec': p.a(x,y,r*.75,40,330,c,max(1,r*.18)); p.p([(x+r*.95,y-r*.55),(x+r*.3,y-r*.35),(x+r*.8,y+r*.15)],c)
        elif t=='win': p.r(x-r*.7,y-r*.8,r*1.4,r*1.2,None,r*.1,c,max(1,r*.15)); p.l([(x-r*.7,y-r*.2),(x+r*.7,y-r*.2)],c,max(1,r*.13)); p.p([(x-r*.3,y+r*.6),(x+r*.3,y+r*.6),(x,y+r)],c)
        elif t=='lamp': [p.l([(x-r,y+k*r),(x-r*.25,y+k*r)],c,max(1,r*.16)) for k in(-.5,0,.5)]; p.d.pieslice(p._([x-r*.9,y-r*.8,x+r*.9,y+r*.8]),-90,90,fill=c)
        elif t=='lock': p.r(x-r*.6,y-r*.1,r*1.2,r*.9,c,r*.1); p.a(x,y-r*.1,r*.4,180,360,c,max(1,r*.18))
        elif t=='belt': p.c(x,y-r*.6,r*.28,c); p.r(x-r*.45,y-r*.2,r*.9,r*1.1,c,r*.25); p.l([(x-r*.4,y-r*.1),(x+r*.4,y+r*.8)],mix(bg,10),max(1,r*.2))
        elif t: txt(x,y,t,r*(1.9 if len(t)<2 else 1.45),c,1,mw)
    def key(x,y,kw,kh,t,m=None):
        m=m or (mix(bg,-20) if light else mix(bg,17)); p.r(x,y,kw,kh,(6,6,7),.18*s); p.r(x+.07*s,y+.07*s,kw-.14*s,kh-.14*s,m,.16*s,mix(m,20),1); p.l([(x+.2*s,y+.13*s),(x+kw-.2*s,y+.13*s)],mix(m,30),1); sign(x+kw/2,y+kh/2,min(kh*.33,kw*.36,.62*s),t,ink,kw*.86)
    for o in op:
        a=o[0]; q=[v*s if isinstance(v,(int,float)) else v for v in o[1:]]
        if a=='lcd':
            x,y,lw,lh,t=q; p.r(x,y,lw,lh,(3,3,4),.2*s); p.r(x+.1*s,y+.1*s,lw-.2*s,lh-.2*s,dim(L,.17),.14*s); n=lh*.62
            if lh>2.9*s:                                      # a big one: the station, the clock and a line of small signs under it
                txt(x+lw*.36,y+lh*.38,t,lh*.42,L,1,lw*.62); txt(x+lw*.84,y+lh*.30,'12:47',lh*.22,L,1,lw*.26); txt(x+lw*.84,y+lh*.60,'21°C',lh*.2,L,1,lw*.26); p.l([(x+lw*.05,y+lh*.70),(x+lw*.95,y+lh*.70)],dim(L,.5),1); [p.r(x+lw*(.07+i*.047),y+lh*(.92-.03*(i%4+1)),lw*.03,lh*.03*(i%4+1),dim(L,.8),0) for i in range(12)]; txt(x+lw*.8,y+lh*.84,'ST  RDS',lh*.14,L,1)
            else: txt(x+lw/2,y+lh/2,t,n,L,1,lw*.92)
        elif a=='b': key(*q[:4],q[4])
        elif a=='p':                                          # a chromed piano key
            x,y,kw,kh,t=q; p.r(x,y,kw,kh,(6,6,7),.1*s); p.r(x+.08*s,y+.08*s,kw-.16*s,kh*.80,(168,171,177),.2*s); p.r(x+.08*s,y+kh*.62,kw-.16*s,kh*.34,(108,111,117),.15*s); sign(x+kw/2,y+kh*.38,min(kh*.26,.6*s),t,(24,24,26),kw*.8)
        elif a=='g':
            x,y,gw,gh=q[:4]; n,r=o[5],o[6]; T=o[7]; cw=gw/n; ch=gh/r
            for i in range(n*r): key(x+(i%n)*cw+.05*s,y+(i//n)*ch+.05*s,cw-.1*s,ch-.1*s,T[i] if i<len(T) else '')
        elif a=='slot': x,y,lw=q; p.r(x,y,lw,.55*s,(3,3,3),.15*s,mix(bg,24),1)
        elif a=='t': txt(q[0],q[1],q[2],q[3],o[5] if len(o)>5 else ink,1)
        elif a in('k','kt'):
            x,y,r=q[:3]; p.c(x,y,r*1.14,(8,8,9),mix(bg,26),1)
            if a=='kt':
                R=r*1.32; k=o[4]
                for i in range(11):
                    g=math.radians(140+i*26); c=WH if light is False else ink
                    if k=='temp': c=(70,130,255) if i<5 else ((240,60,40) if i>5 else c)
                    p.l([(x+math.cos(g)*R,y+math.sin(g)*R),(x+math.cos(g)*R*1.09,y+math.sin(g)*R*1.09)],c,max(1,.12*s))
                if k=='fan':
                    for i in range(5): g=math.radians(150+i*60); txt(x+math.cos(g)*R*1.24,y+math.sin(g)*R*1.2,str(i),.55*s,ink)
                    A.fan(p,x,min(H-.4*s,y+R*1.12),.34*s,ink)
                elif k=='mode': [A.face(p,x+math.cos(math.radians(g))*R*1.28,y+math.sin(math.radians(g))*R*1.2,.36*s,ink,i%2) for i,g in enumerate((180,225,315,360))]; sign(x,y-R*1.22,.36*s,'def',ink,s)
        elif a=='sl':                                         # a lever that slides
            x,y,lw=q[:3]; p.r(x,y+.1*s,lw,.5*s,(4,4,4),.2*s); c=o[4]
            for i in range(20 if c in('red','blue') else 0): t=i/19; p.r(x+lw*i/20,y+.85*s,lw/20+.5,.28*s,(int(60+180*t),70,int(240-200*t)),0)
            if not c: [p.r(x+lw*(.05+i*.225),y+.85*s,.12*s,.3*s,ink,0) for i in range(5)]
            m=x+lw*{'red':.35,'blue':.6}.get(c,.2); p.r(m,y-.35*s,.8*s,1.4*s,(66,66,69),.15*s,(130,130,134),1); p.l([(m+.4*s,y-.2*s),(m+.4*s,y+.9*s)],WH,max(1,.1*s))
        elif a=='dial':                                       # the scale of an old radio
            x,y,lw,lh=q; p.r(x,y,lw,lh,dim(L,.22),.12*s,(4,4,4),1); [txt(x+lw*(.1+i*.16),y+lh*.3,t,lh*.32,L) for i,t in enumerate(('88','92','96','100','104','108'))]; [txt(x+lw*(.1+i*.16),y+lh*.74,t,lh*.32,L) for i,t in enumerate(('53','60','80','100','120','160'))]; p.l([(x+lw*.62,y+.05*s),(x+lw*.62,y+lh-.05*s)],(240,60,30),max(1.2,.14*s))
        elif a=='clock':
            x,y,r=q; p.c(x,y,r,(8,8,9),(120,120,124),.14*s); [p.l([(x+math.cos(i*.5236)*r*.76,y+math.sin(i*.5236)*r*.76),(x+math.cos(i*.5236)*r*.9,y+math.sin(i*.5236)*r*.9)],WH,max(1,.12*s)) for i in range(12)]; p.l([(x,y),(x+r*.42,y-r*.22)],WH,max(1,.2*s)); p.l([(x,y),(x-r*.62,y-r*.30)],WH,max(1,.14*s)); p.c(x,y,.18*s,WH)
        elif a=='scr': x,y,sw,sh,k=q; im=screen(A,k,sw/sh,L).resize((max(2,round(sw)),max(2,round(sh))),Image.LANCZOS); p.r(x-.12*s,y-.12*s,sw+.24*s,sh+.24*s,(2,2,3),.2*s); p.i.paste(im.resize((im.width*A.SS,im.height*A.SS),Image.LANCZOS),(round(x*A.SS),round(y*A.SS)))
    return p.done()
def screen(A,k,asp,L):                                        # what each make shows
    if k=='map': return A.radio('',{'radio':'nav','lit':L,'brand':''})
    if k=='home': return A.home()
    W=640; H=round(W/asp); WH=A.WH; p=A.P(W,H,(6,8,13)); u=H/360; g=(120,126,138)
    def top(c=(10,13,20)): p.r(0,0,W,40*u,c,0); p.t(52,20*u,'12:47',23*u,WH,1); p.t(W-50,20*u,'31°C',21*u,WH)
    def tiles(T,x0,y0,n,w,h,c,r=8):
        for i,(ic,t) in enumerate(T):
            x=x0+(i%n)*(w+10); y=y0+(i//n)*(h+10*u); p.r(x,y,w,h,c if isinstance(c,tuple) else c[i%len(c)],r); p.t(x+w/2,y+h*.40,ic,h*.40,WH,1); p.t(x+w/2,y+h*.80,t,min(20*u,h*.19),(220,222,228))
    def music(x,y,w,h,c):
        p.r(x,y,w,h,(17,20,28),8); p.r(x+14,y+14*u,h*.5,h*.5,c,6); p.t(x+14+h*.25,y+14*u+h*.25,'♫',h*.3,WH); p.t(x+30+h*.5+(w-h*.5-40)/2,y+h*.22,'Nogoum FM',24*u,WH,1); p.t(x+30+h*.5+(w-h*.5-40)/2,y+h*.42,'100.6 MHz',20*u,g); p.r(x+16,y+h*.72,w-32,5*u,(56,62,76),2); p.r(x+16,y+h*.72,(w-32)*.42,5*u,c,2); p.t(x+w/2,y+h*.87,'◄◄     ▌▌     ►►',22*u,WH)
    if k=='bmw':
        p.r(0,0,W,H,(8,12,22),0); [p.l([(0,H-i*12),(W,H*.5-i*9)],(14,24,46),5) for i in range(12)]; top()
        for i,t in enumerate(('CD / Multimedia','Radio','Telephone','Navigation','Contacts','Vehicle Info','Settings')): p.t(210,(76+i*40)*u,t,(27 if i!=3 else 31)*u,WH if i==3 else (168,176,192),1 if i==3 else 0); 
        p.r(20,(76+3*40-20)*u,384,40*u,None,6,(236,140,40),3); p.c(515,200*u,84*u,(16,26,48),(70,110,180),4); p.l([(470,230*u),(515,150*u),(560,230*u),(515,210*u),(470,230*u)],(236,140,40),7)
    elif k in('toyota','audio'):
        top(); c=(38,120,180) if k=='toyota' else tuple(int(v*.7) for v in L); m=A.radio('',{'radio':'nav','lit':L,'brand':''}).crop((60,60,500,300)); m=m.resize((round(330*A.SS),round((H-60*u)*A.SS))); 
        if k=='toyota': p.i.paste(m,(10*A.SS,round(48*u*A.SS))); music(350,48*u,280,H-60*u,c)
        else:
            p.t(W*.5,80*u,'FM  100.6',54*u,WH,1); p.t(W*.5,122*u,'Nogoum FM    ST   RDS',21*u,g)
            for i in range(6): x=18+(i%3)*204; y=(152+(i//3)*66)*u; p.r(x,y,196,58*u,c if i==1 else (28,34,48),7); p.t(x+98,y+29*u,('88.7','100.6','104.2','92.1','95.4','98.8')[i],25*u,WH,1)
            for i,t in enumerate(('FM','AM','Media','Phone','Setup')): p.r(12+i*124,300*u,116,48*u,(22,27,38),7); p.t(70+i*124,324*u,t,21*u,WH)
    elif k=='mazda':
        p.r(0,0,W,H,(9,9,11),0); p.t(W/2,H*.76,'Navigation',30*u,WH); top((9,9,11)); R=min(52,H*.17)
        for i,t in enumerate(('☎','♫','►','i','⚙')): x=W/2+(i-2)*114; y=H*.42+abs(i-2)*14*u; p.c(x,y,R*(1.18 if i==2 else .92),(120,14,20) if i==2 else (30,31,35),(200,204,210),4); p.t(x,y,{'☎':'TEL','⚙':'SET'}.get(t,t),R*(.62 if len({'☎':'TEL','⚙':'SET'}.get(t,t))>1 else 1),WH,1)
    elif k=='peugeot':
        p.r(0,0,W,H,(10,14,26),0); p.p([(0,H),(W*.55,0),(W*.75,0),(W*.3,H)],(16,28,54)); top((10,14,26)); music(150,58*u,340,H*.62,(40,110,190)); 
        for e,t in((62,'21°'),(W-62,'21°')): p.t(e,H*.42,t,54*u,WH,1); p.t(e,H*.26,'▲',26*u,L); p.t(e,H*.60,'▼',26*u,L)
        p.t(W/2,H*.90,'AUTO     A/C     ●●●○○',22*u,(170,190,220))
    elif k=='hyundai':
        p.r(0,0,W,H,(8,14,30),0); top(); tiles([('♫','Media'),('FM','Radio'),('TEL','Phone'),('MAP','Navigation'),('i','Info'),('SET','Setup')],20,58*u,3,193,(H-84*u)/2,[(26,60,120),(32,74,140),(22,52,106)])
    elif k=='renault':
        p.r(0,0,W,H,(12,16,24),0); top(); p.t(W/2,H*.30,'12:47',84*u,WH,1); p.t(W/2,H*.47,'NOGOUM FM   100.6',26*u,g); tiles([('FM','Radio'),('♫','Media'),('TEL','Phone'),('MAP','Nav'),('SET','Setting')],18,H*.60,5,113,H*.33,(26,40,64))
    elif k=='mercedes':
        p.r(0,0,W,H,(7,8,11),0); [p.a(W*.5,H*1.5,H*(.7+i*.09),180,360,(20+i*3,24+i*3,34+i*4),3) for i in range(8)]; p.t(150,24*u,'Navi   Audio',23*u,(190,194,204)); p.t(W/2+30,24*u,'Tel   Video   Vehicle',23*u,(190,194,204)); p.t(W-50,24*u,'12:47',22*u,WH,1); p.t(W/2,H*.40,'100.6 MHz',58*u,WH,1); p.t(W/2,H*.60,'Nogoum FM',30*u,(214,150,70)); p.r(60,H*.74,W-120,4*u,(60,64,76),2); p.r(60+(W-120)*.62,H*.70,5,14*u,(230,90,40),2); p.t(W/2,H*.88,'FM     Presets     Sound',22*u,g)
    elif k=='jeep':
        top((16,16,18)); music(14,52*u,W-28,H*.56,(170,24,24)); 
        for i,t in enumerate(('Radio','Media','Climate','Apps','SRT','Phone')): p.r(6+i*106,H*.80,100,H*.17,(34,35,39) if i!=4 else (130,16,20),6); p.t(56+i*106,H*.885,t,20*u,WH,1)
    elif k=='tivoli':
        top(); tiles([('FM','Radio'),('♫','Media'),('TEL','Phone'),('MAP','Navi'),('◘','Video'),('i','Info'),('SET','Setup'),('◄►','Mirror')],18,52*u,4,143,(H-76*u)/2,[(38,44,58),(120,24,26)])
    elif k=='cupra':
        p.r(0,0,W,H,(9,9,12),0); [p.l([(W*.45+i*16,H),(W*.75+i*16,0)],(40-i,20,14),4) for i in range(14)]; top((9,9,12)); m=A.radio('',{'radio':'nav','lit':(226,130,80),'brand':''}).crop((60,60,460,300)).resize((round(300*A.SS),round(H*.62*A.SS))); p.i.paste(m,(14*A.SS,round(52*u*A.SS))); music(326,52*u,300,H*.62,(178,98,62)); [p.t(70+i*126,H*.90,t,24*u,WH if i!=1 else (226,140,90),1) for i,t in enumerate(('21°','SPORT','A/C','Drive','21°'))]
    return p.done()
