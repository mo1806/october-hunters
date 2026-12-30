# Sunny N16, the cut: the light mesh along the fields, every triangle gets its part. Args: work folder (c.npz -> b.npz)
import sys,time,numpy as np; from fields import fields; D=sys.argv[1]; t0=time.time(); z=np.load(D+'/c.npz'); P,F,N,C=z['P'],z['F'].astype(np.int64),z['N'],z['C']
def say(*a): print('%.0fs'%(time.time()-t0),*a,flush=True)
at=fields(P,N,C); at['P']=P; at['N']=N; say('fields')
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
NAMES=['plastic','bodypaint','carglass','rearred','headlens','satin','glossblack','grille','frame','mirror_left','amber','reflector','heart','chrome','badge','decal']
K=np.ones(len(F),np.int8); on=lambda q:m[q]>0
K[(n[:,1]<-.8)&(c[:,1]<.30)]=0; K[on('bot')]=0; K[(np.abs(c[:,0])<.70)&(np.abs(c[:,0])>.3)&(c[:,1]<.62)&(np.minimum(np.hypot(c[:,2]+1.262,c[:,1]-.29),np.hypot(c[:,2]-1.244,c[:,1]-.29))<.40)]=0
for hz,hr in ((-1.262,.345),(1.244,.338)):   # the lip of every wheel opening is dull black, painted it flashes like glass
    dz,dy=c[:,2]-hz,c[:,1]-.2906; r=np.hypot(dz,dy); K[(r<hr)&(np.abs(c[:,0])>.3)&(-(n[:,2]*dz+n[:,1]*dy)/(r+1e-9)>.30)&(c[:,1]>.1)]=0
for q,k in (('cowl',0),('frame',8),('win',2),('bk',8),('ws',2),('bw',2),('vent',0),('gril',7),('low',7),('plate',0),('lip',11),('strap',11),('lamp',4),('tail',3),('stick',15),('amb',10),('ind',10),('mgl',9),('red',11),('garn',13),('third',12),('fin',6),('pipe',13),('ant',6),('bdg',14)): K[on(q)]=k
print({NAMES[i]:int((K==i).sum()) for i in range(16)}); np.savez(D+'/b.npz',P=P,F=F,N=N,K=K); say('done')
