# The words tools/dash_conf.py is written in. Centimetres: x from the middle (70 = door), y from the dashboard's edge (up is +).
import math
PL=(0,(46,46,49)); DK=(0,(33,33,35)); G=(5,(14,14,16)); SI=(0,(150,152,157)); SP=(0,(166,168,172)); CH=(4,(185,186,190)); WD=(6,(122,66,30)); CF=(7,(92,94,98)); LE=(1,(38,38,41)); BLK=(0,(9,9,10))
WH=(214,216,220)
def M(h): return h+[(-x,y) for x,y in reversed(h)]            # right side, top to bottom -> whole shape
def rc(cx,cy,w,h): return [(cx-w/2,cy+h/2),(cx+w/2,cy+h/2),(cx+w/2,cy-h/2),(cx-w/2,cy-h/2)]
def tr(cx,cy,wt,wb,h): return [(cx-wt/2,cy+h/2),(cx+wt/2,cy+h/2),(cx+wb/2,cy-h/2),(cx-wb/2,cy-h/2)]
def flip(p): return [(-x,y) for x,y in p][::-1]
def circ(cx,cy,r,n=28,ry=None): return [(cx+r*math.cos(i*math.tau/n),cy+(ry or r)*math.sin(i*math.tau/n)) for i in range(n)]
def R(p,r):                                                   # round corners
    o=[]
    for i in range(len(p)):
        a,b,c=p[i-1],p[i],p[(i+1)%len(p)]; la=math.dist(a,b); lc=math.dist(b,c)
        if min(la,lc)<.05: o.append(b); continue
        k=min(r,la*.48,lc*.48); q=(b[0]+(a[0]-b[0])*k/la,b[1]+(a[1]-b[1])*k/la); s=(b[0]+(c[0]-b[0])*k/lc,b[1]+(c[1]-b[1])*k/lc)
        for t in (0,.33,.67,1): o.append(tuple((1-t)**2*q[j]+2*t*(1-t)*b[j]+t*t*s[j] for j in (0,1)))
    return o
def curve(p,n=6):                                             # a smooth line through the points (x,y[,half width])
    o=[]
    for i in range(len(p)-1):
        a,b,c,d=p[max(i-1,0)],p[i],p[i+1],p[min(i+2,len(p)-1)]
        for k in range(n): t=k/n; o.append(tuple(.5*(2*b[j]+(c[j]-a[j])*t+(2*a[j]-5*b[j]+4*c[j]-d[j])*t*t+(3*b[j]-a[j]-3*c[j]+d[j])*t**3) for j in range(len(b))))
    return o+[p[-1]]
class Car:
    def __init__(s,sw=14,**k): s.d=dict(sw=sw,parts=[],**k); s.art=[]; s.conf={}; s.L=(120,190,255)
    def set(s,**k): s.conf.update(k); s.L=k.get('lit',s.L); return s
    def _(s,**k): s.d['parts'].append(k); return s
    def pl(s,p,m,l=.4,r=1,deep=1.4,fine=0,c=0): return s._(t='plate',p=[round(v,2) for q in (R(p,r) if r else p) for v in q],k=m[0],rgb=m[1],l=l,deep=deep,fine=fine,c=c)
    def con(s,p,m,l=.0,r=1.5): return s.pl(p,m,l,r,1.0,0,1)   # lies on the console: x, z from the hip point (forward is -)
    def band(s,pts,hw,m,l=.5,n=6):
        q=curve([(a[0],a[1],a[2] if len(a)>2 else hw) for a in pts],n); return s.pl([(x,y+h) for x,y,h in q]+[(x,y-h) for x,y,h in reversed(q)],m,l,0,.8)
    def line(s,pts,m,hw=.25,l=.7):                            # a thin line any way up
        u=[]; d=[]; q=curve(pts,4) if len(pts)>2 else pts
        for i,(x,y) in enumerate(q):
            a,b=q[max(i-1,0)],q[min(i+1,len(q)-1)]; L=math.dist(a,b) or 1; nx,ny=-(b[1]-a[1])/L*hw,(b[0]-a[0])/L*hw; u.append((x+nx,y+ny)); d.append((x-nx,y-ny))
        return s.pl(u+d[::-1],m,l,0,.6)
    def vent(s,p,m=PL,f=.5,n=4,up=0,l=.6,r=.8,deep=1.4): return s._(t='vent',p=[round(v,2) for q in (R(p,r) if r else p) for v in q],k=m[0],rgb=m[1],f=f,n=n,up=up,l=l,deep=deep)
    def two(s,p,*a,**k): s.vent(p,*a,**k); return s.vent(flip(p),*a,**k)
    def rv(s,x,y,r,m=SI,f=5,a=0,l=.6): return s._(t='round',x=x,y=y,r=r,k=m[0],rgb=m[1],f=f,a=a,l=l)
    def rends(s,x,y,r,m=SI,f=5): s.rv(x,y,r,m,f); return s.rv(-x,y,r,m,f)
    def kn(s,x,y,r,rgb=(34,34,37),ring=(190,190,195),l=.8,c=0): return s._(t='knob',x=x,y=y,r=r,rgb=rgb,ring=ring,l=l,c=c)
    def lid(s,x0,y0,x1,y1,handle=1,m=None):                   # the glove box: its gap and its handle
        q=[(x0,y0),(x1,y0),(x1,y1),(x0,y1),(x0,y0)]
        for a,b in zip(q,q[1:]): s.line([a,b],BLK,.12,.12)
        if handle: s.pl(rc((x0+x1)/2,y0-2.2,9,1.8),m or DK,.5,.7,.8,1)
        return s
    def pan(s,name,cx,cy,w,h,ops,bg=(22,22,24),glow=.6,l=.75,c=0,back=None,rad=.4):   # a drawn panel; knobs in it stand out
        s.art.append((name,w,h,ops,bg,rad)); s._(t='art',name=name,x=cx,y=cy,w=w,l=l+.12,glow=glow,c=c)
        if back: s.pl(rc(cx,cy,w+.5,h+.5),back,l,.5,.9,0,c)
        for o in ops:
            if o[0] in ('k','kt') and len(o)<6: s.kn(cx-w/2+o[1],cy+h/2-o[2],o[3],l=l+.1,c=c)
        return s
    def scr(s,name,x,y,w,h,ops,rim=1.0,z=-61.5,yaw=0,m=PL,glow=1.2):
        s.art.append((name,w,h,ops,(5,6,9),0)); return s._(t='screen',name=name,x=x,y=y,w=w,h=h,rim=rim,z=z,yaw=yaw,k=m[0],rgb=m[1],glow=glow)
    def wheel(s,parts,r=18.5,th=1.6,flat=0,badge=(5.2,0,2.0),btn=None,rim=LE,rim2=None):
        q=[]
        for p in parts:
            pts,m=p[0],p[1]; o=dict(p[2]) if len(p)>2 else {}; both=o.pop('both',0); rr=o.pop('r',.8)
            for z in ([pts,flip(pts)] if both else [pts]): q.append(dict(p=[round(v,2) for t in R(z,rr) for v in t],k=m[0],rgb=m[1],**o))
        a=[]
        if badge: h=parts[0][2]; a.append(['badge',0,badge[1],badge[0],round(max(q[0]['l'],h.get('l',0)+h.get('dome',0))+.12,2),0,.05,1])   # on top of the cushion
        if btn:   # x, y, width, lift, turn
            for e,n in ((-1,'left'),(1,'right')): a.append([n,e*btn[0],btn[1],btn[2],btn[3],(btn[4] if len(btn)>4 else 0)*e,.35,0])
        s.d['wheel']=dict(r=r,th=th,flat=flat,rim=rim,parts=q,arts=a,**(dict(rim2=rim2) if rim2 else {})); return s
# what wheels are made of
def hub(k,m=LE,dome=2.2,l=-.3,**o):
    p={'shield':M([(0,5.8),(6.6,5.4),(8.2,2),(7,-3),(4.2,-6.6),(0,-7.4)]),'wide':M([(0,5.6),(8.6,5),(10.2,1),(8.4,-4.6),(4.6,-7),(0,-7.2)]),'box':M([(0,5.4),(9.6,5.4),(10.4,2),(9,-6.2),(0,-6.4)]),'tri':M([(0,4.8),(8.6,4.4),(9.6,1.4),(3.6,-7.4),(0,-7.8)]),
       'peug':M([(0,4.8),(7.4,4.8),(8.8,0),(5.4,-5),(0,-5)]),'oval':circ(0,-.4,7.8,30,5.6),'round':circ(0,-.3,5.8,30),'big':circ(0,-.6,7.2,30),'bar':M([(0,2.2),(6,2.4),(7,0),(5,-2.6),(0,-2.8)])}[k]
    return (p,m,dict(dome=dome,l=l,deep=2.4,r=0 if k in('oval','round','big') else 1.6,**o))
def side(r,m=LE,hi=3.4,lo=-1.6,x=6,l=-1.0,**o): return ([(x,2.8),(r-.8,hi),(r-.6,lo),(x,-2.6)],m,dict(both=1,l=l,**o))
def pod(r,m=SI,x0=7.4,x1=None,y0=3.0,y1=-1.6,l=-.5): x1=x1 or r-3.4; return ([(x0,y0),(x1,y0-.2),(x1+.4,y1+.6),(x0+.4,y1)],m,dict(both=1,l=l,deep=.8,r=1))
def leg(r,m=SI,w0=2.6,w1=2.2,y=-5.4,l=-.8): return ([(-w0,y),(w0,y),(w1,-r+.8),(-w1,-r+.8)],m,dict(l=l,r=.4))
def vee(r,m=SI,a=2.6,b=5.6,c=2.6,d=5.4,y=-4.6,l=-.8): return ([(b,y+1.6),(d,-math.sqrt(max(1,r*r-d*d))+.6),(c,-math.sqrt(r*r-c*c)+.6),(a,y-1.6)],m,dict(both=1,l=l,r=.5))
def low4(r,m=LE,l=-1.0): return ([(5.2,-5.6),(8.4,-2.4),(r*.86,-r*.46),(r*.62,-r*.74)],m,dict(both=1,l=l,r=.6))
