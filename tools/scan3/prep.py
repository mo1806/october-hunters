# Before the cut: wheels off (kept for finish.py), loose lumps flat. Args: car, work folder (a.npz -> c.npz, wheel.npz)
import sys,numpy as np; from cars import CARS
c=CARS[sys.argv[1]]; D=sys.argv[2]; z=np.load(D+'/a.npz'); P,F,N,lab,C=z['P'].astype(float),z['F'].astype(np.int64),z['N'].astype(float),z['lab'],z['C']; w=c['wheel']; big=np.bincount(lab).argmax(); loose=lab!=big
sz,sy=w['src']; near=np.hypot(P[:,2]-sz,P[:,1]-sy)<.5
if w['loose']: g=(loose&near&(P[:,0]<0))[F].all(1)
else: cn=P[F].mean(1); g=(np.hypot(cn[:,2]-sz,cn[:,1]-sy)<w['rim'])&(cn[:,0]<-.62)
u,i=np.unique(F[g],return_inverse=True); W=P[u]; WF=i.reshape(-1,3)
# the wheel stands a little crooked (camber, steering): its axle is turned to lie across the car
face=W[W[:,0]<np.quantile(W[:,0],.25)] if not w['loose'] else W; ctr=(W.min(0)+W.max(0))/2; e,v=np.linalg.eigh(np.cov((face-face.mean(0)).T)); ax=v[:,0] if v[0,0]<0 else -v[:,0]; print('axle leans %.1f degrees'%np.degrees(np.arccos(abs(ax[0]))),ax.round(3))
up=np.array([0,1.,0]); up-=ax*(ax@up); up/=np.linalg.norm(up); fw=np.cross(-ax,up); R=np.stack([-ax,up,fw],0); W=(W-ctr)@R.T
if np.linalg.det(R)<0: R[2]*=-1; W[:,2]*=-1
W[:,1:]-=(W[:,1:].min(0)+W[:,1:].max(0))/2; W[:,0]-=np.quantile(W[:,0],.002); e=np.abs(W[:,1:]).max(0); W[:,1:]*=(w['scan'] if w['loose'] else w['rim'])/e; k_=.712*w['r']/w['rim']; W*=k_;   # the wheel shader draws rubber from .717 of the radius outwards
print(k_); print('wheel',len(WF),'half sizes',e.round(3),'wide',np.ptp(W[:,0]).round(3)); np.savez(D+'/wheel.npz',P=W,F=WF)
F=F[~loose[F].any(1)]
for hz,hy,r in c.get('cut',()):
    q=(np.hypot(P[:,2]-hz,P[:,1]-hy)<r)&(np.abs(P[:,0])>.50); F=F[~q[F].all(1)]
if not w['loose']: q=(np.abs(P[:,0])>.905)&(P[:,1]<.72)&(np.abs(P[:,2]+1.33)<.42); F=F[~q[F].any(1)]   # what the turned front wheels stick out
for f in c['flat']:   # points that stand above the even sheet go down onto it
    a,b,lo,hi,x0,x1=f['box']; s=(P[:,2]>a)&(P[:,2]<b)&(P[:,1]>lo)&(P[:,1]<hi)&(np.abs(P[:,0])<x1); dg=f['deg']; B=lambda q:np.stack([(q[:,0]/.5)**i*(q[:,2]-.8)**j for i in range(dg+1) for j in range(dg+1-i)],1); up_=s&(N[:,1]>.8); k=np.where(up_)[0][::7]; ok=np.ones(len(k),bool)
    for t in range(8): co=np.linalg.lstsq(B(P[k][ok]),P[k][ok][:,1],rcond=None)[0]; r=P[k][:,1]-B(P[k])@co; ok=np.abs(r)<max(.0025,np.quantile(np.abs(r),.6))
    d=P[:,1][s]-B(P[s])@co; j=np.where(s)[0]; sm=lambda t:np.clip(t,0,1)**2*(3-2*np.clip(t,0,1)); w_=sm((x1-np.abs(P[j,0]))/.05)*sm((P[j,2]-a)/.08)*sm((b-P[j,2])/.05); w_=np.where(d>.004,np.maximum(w_,.98),w_)*(np.abs(N[j,1])>-1); w_=np.where(d<-.012,0,w_); P[j,1]-=d*w_; print('sheet mm',1000*np.quantile(np.abs(r),[.5,.8,.9]).round(4),'flat',len(j))
    if f.get('new'):   # too torn to press flat: the middle of the panel is laid new, a hair under its rim
        nx,z0,z1=f['new']; cn=P[F].mean(1); F=F[~((np.abs(cn[:,0])<nx)&(cn[:,2]>z0)&(cn[:,2]<z1)&(cn[:,1]>lo))]; gx=np.linspace(-nx-.006,nx+.006,90); gz=np.linspace(z0-.006,z1+.006,180); X,Z=np.meshgrid(gx,gz); q_=np.c_[X.ravel(),np.zeros(X.size),Z.ravel()]; q_[:,1]=B(q_)@co-.0003; i=np.arange(X.size).reshape(X.shape)+len(P); g=np.concatenate([np.stack([i[:-1,:-1],i[1:,:-1],i[1:,1:]],-1).reshape(-1,3),np.stack([i[:-1,:-1],i[1:,1:],i[:-1,1:]],-1).reshape(-1,3)]); P=np.concatenate([P,q_]); C=np.concatenate([C,np.full((len(q_),3),128,C.dtype)])
        if np.cross(P[g[0,1]]-P[g[0,0]],P[g[0,2]]-P[g[0,0]])[1]<0: g=g[:,::-1]
        F=np.concatenate([F,g])
q=(P[:,1]<.13)&(np.abs(P[:,0])>.45)&(np.abs(P[:,2])<1.75)&(not w['loose']); F=F[~q[F].any(1)]
u,i=np.unique(F,return_inverse=True); P,C,F=P[u],C[u],i.reshape(-1,3); n=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); N=np.stack([sum(np.bincount(F[:,j],n[:,k],len(P)) for j in range(3)) for k in range(3)],1); N/=np.linalg.norm(N,axis=1)[:,None]+1e-20; np.savez(D+'/c.npz',P=P,F=F,N=N,C=C); print('left',len(P),len(F))
