# JAC S3, second step: lightens the parts together (no gap opens), smooths the paint, draws the pictures, sets four equal wheels, writes the file for build_cars.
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
# the garbled lettering on the boot lid goes flat; the right name is painted there
g=(P[:,2]>1.8)&(P[:,0]>.375)&(P[:,0]<.485)&(P[:,1]>.728)&(P[:,1]<.79); e=g&((P[:,0]<.383)|(P[:,0]>.477)|(P[:,1]<.734)|(P[:,1]>.784)); B=lambda q:np.stack([q[:,0]**i*q[:,1]**j for i in range(3) for j in range(3-i)],1); P[g,2]=B(P[g])@np.linalg.lstsq(B(P[e]),P[e,2],rcond=None)[0]
u,i=np.unique(F,return_inverse=True); P=P[u]; F=i.reshape(-1,3); n=len(P); N=vnorm(P,F); say('normals',n)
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
for part in (1,0,6,2,8):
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
R=700; TILE={'L':(0,0,(-2.18,2.18,.2,1.55)),'R':(0,950,(-2.18,2.18,.2,1.55)),'top':(0,1900,(-2.18,2.18,-.86,.86)),'front':(0,3110,(-.88,.88,.2,1.5)),'rear':(1240,3110,(-.88,.88,.2,1.5))}
pp=np.zeros((4096,4096,4),np.float32); pp[...,:3]=.55; pp[...,3]=1
pf=F[K==1]
def gaps(q):
    x0,y0,lim=TILE[q]; a,b,dp,sg,_=V_[q]; i,bc,zb=draw(P,pf,a,b,dp,sg,lim,R); zz=np.where(i>=0,zb,np.nan).astype(np.float32); nn=(N[pf[i]]*bc[...,None]).sum(2)[...,dp]*sg; dk=np.clip((2*gap(zz,4)-gap(zz,10)-.0005)/.0010,0,1)*(nn>.4); return .55*(1-.93*gaussian_filter(dk,.5))
import multiprocessing as mp
with mp.get_context('fork').Pool(3) as po:
    for q,v in zip(TILE,po.map(gaps,list(TILE),1)): x0,y0,_=TILE[q]; h,wd=v.shape; pp[y0:y0+h,x0:x0+wd,:3]=v[...,None]
# "S3" on the boot lid in chrome letters
x0,y0,lim=TILE['rear']; im=Image.new('L',(480,200),0); d=ImageDraw.Draw(im); f=ImageFont.truetype(FONT+'Arial Bold Italic.ttf',190); d.text((240,100),'S3',font=f,fill=255,anchor='mm'); im=np.asarray(im.resize((60,25),Image.LANCZOS)).astype(np.float32)/255; cx=int(x0+(.43-lim[0])*R); cy=int(y0+(lim[3]-.757)*R); s=pp[cy-12:cy+13,cx-30:cx+30]; s[...,:3]=s[...,:3]*(1-im[...,None])+.86*im[...,None]; s[...,3]=1-im
Image.fromarray((pp*255).astype(np.uint8)).save(D+'/paint.png'); say('paint picture')
DT={}; dd=np.full((2048,2048,3),.03,np.float32); cur=[0,0,0]
def add(name,im,view,lim,R):
    h,w=im.shape[:2]
    if cur[0]+w>2048: cur[0]=0; cur[1]+=cur[2]+8; cur[2]=0
    dd[cur[1]:cur[1]+h,cur[0]:cur[0]+w]=im; DT[name]=(cur[0],cur[1],lim,R,view); cur[0]+=w+8; cur[2]=max(cur[2],h)
def grey(im,k=1.): l=im.mean(2,keepdims=True); return im*(1-k)+l*k
lim=(-.52,.52,.41,.80); add('grille',np.clip(grey(photo('front',lim,1200,((-.6,.3,-2.3),(.6,.9,-1.8))),.8)*1.25,0,.8),'front',lim,1200)
lim=(-.75,-.32,.68,.86); q=photo('front',lim,1300,((-.8,.6,-2.3),(-.3,.9,-1.5))); add('lampF',np.clip(grey(q,.92)*1.5+.03,0,.9),'front',lim,1300)
lim=(-2.05,-1.60,.68,.86); q=photo('L',lim,1300,((-.8,.6,-2.3),(-.3,.9,-1.5))); add('lampS',np.clip(grey(q,.92)*1.5+.03,0,.9),'L',lim,1300)
lim=(-.76,-.62,.29,.57); add('fog',np.clip(grey(photo('front',lim,1100,((-.8,.2,-2.3),(-.55,.6,-1.7))),.9)*1.5+.03,0,.9),'front',lim,1100)
def red(im): l=im.max(2); r=.20+.62*np.clip(l,0,1); return np.dstack([r,np.clip(l-.75,0,1)*.35+.012,np.clip(l-.8,0,1)*.25+.014])
lim=(-.80,-.35,.86,1.09); add('tailB',red(photo('rear',lim,1300,((-.85,.8,1.5),(-.3,1.1,2.2)))),'rear',lim,1300)
lim=(1.50,2.12,.86,1.09); add('tailS',red(photo('L',lim,1300,((-.85,.8,1.45),(-.3,1.1,2.2)))),'L',lim,1300)
lim=(-.16,.16,1.33,1.39); add('third',np.dstack([np.full((60,320),.45),np.full((60,320),.01),np.full((60,320),.012)]).astype(np.float32),'rear',lim,1000)
lim=(-.065,.065,.27,.415); h,w=290,260; yy,xx=np.mgrid[0:h,0:w]; cell=np.clip(1.25-np.hypot((xx%26)-13,(yy%26)-13)/11,0,1); add('heart',np.dstack([.42+.5*cell,.01+.05*cell,.012+.03*cell]).astype(np.float32),'rear',lim,2000)
def badge(a,b,R=3000):
    w,h=int(2.2*a*R),int(2.2*b*R); im=Image.new('L',(w,h),int(.10*255)); d=ImageDraw.Draw(im); e=lambda k,c:d.ellipse((w/2-a*R*k,h/2-b*R*k,w/2+a*R*k,h/2+b*R*k),fill=c); e(1.05,225); e(.86,16); f=ImageFont.truetype(FONT+'Arial Bold.ttf',int(b*R*1.30)); d.text((w/2,h/2),'JAC',font=f,fill=232,anchor='mm',stroke_width=2,stroke_fill=232); return np.repeat(np.asarray(im)[...,None].astype(np.float32)/255,3,2)
cur[:]=[0,cur[1]+cur[2]+8,0]; add('bdF',badge(.099,.045)[:,::-1],'front',(-.1089,.1089,.705-.0495,.705+.0495),3000); add('bdB',badge(.079,.036),'rear',(-.0869,.0869,1.026-.0396,1.026+.0396),3000)
R2=1900; w,h=int(.6*R2),int(.12*R2); im=Image.new('L',(2400,400),0); f=ImageFont.truetype('/System/Library/Fonts/MarkerFelt.ttc',220); ImageDraw.Draw(im).text((1200,200),'LOOK AND LEARN',font=f,fill=255,anchor='mm'); im=im.crop(im.getbbox()).resize((int(.535*R2),int(.058*R2)),Image.LANCZOS); k=Image.new('L',(w,h),0); k.paste(im,((w-im.width)//2,int((1.538-1.494)*R2))); q=np.asarray(k)[...,None].astype(np.float32)/255; add('dec',.012*(1-q)+np.array([.86,.46,.16],np.float32)*q,'rear',(-.3,.3,1.418,1.538),R2)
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
put(LK==7,'grille',0); m=LK==4; put(m&(yc>.62)&~sd,'lampF',1); put(m&(yc>.62)&sd,'lampS',1); put(m&(yc<=.62),'fog',1); m=LK==3; put(m&(yc<1.2)&~sd,'tailB',1); put(m&(yc<1.2)&sd,'tailS',1); put(m&(yc>1.2),'third',0); put(LK==12,'heart',0); put((LK==14)&(zc<0),'bdF',0); put((LK==14)&(zc>0),'bdB',0); put(LK==15,'dec',0)
# ---- wheels ----
w=np.load(D+'/wheel.npz'); WP,WF=w['P'].copy(),w['F'].astype(np.int64); WP-=[(-.839-.609)/2,.3155,-1.2815]; WN=vnorm(WP,WF); WG=light(WP,WF,int(os.environ.get('WGOAL',12500)),.004,'wheel'); WC=corners(WP,WG,40.); wc=WP[WG].mean(1); rr=np.hypot(wc[:,1],wc[:,2]); wh=[]
disc=(rr<.185)&(wc[:,0]>-.052)&(rr>.05)
for sx in (-1,1):
    for zz in (-1.2815,1.2905): M=np.array([-sx,1,1]); wh.append((WP*M+[sx*.724,.3155,zz],WC*M if sx<0 else (WC*M)[:,::-1],WG if sx<0 else WG[:,::-1]))
sc=trimesh.Scene(); pic1=Image.open(D+'/paint.png'); pic2=Image.open(D+'/detail.png').convert('RGB'); lo=min(P[:,1].min(),0.)
#            colour (screen), metal, rough, picture
MAT={'plastic':((.115,.115,.12),0,.62,None),'bodypaint':(None,.2,.32,pic1),'carglass':((.05,.06,.07),0,.05,None),'rearred':(None,0,.12,pic2),'headlens':(None,.35,.12,pic2),'satin':((.80,.81,.83),.85,.26,None),'glossblack':((.055,.055,.062),.1,.12,None),'grille':(None,.25,.30,pic2),'frame':((.40,.42,.42),.55,.30,None),'mirror_left':((.8,.82,.84),1,.04,None),'amber':((.85,.40,.06),0,.15,None),'reflector':((.42,.02,.03),0,.12,None),'heart':(None,0,.15,pic2),'chrome':((.86,.87,.88),1,.13,None),'badge':(None,.7,.2,pic2),'decal':(None,0,.2,pic2),'rim':((.17,.17,.18),.6,.28,None),'disc':((.50,.50,.52),.9,.35,None)}
def lin(c): return [((v+.055)/1.055)**2.4 if v>.04 else v/12.92 for v in c]
def give(name,v,cn,f,uvw):
    c,me,ro,pi=MAT[name]; k,first,inv=np.unique(np.c_[f.ravel(),np.round(uvw.reshape(-1,2)*1e5),np.round(cn.reshape(-1,3)*60)],axis=0,return_index=True,return_inverse=True); fv=f.ravel()[first]; m=trimesh.visual.material.PBRMaterial(name=name,metallicFactor=me,roughnessFactor=ro,alphaMode='OPAQUE',**({'baseColorTexture':pi} if pi else {'baseColorFactor':[*lin(c),1.]}))
    t=trimesh.Trimesh(v[fv],inv.reshape(-1,3),vertex_normals=cn.reshape(-1,3)[first],process=False); t.visual=trimesh.visual.TextureVisuals(uv=uvw.reshape(-1,2)[first],material=m); sc.add_geometry(t,node_name=name+str(len(sc.geometry)),geom_name=name+str(len(sc.geometry)))
for i,q in enumerate(NAMES):
    m=LK==i
    if m.any(): give(q,P,CN[m],LF[m],UV[m])
for v,nn,f in wh:
    for q,m in (('rim',~disc),('disc',disc)): give(q,v,nn[m],f[m],np.zeros((m.sum(),3,2)))
sc.export(OUT); say('written',sum(len(g.faces) for g in sc.geometry.values()))
