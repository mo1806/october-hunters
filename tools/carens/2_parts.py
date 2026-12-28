# Kia Carens, first half: takes the full scan apart into clean parts and paints a new picture for it. Args: folder with a.npz (welded scan) and carens_tex.png
import sys,time; D=sys.argv[1]
import numpy as np; from PIL import Image, ImageDraw, ImageFont, ImageFilter
t0=time.time()
def say(*a): print('%.0fs'%(time.time()-t0),*a,flush=True)
z=np.load(D+'/a.npz'); P,F,W,C,gl,rd=[z[k].astype(np.float64) if k!='F' else z[k] for k in ('P','F','W','C','gl','rd')]; n=len(P); H=P[:,1].max()
def edges(F,n):
    e=np.sort(np.vstack([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1); c=np.unique(e[:,0].astype(np.int64)*n+e[:,1]); return c//n,c%n
A,B=edges(F,n); deg=np.maximum(np.bincount(A,minlength=n)+np.bincount(B,minlength=n),1)
def avg(x): return (np.bincount(A,x[B],n)+np.bincount(B,x[A],n))/deg
def soft(x,k):
    for _ in range(k): x=.5*x+.5*avg(x)
    return x
lum=C.mean(1); x_=np.abs(P[:,0]); y_=P[:,1]; z_=P[:,2]
def inside(poly,u,v):   # signed distance to a polygon, positive inside
    p=np.array(poly); d=np.full(len(u),9.); s=np.zeros(len(u),bool)
    for a,b in zip(p,np.roll(p,-1,0)):
        t=np.clip(((u-a[0])*(b[0]-a[0])+(v-a[1])*(b[1]-a[1]))/((b-a)@(b-a)),0,1); d=np.minimum(d,np.hypot(u-a[0]-t*(b[0]-a[0]),v-a[1]-t*(b[1]-a[1]))); q=(a[1]>v)!=(b[1]>v); s^=q&(u<(b[0]-a[0])*(v-a[1])/(b[1]-a[1]+1e-12)+a[0])
    return np.where(s,d,-d)
LF=[(.557,.745),(.60,.86),(.63,.91),(.66,.95),(.70,.98),(.75,1.0),(.80,1.012),(.87,1.02),(.90,1.018),(.935,1.0),(.96,.95),(.975,.87),(.984,.79),(.985,.752)]
LS=[(1.645,1.012),(1.67,1.018),(1.75,1.012),(1.85,.99),(1.92,.962),(1.97,.93),(2.01,.895),(2.06,.82),(2.10,.75),(1.885,.75),(1.83,.795),(1.75,.885),(1.70,.935),(1.65,.985)]
GR=[(-.46,.82),(-.40,.875),(-.30,.895),(0,.907),(.30,.895),(.40,.875),(.46,.82),(.40,.74),(.32,.68),(.25,.665),(0,.644),(-.25,.665),(-.32,.68),(-.40,.74)]
FG=[(.665,.572),(.957,.572),(.945,.45),(.92,.42),(.87,.408),(.74,.408),(.70,.48)]
near=(z_>1.6)&(x_>.5)&(y_>.7)&(y_<1.05); fl=np.full(n,-.1); fl[near]=np.minimum(inside(LF,x_[near],y_[near]),inside(LS,z_[near],y_[near])+.004)
near=(z_>1.95)&(y_>.6)&(y_<.95)&(x_<.5); gr=np.full(n,-.1); gr[near]=inside(GR,P[near,0],y_[near])
near=(z_>1.9)&(y_>.38)&(y_<.6)&(x_>.6); fg=np.full(n,-.1); fg[near]=inside(FG,x_[near],y_[near])
# flat number plate holders
for g in ((x_<.312)&(y_>.443)&(y_<.602)&(z_>2.12),(x_<.312)&(y_>.838)&(y_<.992)&(z_<-1.9)):
    m=g&(x_<.30); c=np.linalg.lstsq(np.stack([np.ones(m.sum()),y_[m],P[m,0]**2],1),z_[m],rcond=None)[0]; f=c[0]+c[1]*y_+c[2]*P[:,0]**2; m=g&(np.abs(z_-f)<.035); P[m,2]=f[m]; say('plate',m.sum())
bright=soft(lum,1)
fields={'gl':soft(gl,5)-.5,'rd':soft(rd,4)-.5,'fl':fl,'gr':gr,'fg':fg,'lu':bright-.30,'ch':bright-.40}
d=np.where(fields['gl']>0,0.,9.); L=np.linalg.norm(P[A]-P[B],axis=1)
for _ in range(14): d_=d.copy(); np.minimum.at(d_,A,d[B]+L); np.minimum.at(d_,B,d[A]+L); d=d_
fields['rb']=.013-d; fields['lr']=.0055-np.abs(np.where(fl>-.05,fl,9)); say('fields')
# low light of the paint, to take the scan's own shading out of it
body=(lum>.45)&(gl<.5)&(rd<.5); w=body.astype(float); s=lum*w
for _ in range(60): s=.4*s+.6*avg(s); w=.4*w+.6*avg(w)
low=np.where(w>1e-3,s/np.maximum(w,1e-3),.7)
at={'P':P,'low':low,'lum':lum,**fields}
def split(name,where=None):   # cut every triangle where the field goes through zero
    global F,W,at
    g=at[name].copy(); g[np.abs(g)<1e-7]=1e-7; at[name]=g; s=g[F]>0; k=s.sum(1); mix=(k==1)|(k==2)
    if where is not None: mix&=where()
    M,WM,sm=F[mix],W[mix],s[mix]; one=np.where(sm.sum(1)==1,np.argmax(sm,1),np.argmin(sm,1)); r=np.arange(len(M)); i0,i1,i2=one,(one+1)%3,(one+2)%3
    a,b,c=M[r,i0],M[r,i1],M[r,i2]; wa,wb,wc=WM[r,i0],WM[r,i1],WM[r,i2]; N0=len(g)
    def cut(p,q,up,uq):
        lo,hi=np.minimum(p,q),np.maximum(p,q); u,inv=np.unique(lo.astype(np.int64)*N0+hi,return_inverse=True); inv=inv.ravel(); return lo,hi,u
    lo1,hi1=np.minimum(a,b),np.maximum(a,b); lo2,hi2=np.minimum(a,c),np.maximum(a,c); key=np.concatenate([lo1.astype(np.int64)*N0+hi1,lo2.astype(np.int64)*N0+hi2]); u,inv=np.unique(key,return_inverse=True); inv=inv.ravel(); ul,uh=u//N0,u%N0; t=g[ul]/(g[ul]-g[uh]); t=np.clip(t,.02,.98)
    for q in at: v=at[q]; at[q]=np.concatenate([v,(v[ul]*(1-t)[:,None]+v[uh]*t[:,None]) if v.ndim==2 else v[ul]*(1-t)+v[uh]*t])
    at[name][N0:]=0; ab=N0+inv[:len(M)]; ac=N0+inv[len(M):]; tb=np.where(lo1==a,t[inv[:len(M)]],1-t[inv[:len(M)]])[:,None]; tc=np.where(lo2==a,t[inv[len(M):]],1-t[inv[len(M):]])[:,None]; wab=wa*(1-tb)+wb*tb; wac=wa*(1-tc)+wc*tc
    F=np.concatenate([F[~mix],np.stack([a,ab,ac],1),np.stack([ab,b,c],1),np.stack([ab,c,ac],1)]); W=np.concatenate([W[~mix],np.stack([wa,wab,wac],1),np.stack([wab,wb,wc],1),np.stack([wab,wc,wac],1)]); say('cut',name,mix.sum(),len(F))
m=lambda q: at[q][F].mean(1)
split('gl'); split('rb',lambda:m('gl')<0); split('rd'); split('fl'); split('lr'); split('gr'); split('fg'); out=lambda:(m('gl')<0)&(m('rb')<0)&(m('rd')<0)&(m('fl')<0)&(m('gr')<0)&(m('fg')<0); split('lu',out); split('ch',lambda:(m('gr')>0)|(m('fg')>0))
P=at['P']; M=P[F].mean(1); mx,my,mz=np.abs(M[:,0]),M[:,1],M[:,2]
K=np.zeros(len(F),np.int8)                       # 0 plastic 1 paint 2 glass 3 red lamps 4 headlamps 5 chrome
K[m('lu')>0]=1; ins=(m('gr')>0)|(m('fg')>0); K[ins]=0; K[ins&(m('ch')>0)]=5; K[m('rb')>0]=0; K[m('gl')>0]=2; K[m('rd')>0]=3; K[m('fl')>0]=4; K[(m('lr')>0)&(mz>1.6)&(mx>.5)&(my>.7)]=0
hold=(mx<.312)&(((my>.443)&(my<.602)&(mz>2.12))|((my>.838)&(my<.992)&(mz<-1.9))); K[hold]=0
bf=(np.hypot(M[:,0]/.112,(my-.777)/.062)<1)&(mz>2.0); bb=(np.hypot(M[:,0]/.093,(my-1.098)/.052)<1)&(mz<-1.9); K[bf|bb]=5
wheel=np.minimum(np.hypot(my-.33,mz-1.29),np.hypot(my-.33,mz+1.375))<.36; wheel&=mx>.6
say('parts',np.bincount(K))
# ---- the new picture ----
X=4096; T=np.asarray(Image.open(D+'/carens_tex.png').convert('RGB')).astype(np.float32)/255; img=np.zeros((X,X,4),np.float32); hit=np.zeros((X,X),bool)
def word(a,b,back):   # the badge, drawn sharp: x and y from -1 to 1
    w_,h_=1200,680; im=Image.new('L',(w_,h_),0); d=ImageDraw.Draw(im); d.ellipse((0,0,w_-1,h_-1),fill=255); d.ellipse((50,44,w_-51,h_-45),fill=20); f=ImageFont.truetype(sys.argv[2],330)
    try: f.set_variation_by_axes([900])
    except Exception: pass
    b_=d.textbbox((0,0),'KIA',font=f); d.text((w_/2-(b_[0]+b_[2])/2,h_/2-(b_[1]+b_[3])/2),'KIA',font=f,fill=255); q=np.asarray(im).astype(np.float32)/255; return q[np.clip(((1-b)*.5*h_).astype(int),0,h_-1),np.clip(((a*(-1 if back else 1)+1)*.5*w_).astype(int),0,w_-1)]
e1=W[:,1]-W[:,0]; e2=W[:,2]-W[:,0]; ua=np.abs(e1[:,0]*e2[:,1]-e1[:,1]*e2[:,0])*.5*X*X; rng=np.random.default_rng(1); want=np.floor(ua*3.2+rng.random(len(ua))).astype(int)+3; ids=np.repeat(np.arange(len(F)),want); say('samples',len(ids))
for c0 in range(0,len(ids),3000000):
    t=ids[c0:c0+3000000]; q=rng.random((len(t),2)); o=q.sum(1)>1; q[o]=1-q[o]; q=np.c_[1-q.sum(1),q]; w_=W[t]; u=(w_*q[:,:,None]).sum(1); f=F[t]; p=(P[f]*q[:,:,None]).sum(1); k=K[t]; r=np.clip(((1-u[:,1])*X).astype(int),0,X-1),np.clip((u[:,0]*X).astype(int),0,X-1); c=T[r]; l=c.mean(1); lo=(at['low'][f]*q).sum(1); ax=np.abs(p[:,0]); wh=wheel[t]
    o=np.zeros((len(t),4),np.float32); dark=np.clip(l,.0,.30)*.55+.012; o[:,:3]=dark[:,None]; g=(k==1)&~wh; v=np.clip(l/np.maximum(lo,.2),0,1.02); v=np.where(v>.86,1.0,np.clip((v-.25)/.61,0,1)**1.3); o[g,:3]=(.55*v[g])[:,None]; o[g,3]=1
    o[wh,:3]=np.where(l>.34,l*.95,l*.5)[wh][:,None]
    g=k==3; o[g]=[.60,.012,.018,0]; cell=.80+.20*np.minimum(np.abs((p[:,1]/.012)%1-.5)*4,1)*np.minimum(np.abs((ax/.012)%1-.5)*4,1); o[g,:3]*=cell[g][:,None]
    g=k==5; o[g,:3]=np.clip(.62+.25*l,0,.9)[g][:,None]
    for sel,cy,a_,b_,back in ((bf[t],.777,.112,.062,False),(bb[t],1.098,.093,.052,True)):
        if sel.any(): o[sel,:3]=(.025+.80*word(p[sel,0]/a_,(p[sel,1]-cy)/b_,back))[:,None]
    g=k==4; d1=np.hypot(ax-.857,p[:,1]-.848); d2=np.hypot((ax-.768)*1.25,p[:,1]-.822); v=np.full(len(t),.66); v=np.where(d1<.060,.16,v); v=np.where(d1<.044,.80,v); v=np.where(d1<.012,.30,v); v=np.where(d2<.058,.20,v); v=np.where(d2<.044,.74,v); o[g,:3]=v[g][:,None]
    amber=g&(p[:,1]>.93)&(ax>.80)&(d1>.066); o[amber,:3]=[.80,.36,.05]
    img[r]=o; hit[r]=True
say('seen',hit.mean())
for _ in range(6):
    s=np.zeros_like(img); c=np.zeros((X,X),np.float32)
    for dy,dx in ((0,1),(0,-1),(1,0),(-1,0)): h=np.roll(hit,(dy,dx),(0,1)); s+=np.roll(img,(dy,dx),(0,1))*h[...,None]; c+=h
    g=~hit&(c>0); img[g]=s[g]/c[g][:,None]; hit|=g
Image.fromarray((np.clip(img,0,1)*255).astype(np.uint8)).save(D+'/new.png'); np.savez(D+'/b.npz',P=P,F=F,W=W,K=K,wheel=wheel); say('done')
