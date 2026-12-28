import sys,time; S='/private/tmp/claude-501/s/204728460007/scratchpad/'; sys.path.insert(0,S+'whl/site')
import numpy as np; from PIL import Image; t0=time.time()
def say(*a): print('%.0fs'%(time.time()-t0),*a,flush=True)
z=np.load(S+'new/carens_raw.npz'); v,f,uv=z['v'],z['f'],z['uv']
T=np.asarray(Image.open(S+'new/carens_tex.png').convert('RGB')).astype(np.float32)/255; X=T.shape[0]
lo,hi=v.min(0),v.max(0); k=4.545/(hi[2]-lo[2]); v=(v-[(lo[0]+hi[0])/2,lo[1],(lo[2]+hi[2])/2])*k
# weld
q=np.round(v*20000).astype(np.int64); key=(q[:,0]+2**20)*2**42+(q[:,1]+2**20)*2**21+(q[:,2]+2**20); _,first,inv=np.unique(key,return_index=True,return_inverse=True); inv=inv.ravel(); P=v[first]; F=inv[f]; W=uv[f]; ok=(F[:,0]!=F[:,1])&(F[:,1]!=F[:,2])&(F[:,2]!=F[:,0]); F=F[ok]; W=W[ok]; n=len(P); say('welded',n,len(F),np.ptp(P,0))
def tx(u): return T[np.clip(((1-u[...,1])*X).astype(int),0,X-1),np.clip((u[...,0]*X).astype(int),0,X-1)]
class Net:
    def __init__(s,F,n):
        e=np.sort(np.vstack([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1); c=np.unique(e[:,0]*np.int64(n)+e[:,1]); s.a=c//n; s.b=c%n; s.n=n; s.d=np.maximum(np.bincount(s.a,minlength=n)+np.bincount(s.b,minlength=n),1)
    def avg(s,x):
        if x.ndim==1: return (np.bincount(s.a,x[s.b],s.n)+np.bincount(s.b,x[s.a],s.n))/s.d
        return np.stack([s.avg(x[:,i]) for i in range(x.shape[1])],1)
def vnorm(P,F):
    c=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); N=np.stack([sum(np.bincount(F[:,j],c[:,i],len(P)) for j in range(3)) for i in range(3)],1); return N/(np.linalg.norm(N,axis=1)[:,None]+1e-12)
net=Net(F,n)
C=np.zeros((n,3)); cnt=np.zeros(n)
for j in range(3):
    c=tx(W[:,j]*.8+W.mean(1)*.2)
    for i in range(3): C[:,i]+=np.bincount(F[:,j],c[:,i],n)
    cnt+=np.bincount(F[:,j],minlength=n)
C/=np.maximum(cnt,1)[:,None]; r,g,b=C.T; lum=C.mean(1); H=P[:,1].max(); ax=np.abs(P[:,0]); y=P[:,1]; zz=P[:,2]
gl=((lum<.33)&(b>r*1.25)&(b-r>.03)&(y>.92)&~((y>H-.13)&(ax>.42))).astype(float); rd=((r>.38)&(r>2.0*g)&(zz<-1.6)).astype(float)
np.savez(S+'c2/a.npz',P=P,F=F,W=W,C=C,gl=gl,rd=rd); say('saved glass',gl.mean(),'red',rd.mean())
# quick look at the raw surface: orthographic pictures with colour and with plain shading
N=vnorm(P,F)
def look(ax0,ax1,ax2,sg,name,cols,lim):
    R=700; h=P[F].mean(1); nn=N[F].mean(1); o=np.argsort(h[:,ax2]*sg); px=((P[:,ax0]-lim[0])*R).astype(int); py=((lim[3]-P[:,1])*R).astype(int); w,hh=int((lim[1]-lim[0])*R),int((lim[3]-lim[2])*R); im=np.zeros((hh,w,3),np.uint8)
    for bb in ([1/3]*3,[.7,.15,.15],[.15,.7,.15],[.15,.15,.7]):
        s=(P[F]*np.array(bb)[None,:,None]).sum(1)[o]; c=cols[F].mean(1)[o]; a=((lim[3]-s[:,1])*R).astype(int); q=((s[:,ax0]-lim[0])*R).astype(int); ok=(a>=0)&(a<hh)&(q>=0)&(q<w)&(nn[o][:,ax2]*sg>0); im[a[ok],q[ok]]=(np.clip(c[ok],0,1)*255).astype(np.uint8)
    Image.fromarray(im).save(S+'c2/'+name)
sh=np.repeat((.15+.85*np.clip(N@(np.array([.5,.6,.62])/1.0),0,1))[:,None],3,1)
look(0,1,2,1,'front_c.png',C,(-1,1,0,1.75)); look(0,1,2,1,'front_s.png',sh,(-1,1,0,1.75)); look(2,1,0,1,'side_c.png',C,(-2.3,2.3,0,1.75)); look(2,1,0,1,'side_s.png',sh,(-2.3,2.3,0,1.75)); say('done')
