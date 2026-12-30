# Sunny N16, last step: lightens the parts together (no gap opens), smooths the paint, draws the pictures, sets four equal wheels, writes the file for build_cars.
# Args: work folder (b.npz, wheel.npz from split.py), folder with view.py, folder with trimesh, node, meshoptimizer, output.glb
import sys,time,os,subprocess; D,VW,ST,NODE,MO,OUT=sys.argv[1:7]; sys.path[:0]=[ST,VW]; t0=time.time(); HERE=os.path.dirname(os.path.abspath(__file__))
import numpy as np; from view import *; from scipy.ndimage import gaussian_filter; from PIL import ImageDraw,ImageFont; import trimesh
def say(*a): print('%.0fs'%(time.time()-t0),*a,flush=True)
NAMES=['plastic','bodypaint','carglass','rearred','headlens','satin','glossblack','grille','frame','mirror_left','amber','reflector','heart','chrome','badge','decal']
def light(P,F,goal,err,tag):
    P.astype(np.float32).tofile(D+'/%s_p'%tag); F.astype(np.uint32).tofile(D+'/%s_f'%tag); r=subprocess.run([NODE,'--max-old-space-size=7000',HERE+'/simplify.mjs',MO,D+'/%s_p'%tag,D+'/%s_f'%tag,str(goal),str(err),'0',D+'/%s_o'%tag],capture_output=True,text=True); say(tag,r.stdout.strip(),r.stderr[-300:]); return np.fromfile(D+'/%s_o'%tag,'<u4').reshape(-1,3).astype(np.int64)
def vnorm(P,F):
    c=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); N=np.stack([sum(np.bincount(F[:,j],c[:,i],len(P)) for j in range(3)) for i in range(3)],1); return N/(np.linalg.norm(N,axis=1)[:,None]+1e-20)
z=np.load(D+'/b.npz'); P,F,K=z['P'],z['F'].astype(np.int64),z['K']
u,i=np.unique(F,return_inverse=True); P=P[u]; F=i.reshape(-1,3); n=len(P)
N=vnorm(P,F); say('normals',n)
# one corner per part at every border: the simplifier keeps both sides of such a seam together
key=F.ravel()*32+np.repeat(K,3); uk,inv=np.unique(key,return_inverse=True); V=uk//32; G=light(P[V],inv.reshape(-1,3),int(os.environ.get('GOAL',215000)),.004,'body'); KV=(uk%32).astype(int); LK=KV[G[:,0]]; LF=V[G]; say({NAMES[i]:int((LK==i).sum()) for i in range(16)})
def corners(P,F,deg=32.):   # every corner: the mean of the faces round it that look the same way, big faces count most, so narrow grooves do not dent the panels beside them
    c=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); A=np.linalg.norm(c,axis=1); U=c/(A[:,None]+1e-20); v=F.ravel(); f=np.repeat(np.arange(len(F)),3); o=np.argsort(v,kind='stable'); v=v[o]; f=f[o]; st=np.searchsorted(v,np.arange(len(P)+1)); cn=np.diff(st); out=np.zeros((len(v),3)); cs=np.cos(np.radians(deg)); me=np.arange(len(v)); base=st[v]; k=cn[v]
    for q in range(cn.max()):
        g=q<k; h=f[base[g]+q]; d=(U[h]*U[f[g]]).sum(1); w=np.clip((d-cs)/(1-cs)*2.5,0,1); out[g]+=c[h]*w[:,None]
    r=np.zeros_like(out); r[o]=out; r/=np.linalg.norm(r,axis=1)[:,None]+1e-20; return r.reshape(-1,3,3)
LP_u,LP_i=np.unique(LF,return_inverse=True); CN=corners(P[LP_u],LP_i.reshape(-1,3)); say('corner normals')
# where the full scan is one even skin the way it faces is taken from there: a few folded slivers would show as dark dots on the doors, and the walls of the panel gaps as white flakes (the gap itself is painted)
from scipy.spatial import cKDTree
MAIN=np.zeros_like(CN)
for part in (1,0,2,8):
    pv=np.unique(F[K==part])[::7 if part==1 else 1]; T_=cKDTree(P[pv]); m=np.where(LK==part)[0]; u,j=np.unique(LF[m],return_inverse=True); d,q=T_.query(P[u],64,distance_upper_bound=.022,workers=-1); ok=q<len(pv); Q=N[pv][np.minimum(q,len(pv)-1)]*ok[...,None]
    a=Q.sum(1); a/=np.linalg.norm(a,axis=1)[:,None]+1e-20
    for r in range(2): w=((Q*a[:,None]).sum(2)>.90)&ok; a=(Q*w[...,None]).sum(1); a/=np.linalg.norm(a,axis=1)[:,None]+1e-20
    even=(((Q*a[:,None]).sum(2)>.95)&ok).sum(1)>{1:.62,2:.55,8:.62}.get(part,.80)*ok.sum(1); even&=ok.sum(1)>20; j=j.reshape(-1,3); C_=CN[m]; sw=even[j]&((C_*a[j]).sum(2)<.97); C_[sw]=a[j][sw]; CN[m]=C_; MAIN[m]=a[j]; say('even skin',NAMES[part],sw.sum(),'corners set right')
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
R=700; TILE={'L':(0,0,(-2.25,2.25,.15,1.5)),'R':(0,950,(-2.25,2.25,.15,1.5)),'top':(0,1900,(-2.25,2.25,-.86,.86)),'front':(0,3110,(-.94,.94,.15,1.5)),'rear':(1320,3110,(-.94,.94,.15,1.5))}
pp=np.zeros((4096,4096,4),np.float32); pp[...,:3]=.55; pp[...,3]=1
pf=F[K==1]
def gaps(q):
    x0,y0,lim=TILE[q]; a,b,dp,sg,_=V_[q]; i,bc,zb=draw(P,pf,a,b,dp,sg,lim,R); zz=np.where(i>=0,zb,np.nan).astype(np.float32); nn=(N[pf[i]]*bc[...,None]).sum(2)[...,dp]*sg; dk=np.clip((2*gap(zz,4)-gap(zz,10)-.0005)/.0010,0,1)*(nn>.4); return .55*(1-.93*gaussian_filter(dk,.5))
import multiprocessing as mp
with mp.get_context('fork').Pool(3) as po:
    for q,v in zip(TILE,po.map(gaps,list(TILE),1)): x0,y0,_=TILE[q]; h,wd=v.shape; pp[y0:y0+h,x0:x0+wd,:3]=v[...,None]
# the name on the boot lid in chrome letters
x0,y0,lim=TILE['rear']
for a,b,c,d in ((-.52,-.335,.758,.814),(-.44,-.338,.690,.753)): pp[int(y0+(lim[3]-d)*R):int(y0+(lim[3]-c)*R),int(x0+(a-lim[0])*R):int(x0+(b-lim[0])*R),:3]=.55   # no trace of the scanned letters
for word,cx_,cy_,w_,h_ in (('SUNNY',-.425,.787,.150,.030),('1.6',-.389,.722,.062,.030)):
    f=ImageFont.truetype(FONT+'Arial Bold.ttf',200); im=Image.new('L',(1400,300),0); ImageDraw.Draw(im).text((700,150),word,font=f,fill=255,anchor='mm'); im=im.crop(im.getbbox()).resize((int(w_*R),int(h_*R)),Image.LANCZOS); im=np.asarray(im).astype(np.float32)/255; h,w=im.shape; a=int(x0+(cx_-lim[0])*R-w/2); b=int(y0+(lim[3]-cy_)*R-h/2); s=pp[b:b+h,a:a+w]; s[...,:3]=s[...,:3]*(1-im[...,None])+.86*im[...,None]; s[...,3]=1-im
Image.fromarray((pp*255).astype(np.uint8)).save(D+'/paint.png'); say('paint picture')
DT={}; dd=np.full((2048,2048,3),.03,np.float32); cur=[0,0,0]
def add(name,im,view,lim,R):
    h,w=im.shape[:2]
    if cur[0]+w>2048: cur[0]=0; cur[1]+=cur[2]+8; cur[2]=0
    dd[cur[1]:cur[1]+h,cur[0]:cur[0]+w]=im; DT[name]=(cur[0],cur[1],lim,R,view); cur[0]+=w+8; cur[2]=max(cur[2],h)
def grey(im,k=1.): l=im.mean(2,keepdims=True); return im*(1-k)+l*k
from scipy.ndimage import maximum_filter
lim=(-.54,.54,.27,.76); i,bc,zb=draw(P,F[K==7],0,1,2,-1,lim,1200); zz=np.where(i>=0,zb,-9.); k=np.clip(1.25-(maximum_filter(zz,31)-zz)/.010,0,1); k=gaussian_filter(np.where(i>=0,k,0),.7); yy_,xx_=np.mgrid[0:k.shape[0],0:k.shape[1]]; k=k*np.clip((np.hypot(xx_/1200+lim[0],lim[3]-yy_/1200-.667)-.066)/.003,0,1); add('grille',(np.array([.035,.035,.038])*(1-k[...,None])+np.array([.66,.67,.69])*k[...,None]).astype(np.float32),'front',lim,1200)
def lampart(lim,R,rounds,amber):   # a clear lens over a bright bowl: fluted ground, round mirrors with a dark rim and a bulb, the orange corner
    w,h=int(round((lim[1]-lim[0])*R)),int(round((lim[3]-lim[2])*R)); yy,xx=np.mgrid[0:h,0:w]; u=lim[0]+xx/R; v=lim[3]-yy/R; g=.36+.025*np.sin(u*700)+.16*(v-lim[2])/(lim[3]-lim[2]); im=np.dstack([g,g,g*1.03])
    for cx,cy,r in rounds:
        d=np.hypot(u-cx,v-cy)/r; q=np.clip((1.16-d)*12,0,1)[...,None]; im=im*(1-q)+.055*q; b=.42+.38*np.clip(1-d,0,1)+.22*np.cos(np.arctan2(v-cy,u-cx)*2+.6)*np.clip(d,0,1); q=np.clip((1.0-d)*14,0,1)[...,None]; im=im*(1-q)+np.dstack([b,b,b*1.02])*q; e=np.exp(-(d/.20)**2)[...,None]; im=im*(1-e)+np.array([.97,.96,.90])*e; e=np.exp(-((d-1.03)/.035)**2)[...,None]; im=im*(1-e)+.86*e
    d=np.hypot((u-amber[0])/amber[2],(v-amber[1])/amber[3]); q=np.clip((1-d)*8,0,1)[...,None]; o=(.75+.2*np.sin(u*1500))[...,None]; return np.clip(im*(1-q)+np.array([.86,.40,.05])*o*q,0,.95).astype(np.float32)
add('lampF',lampart((-.81,-.37,.575,.775),1300,((-.575,.672,.052),(-.472,.640,.037)),(-9.,.675,.030,.055)),'front',(-.81,-.37,.575,.775),1300)
add('lampS',lampart((-2.11,-1.70,.575,.775),1300,(),(-1.79,.675,.045,.055)),'L',(-2.11,-1.70,.575,.775),1300)
def red(im): l=im.max(2)*.80; r=.22+.55*np.clip(l,0,1); return np.dstack([r,np.clip(l-.62,0,1)*.7+.012,np.clip(l-.62,0,1)*.6+.014])
lim=(-.80,-.38,.61,.91); add('tailB',red(photo('rear',lim,1300,((-.85,.55,1.9),(-.3,.95,2.3)))),'rear',lim,1300)
lim=(1.94,2.18,.61,.91); add('tailS',red(photo('L',lim,1300,((-.85,.55,1.9),(-.3,.95,2.3)))),'L',lim,1300)
lim=(-.18,.18,.985,1.025); h,w=40,360; yy,xx=np.mgrid[0:h,0:w]; cell=np.clip(1.2-np.hypot((xx%20)-10,(yy%20)-10)/9,0,1); add('heart',np.dstack([.40+.45*cell,.01+.05*cell,.012+.03*cell]).astype(np.float32),'rear',lim,1000)
lim=(-.785,-.688,.445,.722); add('stick',np.clip(photo('L',lim,1600,((-.86,.4,-.82),(-.7,.75,-.65)))*1.12,0,.95),'L',lim,1600)
cur[:]=[0,cur[1]+cur[2]+8,0]; BW,BH=900,200; im=Image.new('L',(BW,BH),222); f=ImageFont.truetype(FONT+'Arial Bold.ttf',148); q=Image.new('L',(1400,300),0); ImageDraw.Draw(q).text((700,150),'NISSAN',font=f,fill=255,anchor='mm'); q=q.crop(q.getbbox()).resize((640,112),Image.LANCZOS); im.paste(14,((BW-640)//2,(BH-112)//2),q); add('word',np.repeat(np.asarray(im)[...,None].astype(np.float32)/255,3,2),'front',(0,.9,0,.2),1000)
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
from scipy.ndimage import minimum_filter
near=minimum_filter(pp[...,0],11)<.40; m=np.where(LK==1)[0]; u_=np.clip((UV[m,:,0]*4096).astype(int),0,4095); v_=np.clip(((1-UV[m,:,1])*4096).astype(int),0,4095); g=near[v_,u_]&(np.abs(MAIN[m]).sum(2)>0); C_=CN[m]; C_[g]=MAIN[m][g]; CN[m]=C_; say('corners at gaps',g.sum())
# broad panels: the scan is wavy by fractions of a millimetre and a clear coat shows it. Where a hand's width all faces one way, take the mean of it; creases stay
pv=np.unique(F[K==1])[::15]; T_=cKDTree(P[pv]); u,j=np.unique(LF[m],return_inverse=True); d,q=T_.query(P[u],110,distance_upper_bound=.055,workers=-1); ok=q<len(pv); Q=N[pv][np.minimum(q,len(pv)-1)]*ok[...,None]; j=j.reshape(-1,3); base=np.zeros((len(u),3)); np.add.at(base,j.ravel(),CN[m].reshape(-1,3)); base/=np.linalg.norm(base,axis=1)[:,None]+1e-20
w=((Q*base[:,None]).sum(2)>.93)&ok; a=(Q*w[...,None]*np.clip(1-np.where(ok,d,1.)/.055,0,1)[...,None]).sum(1); a/=np.linalg.norm(a,axis=1)[:,None]+1e-20
t=np.clip((w.sum(1)/np.maximum(ok.sum(1),1)-.70)/.20,0,1)*(ok.sum(1)>12); C_=CN[m]; tt=(t[j]*((C_*a[j]).sum(2)>.93))[...,None]; C_=C_*(1-tt)+a[j]*tt; CN[m]=C_/(np.linalg.norm(C_,axis=2)[...,None]+1e-20); say('broad panels','%.2f'%t.mean())
zc=C[...,2].mean(1); yc=C[...,1].mean(1); sd=np.abs(fn[:,0])>np.abs(fn[:,2])*1.15
put(LK==7,'grille',0); m=LK==4; put(m&~sd,'lampF',1); put(m&sd,'lampS',1); m=LK==3; put(m&~sd,'tailB',1); put(m&sd,'tailS',1); put(LK==12,'heart',0); m=LK==15; put(m&(zc<0),'stick',0)
# ---- wheels ----
w=np.load(D+'/wheel.npz'); WP,WF=w['P'].copy(),w['F'].astype(np.int64); WP-=[-.6745,.2995,-1.262]; WP*=.98; WN=vnorm(WP,WF); WG=light(WP,WF,int(os.environ.get('WGOAL',12500)),.004,'wheel'); WC=corners(WP,WG,40.); wc=WP[WG].mean(1); rr=np.hypot(wc[:,1],wc[:,2]); wh=[]
disc=(rr<.183)&(wc[:,0]>-.040)&(rr>.05)
for sx in (-1,1):
    for zz in (-1.262,1.244): M=np.array([-sx,1,1]); wh.append((WP*M+[sx*.690,.2906,zz],WC*M if sx<0 else (WC*M)[:,::-1],WG if sx<0 else WG[:,::-1]))
sc=trimesh.Scene(); pic1=Image.open(D+'/paint.png'); pic2=Image.open(D+'/detail.png').convert('RGB'); lo=min(P[:,1].min(),0.)
#            colour (screen), metal, rough, picture
MAT={'plastic':((.07,.07,.074),0,.75,None),'bodypaint':(None,.2,.32,pic1),'carglass':((.05,.06,.07),0,.05,None),'rearred':(None,0,.12,pic2),'headlens':(None,.35,.12,pic2),'satin':((.80,.81,.83),.85,.26,None),'glossblack':((.055,.055,.062),.1,.12,None),'grille':(None,.25,.30,pic2),'frame':((.10,.10,.105),.1,.30,None),'mirror_left':((.8,.82,.84),1,.04,None),'amber':((.85,.40,.06),0,.15,None),'reflector':((.80,.05,.07),0,.35,None),'heart':(None,0,.15,pic2),'chrome':((.86,.87,.88),1,.13,None),'badge':(None,.45,.25,pic2),'decal':(None,0,.2,pic2),'rim':((.07,.07,.074),.2,.34,None),'disc':((.34,.34,.35),.7,.45,None)}
def lin(c): return [((v+.055)/1.055)**2.4 if v>.04 else v/12.92 for v in c]
def give(name,v,cn,f,uvw):
    c,me,ro,pi=MAT[name]; k,first,inv=np.unique(np.c_[f.ravel(),np.round(uvw.reshape(-1,2)*1e5),np.round(cn.reshape(-1,3)*60)],axis=0,return_index=True,return_inverse=True); fv=f.ravel()[first]; m=trimesh.visual.material.PBRMaterial(name=name,metallicFactor=me,roughnessFactor=ro,alphaMode='OPAQUE',**({'baseColorTexture':pi} if pi else {'baseColorFactor':[*lin(c),1.]}))
    t=trimesh.Trimesh(v[fv],inv.reshape(-1,3),vertex_normals=cn.reshape(-1,3)[first],process=False); t.visual=trimesh.visual.TextureVisuals(uv=uvw.reshape(-1,2)[first],material=m); sc.add_geometry(t,node_name=name+str(len(sc.geometry)),geom_name=name+str(len(sc.geometry)))
for i,q in enumerate(NAMES):
    m=LK==i
    if m.any() and q!='badge': give(q,P,CN[m],LF[m],UV[m])
# ---- the badges: the scanned ones are torn, so clean ones take their place: dark plate, bright ring, bar with the name ----
def emblem(sg,cx,cy,A,B):   # sg -1 front, 1 back; A, B: half width and height
    p=P[np.unique(LF[LK==14])]; p=p[p[:,2]*sg>0]; e=np.hypot((p[:,0]-cx)/A,(p[:,1]-cy)/B); q=p[(e>.70)&(e<.98)]; M=np.c_[q[:,1]-cy,np.ones(len(q))]; k=np.ones(len(q),bool)
    for t in range(6): b=np.linalg.lstsq(M[k],q[k,2]*sg,rcond=None)[0]; k=q[:,2]*sg>M@b-.0005   # the plane through what stands out most
    n=np.array([0,-b[0]*sg,1.])*[1,sg,sg]; n/=np.linalg.norm(n); up=np.array([0,1,b[0]*sg]); up/=np.linalg.norm(up); rt=np.array([sg,0,0.]); o=np.array([cx,cy,b[1]*sg]); say('badge',sg,'lean %.1f'%np.degrees(np.arctan(b[0])),o.round(3))
    W3=lambda u,v,h: o+np.asarray(u)[...,None]*rt+np.asarray(v)[...,None]*up+np.asarray(h)[...,None]*n
    def surf(name,X,uvw=None):   # X (a,b,3) grid -> triangles that look outward, smooth
        a_,b_=X.shape[:2]; i=np.arange(a_*b_).reshape(a_,b_); f=np.concatenate([np.stack([i[:-1,:-1],i[1:,:-1],i[1:,1:]],-1).reshape(-1,3),np.stack([i[:-1,:-1],i[1:,1:],i[:-1,1:]],-1).reshape(-1,3)]); v=X.reshape(-1,3); fn_=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])
        if (fn_@n).sum()<0: f=f[:,::-1]
        give(name,v,corners(v,f,40.),f,(uvw.reshape(-1,2)[f] if uvw is not None else np.tile([.001,.999],(len(f),3,1))))
    th=np.linspace(0,2*np.pi,73)[:,None]; ph=np.linspace(-.25*np.pi,1.25*np.pi,13)[None]; w=.085*(A+B); ra,rb=A-w*.55,B-w*.55   # ring: round in section
    surf('chrome',W3((ra+w*.5*np.cos(ph))*np.cos(th),(rb+w*.5*np.cos(ph))*np.sin(th),.0035+.0042*np.sin(ph)+0*th)); t=np.array([[0,.5,1.,1.]]); surf('glossblack',W3(A*.93*t*np.cos(th),B*.93*t*np.sin(th),np.array([[.001,.001,.001,-.022]])+0*th))
    bw,bh=A*1.02,B*.215; x_=np.array([-1.,-1.,-.985,.985,1.,1.]); y_=np.array([-1.,-1.,-.93,.93,1.,1.]); hh=np.array([-.002,.0068,.0080,.0080,.0068,-.002]); X,Y=np.meshgrid(x_*bw,y_*bh); H=np.minimum(hh[None],hh[:,None]); x0,y0=DT['word'][:2]; surf('badge',W3(X,Y,H),np.stack([(x0+4+(X/bw*.5+.5)*(BW-8))/2048,1-(y0+4+(.5-Y/bh*.5)*(BH-8))/2048],-1))
emblem(-1,0.,.667,.0575,.0575); emblem(1,-.003,.911,.0455,.0355)
for v,nn,f in wh:
    for q,m in (('rim',~disc),('disc',disc)): give(q,v,nn[m],f[m],np.zeros((m.sum(),3,2)))
sc.export(OUT); say('written',sum(len(g.faces) for g in sc.geometry.values()))
