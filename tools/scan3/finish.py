# Last step: lightens the parts together (no gap opens), smooths the paint, draws the pictures, sets four equal wheels, writes the file for build_cars. After tools/n16/finish.py.
# Args: car, work folder (b.npz, wheel.npz), folder with view.py's w/ and raw/ (JAC_WORK), node, meshoptimizer, output.glb
import sys,time,os,subprocess; CAR,D,VW,NODE,MO,OUT=sys.argv[1:7]; t0=time.time(); HERE=os.path.dirname(os.path.abspath(__file__))
import numpy as np; from view import *; from cars import CARS; from scipy.ndimage import gaussian_filter,maximum_filter,minimum_filter; from PIL import ImageDraw,ImageFont; import trimesh
c_=CARS[CAR]; PT=c_['parts']; MATS=['plastic','bodypaint']+[p['mat'] for p in PT]; TL=[None,None]+[p['tile'] for p in PT]; NP=len(MATS); PAINT=[i for i,m in enumerate(MATS) if m=='bodypaint']
def say(*a): print('%.0fs'%(time.time()-t0),*a,flush=True)
def light(P,F,goal,err,tag):
    P.astype(np.float32).tofile(D+'/%s_p'%tag); F.astype(np.uint32).tofile(D+'/%s_f'%tag); r=subprocess.run([NODE,'--max-old-space-size=7000',HERE+'/simplify.mjs',MO,D+'/%s_p'%tag,D+'/%s_f'%tag,str(goal),str(err),'0',D+'/%s_o'%tag],capture_output=True,text=True); say(tag,r.stdout.strip(),r.stderr[-300:]); return np.fromfile(D+'/%s_o'%tag,'<u4').reshape(-1,3).astype(np.int64)
def vnorm(P,F):
    c=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); N=np.stack([sum(np.bincount(F[:,j],c[:,i],len(P)) for j in range(3)) for i in range(3)],1); return N/(np.linalg.norm(N,axis=1)[:,None]+1e-20)
z=np.load(D+'/b.npz'); P,F,K=z['P'],z['F'].astype(np.int64),z['K']
for a in c_.get('drop',()): m=P[F].mean(1); q=(np.array([MATS[k] for k in range(NP)])[K]==a[0])&((m>np.array(a[1:4]))&(m<np.array(a[4:7]))).all(1); F=F[~q]; K=K[~q]; print('dropped',a[0],q.sum())   # what hung on the mirror and was scanned with the glass
u,i=np.unique(F,return_inverse=True); P=P[u]; F=i.reshape(-1,3); n=len(P)
N=vnorm(P,F); say('normals',n)
K=np.where(np.isin(K,PAINT),1,K).astype(np.int64)
key=F.ravel()*32+np.repeat(K,3); uk,inv=np.unique(key,return_inverse=True); V=uk//32; G=light(P[V],inv.reshape(-1,3),int(os.environ.get('GOAL',215000)),.004,'body'); KV=(uk%32).astype(int); LK=KV[G[:,0]]; LF=V[G]; say({MATS[i]:int((LK==i).sum()) for i in range(NP)})
def corners(P,F,deg=32.):   # every corner: the mean of the faces round it that look the same way, big faces count most, so narrow grooves do not dent the panels beside them
    c=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); A=np.linalg.norm(c,axis=1); U=c/(A[:,None]+1e-20); v=F.ravel(); f=np.repeat(np.arange(len(F)),3); o=np.argsort(v,kind='stable'); v=v[o]; f=f[o]; st=np.searchsorted(v,np.arange(len(P)+1)); cn=np.diff(st); out=np.zeros((len(v),3)); cs=np.cos(np.radians(deg)); me=np.arange(len(v)); base=st[v]; k=cn[v]
    for q in range(cn.max()):
        g=q<k; h=f[base[g]+q]; d=(U[h]*U[f[g]]).sum(1); w=np.clip((d-cs)/(1-cs)*2.5,0,1); out[g]+=c[h]*w[:,None]
    r=np.zeros_like(out); r[o]=out; r/=np.linalg.norm(r,axis=1)[:,None]+1e-20; return r.reshape(-1,3,3)
LP_u,LP_i=np.unique(LF,return_inverse=True); CN=corners(P[LP_u],LP_i.reshape(-1,3)); say('corner normals')
# where the full scan is one even skin the way it faces is taken from there: a few folded slivers would show as dark dots on the doors, and the walls of the panel gaps as white flakes (the gap itself is painted)
from scipy.spatial import cKDTree
MAIN=np.zeros_like(CN)
for part in range(NP):
    if MATS[part] not in ('bodypaint','plastic','carglass','glossblack') or not (LK==part).any(): continue
    pv=np.unique(F[K==part])[::7 if part==1 else 1]; T_=cKDTree(P[pv]); m=np.where(LK==part)[0]; u,j=np.unique(LF[m],return_inverse=True); d,q=T_.query(P[u],64,distance_upper_bound=.022,workers=-1); ok=q<len(pv); Q=N[pv][np.minimum(q,len(pv)-1)]*ok[...,None]
    a=Q.sum(1); a/=np.linalg.norm(a,axis=1)[:,None]+1e-20
    for r in range(2): w=((Q*a[:,None]).sum(2)>.90)&ok; a=(Q*w[...,None]).sum(1); a/=np.linalg.norm(a,axis=1)[:,None]+1e-20
    even=(((Q*a[:,None]).sum(2)>.95)&ok).sum(1)>{'bodypaint':.62,'carglass':.55,'glossblack':.62}.get(MATS[part],.80)*ok.sum(1); even&=ok.sum(1)>20; j=j.reshape(-1,3); C_=CN[m]; sw=even[j]&((C_*a[j]).sum(2)<.97); C_[sw]=a[j][sw]; CN[m]=C_; MAIN[m]=a[j]; say('even skin',MATS[part],sw.sum(),'corners set right')
# ---- pictures ----
def gap(z,k):   # how much deeper a point lies than what is k pixels away on both sides of it. A groove is as deep at 4 as at 10, a crease is not
    o=np.zeros_like(z)
    for u,v in ((0,1),(1,0),(.7,.7),(.7,-.7)): s=(int(round(u*k)),int(round(v*k))); q=np.minimum(np.roll(z,s,(0,1)),np.roll(z,(-s[0],-s[1]),(0,1)))-z; o=np.fmax(o,np.nan_to_num(q,nan=0.))
    return o
raw_=np.load(VW+'/a.npz'); RP,RF,RW,Ru=raw_['P'],raw_['F'],raw_['W'],raw_['u']; T=pic(0); uv3=Ru[RW]; rc=RP[RF].mean(1)
def photo(view,lim,R,box,side=0):   # the model's own colours, only triangles in the box
    a,b,dp,sg,_=V_[view]; m=np.all((rc>np.array(box[0]))&(rc<np.array(box[1])),1); i,bc,_z=draw(RP,RF[m],a,b,dp,sg,lim,R); im=colour(T,uv3[m],i,bc).astype(float)/255; im[i<0]=0.02; return im
V_=dict(globals()['V_']) if 'V_' in globals() else {'R':(2,1,0,1,0),'L':(2,1,0,-1,0),'front':(0,1,2,-1,0),'rear':(0,1,2,1,0),'top':(2,0,1,1,0)}
FONT='/System/Library/Fonts/Supplemental/'
R=640; TILE={'L':(0,0,(-2.35,2.35,.12,1.56)),'R':(0,930,(-2.35,2.35,.12,1.56)),'top':(0,1860,(-2.35,2.35,-1.,1.)),'front':(0,3150,(-1.02,1.02,.12,1.56)),'rear':(1320,3150,(-1.02,1.02,.12,1.56))}
pp=np.zeros((4096,4096,4),np.float32); pp[...,:3]=.55; pp[...,3]=1
pf=F[K==1]
def gaps(q):
    x0,y0,lim=TILE[q]; a,b,dp,sg,_=V_[q]; i,bc,zb=draw(P,pf,a,b,dp,sg,lim,R); zz=np.where(i>=0,zb,np.nan).astype(np.float32); nn=(N[pf[i]]*bc[...,None]).sum(2)[...,dp]*sg; dk=np.clip((2*gap(zz,4)-gap(zz,10)-.0005)/.0010,0,1)*(nn>.4); return .55*(1-.93*gaussian_filter(dk,.5))
import multiprocessing as mp
with mp.get_context('fork').Pool(3) as po:
    for q,v in zip(TILE,po.map(gaps,list(TILE),1)): x0,y0,_=TILE[q]; h,wd=v.shape; pp[y0:y0+h,x0:x0+wd,:3]=v[...,None]
x0,y0,lim=TILE['rear']
for a,b,c,d in c_['blank']: pp[int(y0+(lim[3]-d)*R):int(y0+(lim[3]-c)*R),int(x0+(a-lim[0])*R):int(x0+(b-lim[0])*R),:3]=.55   # no trace of the scanned letters
for word,cx_,cy_,w_,h_ in c_['words']:
    f=ImageFont.truetype(FONT+'Arial Bold.ttf',200); im=Image.new('L',(1800,300),0); ImageDraw.Draw(im).text((900,150),word,font=f,fill=255,anchor='mm'); im=im.crop(im.getbbox()).resize((int(w_*R),int(h_*R)),Image.LANCZOS); im=np.asarray(im).astype(np.float32)/255; h,w=im.shape; a=int(x0+(cx_-lim[0])*R-w/2); b=int(y0+(lim[3]-cy_)*R-h/2); s=pp[b:b+h,a:a+w]; s[...,:3]=s[...,:3]*(1-im[...,None])+.86*im[...,None]; s[...,3]=1-im
Image.fromarray((pp*255).astype(np.uint8)).save(D+'/paint.png'); say('paint picture')
DT={}; dd=np.full((2048,2048,3),.03,np.float32); cur=[0,0,0]
def add(name,im,view,lim,R):
    h,w=im.shape[:2]
    if cur[0]+w>2048: cur[0]=0; cur[1]+=cur[2]+8; cur[2]=0
    dd[cur[1]:cur[1]+h,cur[0]:cur[0]+w]=im; DT[name]=(cur[0],cur[1],lim,R,view); cur[0]+=w+8; cur[2]=max(cur[2],h)
def grey(im,k=1.): l=im.mean(2,keepdims=True); return im*(1-k)+l*k
def lampart(lim,R,rounds,amber):   # a clear lens over a bright bowl: fluted ground, round mirrors with a dark rim and a bulb, the orange corner
    w,h=int(round((lim[1]-lim[0])*R)),int(round((lim[3]-lim[2])*R)); yy,xx=np.mgrid[0:h,0:w]; u=lim[0]+xx/R; v=lim[3]-yy/R; g=.10+.012*np.sin(u*700)+.22*(v-lim[2])/(lim[3]-lim[2]); im=np.dstack([g,g,g*1.03])
    for cx,cy,r in rounds:
        d=np.hypot(u-cx,v-cy)/r; q=np.clip((1.16-d)*12,0,1)[...,None]; im=im*(1-q)+.055*q; b=.42+.38*np.clip(1-d,0,1)+.22*np.cos(np.arctan2(v-cy,u-cx)*2+.6)*np.clip(d,0,1); q=np.clip((1.0-d)*14,0,1)[...,None]; im=im*(1-q)+np.dstack([b,b,b*1.02])*q; e=np.exp(-(d/.20)**2)[...,None]; im=im*(1-e)+np.array([.97,.96,.90])*e; e=np.exp(-((d-1.03)/.035)**2)[...,None]; im=im*(1-e)+.86*e
    d=np.hypot((u-amber[0])/amber[2],(v-amber[1])/amber[3]); q=np.clip((1-d)*8,0,1)[...,None]; o=(.75+.2*np.sin(u*1500))[...,None]; return np.clip(im*(1-q)+np.array([.86,.40,.05])*o*q,0,.95).astype(np.float32)
def red(im): l=im.max(2)*.80; r=.22+.55*np.clip(l,0,1); return np.dstack([r,np.clip(l-.62,0,1)*.7+.012,np.clip(l-.62,0,1)*.6+.014])
def redart(lim,R,cl):   # red glass with fine ribs, a darker frame inside and the clear reversing lamp
    w,h=int(round((lim[1]-lim[0])*R)),int(round((lim[3]-lim[2])*R)); yy,xx=np.mgrid[0:h,0:w]; u=lim[0]+xx/R; v=lim[3]-yy/R; g=.42+.05*np.sin(v*520)+.14*np.sin((v-lim[2])/(lim[3]-lim[2])*9.4); im=np.dstack([g,g*.05,g*.06]); q=np.clip((1-np.abs((v-cl[1])/cl[3]))*4,0,1)*np.clip((1-np.abs((np.abs(u)-cl[0])/cl[2]))*6,0,1); o=.70+.10*np.sin(u*1100); return (im*(1-q[...,None])+np.dstack([o,o*.93,o*.92])*q[...,None]).astype(np.float32)
def oval(lim,R):   # the maker's blue oval
    w,h=int(round((lim[1]-lim[0])*R)),int(round((lim[3]-lim[2])*R)); im=Image.new('RGB',(w*4,h*4),(200,203,208)); d=ImageDraw.Draw(im); e=int(.055*h*4); d.ellipse((e,e,w*4-e,h*4-e),fill=(8,34,92)); e*=2; d.ellipse((e,e,w*4-e,h*4-e),outline=(205,208,214),width=max(2,h//10)); f=ImageFont.truetype(FONT+'Brush Script.ttf',int(h*4*.62)); d.text((w*2,h*2),'Ford',font=f,fill=(225,228,233),anchor='mm'); o=np.asarray(im.resize((w,h),Image.LANCZOS)).astype(np.float32)/255; return o
def depth(sel,view,lim,R,far,dark=(.03,.03,.033),bright=(.66,.67,.69)):   # what stands out bright, what lies deep dark
    a,b,dp,sg,_=V_[view]; i,bc,zb=draw(P,F[sel],a,b,dp,sg,lim,R); zz=np.where(i>=0,zb,-9.); k=np.clip(1.15-(maximum_filter(zz,int(.026*R)|1)-zz)/far,0,1); k=gaussian_filter(np.where(i>=0,k,0),.7)[...,None]; return (np.array(dark)*(1-k)+np.array(bright)*k).astype(np.float32)
if 'mesh' in TL: lim=(-.85,.85,.22,.84); add('mesh',depth(np.isin(K,[i for i,t in enumerate(TL) if t=='mesh']),'front',lim,1000,.010,(.012,.012,.013),(.055,.055,.058)),'front',lim,1000)
for t,(sg,lim,dk) in c_['emblems'].items(): add(t,depth(K==TL.index(t),'rear' if sg>0 else 'front',lim,1500,.0035,dk or (.30,.30,.31),(.86,.87,.88)),'rear' if sg>0 else 'front',lim,1500)
for t,(view,lim,box,way) in c_['photo'].items():
    r_=1000 if t in ('lampS','tail','tailS') else 1250; im=photo(view,lim,r_,box)
    if way=='red': im=red(im)
    elif way=='led': l=im.max(2,keepdims=True); im=np.clip(.05+.95*l**1.5,0,.95)*np.array([.97,.985,1.])
    elif way=='chrome': im=np.clip(grey(im,.9)*1.05,0,.92)
    elif way=='grey': im=np.clip(grey(im,.9)*1.0,.10,.92)
    elif way=='lamp': im=np.clip(im*1.05,0,.95)
    add(t,im.astype(np.float32),view,lim,r_)
for t,q in c_['drawn'].items():
    kind,view,lim=q[:3]
    if kind=='lamp': add(t,np.clip(lampart(lim,1250 if view=='front' else 1000,q[3],q[4])*1.25,0,.95).astype(np.float32),view,lim,1250 if view=='front' else 1000)
    elif kind=='red': add(t,redart(lim,1200,q[3]),view,lim,1200)
    elif kind=='leds': h,w=int((lim[3]-lim[2])*1000),int((lim[1]-lim[0])*1000); yy,xx=np.mgrid[0:h,0:w]; e=np.clip(1.2-np.hypot((xx%20)-10,(yy%20)-10)/9,0,1); add(t,np.dstack([.40+.45*e,.01+.05*e,.012+.03*e]).astype(np.float32),view,lim,1000)
    elif kind=='ford': add(t,oval(lim,2400)[:,::-1 if view=='front' else 1].copy(),view,lim,2400)
assert cur[1]+cur[2]<2048,cur
Image.fromarray((np.clip(dd,0,1)*255).astype(np.uint8)).save(D+'/detail.png'); say('detail picture',cur)
def uv(tile,X,p,mirror):   # p: corners; mirror: the drawing is of the side x<0 and serves both
    x0,y0,lim,R=tile[:4]; a,b,_,_,_=V_[tile[4]]; q=p.copy()
    if mirror: q[...,0]=-np.abs(q[...,0])
    return np.stack([(x0+(q[...,a]-lim[0])*R)/X,1-(y0+(lim[3]-q[...,b])*R)/X],-1)
fn=np.cross(P[LF[:,1]]-P[LF[:,0]],P[LF[:,2]]-P[LF[:,0]]); fn/=np.linalg.norm(fn,axis=1)[:,None]+1e-20; C=P[LF]; UV=np.zeros((len(LF),3,2)); UV[:]=(.001,.999)
bp=np.stack([-fn[:,0],fn[:,0],fn[:,1]*1.0,-fn[:,2]*.95,fn[:,2]*.95],1).argmax(1)
for i,q in enumerate(('L','R','top','front','rear')): m=(LK==1)&(bp==i); x0,y0,lim=TILE[q]; UV[m]=uv((x0,y0,lim,R,q),4096,C[m],0)
def put(m,t,mi): UV[m]=uv(DT[t],2048,C[m],mi)
# every corner in or beside a painted gap faces the way of the panel, or the lighter versions the engine makes pick a wall of the gap and shine white
near=minimum_filter(pp[...,0],11)<.40; m=np.where(LK==1)[0]; u_=np.clip((UV[m,:,0]*4096).astype(int),0,4095); v_=np.clip(((1-UV[m,:,1])*4096).astype(int),0,4095); g=near[v_,u_]&(np.abs(MAIN[m]).sum(2)>0); C_=CN[m]; C_[g]=MAIN[m][g]; CN[m]=C_; say('corners at gaps',g.sum())
# broad panels: the scan is wavy by fractions of a millimetre and a clear coat shows it. Where a hand's width all faces one way, take the mean of it; creases stay
pv=np.unique(F[K==1])[::15]; T_=cKDTree(P[pv]); u,j=np.unique(LF[m],return_inverse=True); d,q=T_.query(P[u],110,distance_upper_bound=.055,workers=-1); ok=q<len(pv); Q=N[pv][np.minimum(q,len(pv)-1)]*ok[...,None]; j=j.reshape(-1,3); base=np.zeros((len(u),3)); np.add.at(base,j.ravel(),CN[m].reshape(-1,3)); base/=np.linalg.norm(base,axis=1)[:,None]+1e-20
w=((Q*base[:,None]).sum(2)>.93)&ok; a=(Q*w[...,None]*np.clip(1-np.where(ok,d,1.)/.055,0,1)[...,None]).sum(1); a/=np.linalg.norm(a,axis=1)[:,None]+1e-20
t=np.clip((w.sum(1)/np.maximum(ok.sum(1),1)-.70)/.20,0,1)*(ok.sum(1)>12); C_=CN[m]; tt=(t[j]*((C_*a[j]).sum(2)>.93))[...,None]; C_=C_*(1-tt)+a[j]*tt; CN[m]=C_/(np.linalg.norm(C_,axis=2)[...,None]+1e-20); say('broad panels','%.2f'%t.mean())
sd=np.abs(fn[:,0])>np.abs(fn[:,2])*1.15
for i,t in enumerate(TL):
    if t is None: continue
    m=LK==i
    if t+'S' in DT: put(m&~sd,t,1); put(m&sd,t+'S',1)
    else: put(m,t,1 if DT[t][2][1]<=.03 else 0)
# ---- wheels ----
wc_=c_['wheel']; w=np.load(D+'/wheel.npz'); WP,WF=w['P'],w['F'].astype(np.int64); t_=wc_.get('widen',1.); WP[:,0]=np.where(WP[:,0]>.03,.03+(WP[:,0]-.03)*t_,WP[:,0]); WG=light(WP,WF,int(os.environ.get('WGOAL',15000)),.003,'wheel'); WC=corners(WP,WG,40.); mid=WP[WG].mean(1); rr=np.hypot(mid[:,1],mid[:,2]); k_=.712*wc_['r']/wc_['rim']; tyre=rr>wc_['rim']*k_; deep=(mid[:,0]>.075 if not wc_['loose'] else mid[:,0]>.095)&~tyre
WX=[('rimtex',WP,WC[~tyre&~deep],WG[~tyre&~deep]),('disc',WP,WC[deep],WG[deep]),]
def turned(prof,n=72):   # a profile (how far in, radius) turned round the axle
    th=np.linspace(0,2*np.pi,n+1); p=np.array(prof); X=np.stack([np.repeat(p[:,0][:,None],n+1,1),p[:,1][:,None]*np.sin(th),p[:,1][:,None]*np.cos(th)],-1); a,b=X.shape[:2]; i=np.arange(a*b).reshape(a,b); f=np.concatenate([np.stack([i[:-1,:-1],i[1:,:-1],i[1:,1:]],-1).reshape(-1,3),np.stack([i[:-1,:-1],i[1:,1:],i[:-1,1:]],-1).reshape(-1,3)]); return X.reshape(-1,3),f
if True:   # our own tyre round the scanned rim: the scanned rubber is lumpy, or grown together with the car
    a=wc_['rim']*k_; b=wc_['r']; v,f=turned([(.030,a-.012),(.010,a-.003),(.004,a+.004),(-.006,a+(b-a)*.35),(-.006,a+(b-a)*.62),(.004,b-.012),(.016,b-.003),(.034,b),(.170,b),(.188,b-.004),(.200,b-.014),(.208,b-.04),(.204,a),(.196,a-.02)]); g=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); m=v[f].mean(1); s=(g*(m-[.10,0,0])*[1,1,1]).sum()
    if s<0: f=f[:,::-1]
    WX.append(('rubber',v,corners(v,f,40.),f)); v,f=turned([(.135,.02),(.135,a-.004)]); g=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])[:,0].sum(); f=f if g<0 else f[:,::-1]; WX.append(('disc',v,corners(v,f,40.),f))
for hz,hy,r in c_.get('wells',()):   # dark linings of the wheel openings the wheels were cut out of
    th=np.linspace(-.12*np.pi,1.12*np.pi,33); v=np.array([(x_,hy+r*np.sin(t),hz+r*np.cos(t)) for x_ in (.46,.62,.775) for t in th]+[(.46,hy,hz)]); i=np.arange(99).reshape(3,33); f=np.concatenate([np.stack([i[:-1,:-1],i[1:,:-1],i[1:,1:]],-1).reshape(-1,3),np.stack([i[:-1,:-1],i[1:,1:],i[:-1,1:]],-1).reshape(-1,3)]); g=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); f=f if (g*(np.array([0,hy,hz])-v[f].mean(1))*[0,1,1]).sum()>0 else f[:,::-1]; d_=np.stack([np.full(32,99),np.arange(32),np.arange(1,33)],1); g=np.cross(v[d_[:,1]]-v[d_[:,0]],v[d_[:,2]]-v[d_[:,0]])[:,0].sum(); f=np.concatenate([f,d_ if g>0 else d_[:,::-1]])
    for s in (1,-1): WX.append(('well',v*[s,1,1],None,f if s>0 else f[:,::-1]))
sc=trimesh.Scene(); pic1=Image.open(D+'/paint.png'); pic2=Image.open(D+'/detail.png').convert('RGB'); flat=lambda q:Image.new('RGB',(8,8),tuple(int(255*v) for v in q))
#            colour (screen), metal, rough, picture. Wheels carry small pictures so that the shader leaves rim and rubber as they are here
MAT={'plastic':((.018,.018,.019),0,.75,None),'bodypaint':(None,.2,.32,pic1),'carglass':((.05,.06,.07),0,.05,None),'rearred':(None,0,.12,pic2),'headlens':(None,.35,.12,pic2),'glossblack':((.035,.035,.04),.1,.12,None),'grille':(None,.25,.30,pic2),'frame':((.05,.05,.054),.1,.30,None),'mirror_left':((.8,.82,.84),1,.04,None),'amber':((.85,.40,.06),0,.15,None),'reflector':((.62,.03,.05),0,.25,None),'heart':(None,0,.15,pic2),'chrome':((.86,.87,.88),1,.13,None),'badge':(None,.45,.22,pic2),'rimtex':(None,.75,.26,flat(wc_['color'])),'disc':(None,.4,.55,flat((.10,.10,.105))),'rubber':(None,0,.88,flat((.05,.05,.052)))}
def lin(c): return [((v+.055)/1.055)**2.4 if v>.04 else v/12.92 for v in c]
def give(name,v,cn,f,uvw):
    c,me,ro,pi=MAT[name]; k,first,inv=np.unique(np.c_[f.ravel(),np.round(uvw.reshape(-1,2)*1e5),np.round(cn.reshape(-1,3)*60)],axis=0,return_index=True,return_inverse=True); fv=f.ravel()[first]; m=trimesh.visual.material.PBRMaterial(name=name,metallicFactor=me,roughnessFactor=ro,alphaMode='OPAQUE',**({'baseColorTexture':pi} if pi else {'baseColorFactor':[*lin(c),1.]}))
    t=trimesh.Trimesh(v[fv],inv.reshape(-1,3),vertex_normals=cn.reshape(-1,3)[first],process=False); t.visual=trimesh.visual.TextureVisuals(uv=uvw.reshape(-1,2)[first],material=m); sc.add_geometry(t,node_name=name+str(len(sc.geometry)),geom_name=name+str(len(sc.geometry)))
for q in sorted(set(MATS)):
    for tx in (True,False):
        m=np.isin(LK,[i for i in range(NP) if MATS[i]==q and (TL[i] is not None)==tx and not (i>1 and i in PAINT)])
        if m.any(): give(q if tx or q!='chrome' else 'chrome',P,CN[m],LF[m],UV[m]) if not (q=='chrome' and tx) else give('badge',P,CN[m],LF[m],UV[m])
for name,v,cn,f in WX:
    if not len(f): continue
    if name=='well': give('plastic',v,corners(v,f,40.),f,np.zeros((len(f),3,2))); continue
    for sx in (-1,1):
        for hz,_ in c_['hubs']: M=np.array([-sx,1,1]); give(name,v*M+[sx*wc_['outer'],wc_['r'],hz],cn*M if sx<0 else (cn*M)[:,::-1],f if sx<0 else f[:,::-1],np.full((len(f),3,2),.5))
sc.export(OUT); say('written',sum(len(g.faces) for g in sc.geometry.values()))
