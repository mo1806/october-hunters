# The cut: the scan along the outlines of cars.py, every triangle gets its part. Args: car, work folder (c.npz -> b.npz)
import sys,time,numpy as np; from cars import CARS; c_=CARS[sys.argv[1]]; D=sys.argv[2]; t0=time.time(); z=np.load(D+'/c.npz'); P,F,N,C=z['P'],z['F'].astype(np.int64),z['N'],z['C']
def say(*a): print('%.0fs'%(time.time()-t0),*a,flush=True)
def inside(poly,u,v):
    p=np.array(poly,float); d=np.full(len(u),9.); s=np.zeros(len(u),bool)
    for a,b in zip(p,np.roll(p,-1,0)):
        t=np.clip(((u-a[0])*(b[0]-a[0])+(v-a[1])*(b[1]-a[1]))/((b-a)@(b-a)),0,1); d=np.minimum(d,np.hypot(u-a[0]-t*(b[0]-a[0]),v-a[1]-t*(b[1]-a[1]))); q=(a[1]>v)!=(b[1]>v); s^=q&(u<(b[0]-a[0])*(v-a[1])/(b[1]-a[1]+1e-12)+a[0])
    return np.where(s,d,-d)
def fields():
    x=np.abs(P[:,0]); y=P[:,1]; z=P[:,2]; no=-.1; f={}
    for p in c_['parts']:
        b=p['box']; m=(z>b[0])&(z<b[1])&(y>b[2])&(y<b[3])&(x<b[5])&((x>b[4]) if b[4]>0 else True)
        if p['face']: k=p['face']; v=N[:,'xyz'.index(k[0])]; m&=(np.abs(v)>k[1]) if k[0]=='x' else ((v*(k[2] if len(k)>2 else 1))>k[1])
        g=np.full(len(P),no); i=np.where(m)[0]; q=[]
        if not len(i): print('EMPTY',p['n']); f[p['n']]=g; continue
        for k,u,v in (('side',z,y),('end',x,y),('top',z,x)):
            if p[k]: q.append(np.max([inside(o,u[i],v[i]) for o in p[k]],0))
        q=np.min(q,0)
        if p['sheet']:   # the smooth pane: what stands off it (wipers, a charm on the mirror) stays with the black round it
            j=i[(q>.03)][::7]; B=lambda e:np.stack([P[e,0]**a_*y[e]**b_ for a_ in range(6) for b_ in range(6-a_)],1); ok=np.ones(len(j),bool)
            for t in range(6): co=np.linalg.lstsq(B(j[ok]),z[j][ok],rcond=None)[0]; r=np.abs(B(j)@co-z[j]); ok=r<np.quantile(r,.85)
            print(p['n'],'pane mm',(1000*np.quantile(r,[.5,.85,.97])).round(1)); q=np.minimum(q,p['sheet']-np.abs(z[i]-B(i)@co))
        g[i]=np.maximum(q,no); f[p['n']]=g
    b=np.full(len(P),0.); 
    for a,e,h in c_['bottom']: b[(z>=a)&(z<e)]=h
    if 'open' in c_: f['arch']=np.where((x>.45)&(y>.1),np.maximum(np.max([r_-np.hypot(z-a,y-b) for a,b,r_ in c_['open']],0),no),no)   # one clean round edge where the wheels were cut out
    f['bot']=np.maximum(b-y,no); return f
at=fields(); at['P']=P; at['N']=N; say('fields')
def split(name):
    global F
    g=at[name].copy(); g[np.abs(g)<4e-4]=4e-4*np.sign(g[np.abs(g)<4e-4]+1e-12); at[name]=g; s=g[F]>0; k=s.sum(1); mix=((k==1)|(k==2))&(g[F].min(1)>-.07); M,sm=F[mix],s[mix]
    if not len(M): say('NOTHING',name); return
    one=np.where(sm.sum(1)==1,np.argmax(sm,1),np.argmin(sm,1)); r=np.arange(len(M)); a,b,c=M[r,one],M[r,(one+1)%3],M[r,(one+2)%3]; n0=len(g)
    key=np.concatenate([np.minimum(a,b)*n0+np.maximum(a,b),np.minimum(a,c)*n0+np.maximum(a,c)]); u,inv=np.unique(key,return_inverse=True); inv=inv.ravel(); l,h=u//n0,u%n0; t=np.clip(g[l]/(g[l]-g[h]),.03,.97)
    for q in at: v=at[q]; at[q]=np.concatenate([v,v[l]*(1-t)[:,None]+v[h]*t[:,None] if v.ndim==2 else v[l]*(1-t)+v[h]*t])
    at[name][n0:]=0; ab=n0+inv[:len(M)]; ac=n0+inv[len(M):]; F=np.concatenate([F[~mix],np.stack([a,ab,ac],1),np.stack([ab,b,c],1),np.stack([ab,c,ac],1)])
for q in [q for q in at if q not in('P','N')]: split(q)
P=at['P']; N=at['N']; m={q:at[q][F].mean(1) for q in at if q not in('P','N')}; c=P[F].mean(1); n=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); n/=np.linalg.norm(n,axis=1)[:,None]+1e-12
PARTS=['under','body']+[p['n'] for p in c_['parts']]; K=np.ones(len(F),np.int8)
K[(n[:,1]<-.8)&(m['bot']>-.025)]=0
for (hz,hy),r_ in zip(c_['hubs'],c_['arch']):   # inside the wheel openings and their lips: dull black, painted they flash like glass
    dz,dy=c[:,2]-hz,c[:,1]-hy; r=np.hypot(dz,dy); X=np.abs(c[:,0]); K[(r<r_+.03)&(X<.68)&(X>.3)&(c[:,1]<.75)]=0; K[(r<r_)&(X>.3)&(-(n[:,2]*dz+n[:,1]*dy)/(r+1e-9)>.30)&(c[:,1]>.1)]=0
if 'arch' in m: K[m['arch']>0]=0
for i,p in enumerate(PARTS[2:]): K[m[p]>0]=i+2
pipe=[i+2 for i,p in enumerate(PARTS[2:]) if p=='pipe']; K[(m['bot']>0)&~np.isin(K,pipe)]=0
if sys.argv[1]=='elantra10': K[np.isin(K,pipe)&(c[:,0]>0)]=0   # one tail pipe only
print({PARTS[i]:int((K==i).sum()) for i in range(len(PARTS))}); np.savez(D+'/b.npz',P=P,F=F,N=N,K=K); say('done')
