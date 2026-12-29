# JAC S3, first step: cuts the light mesh along the fields and gives every triangle its part. Args: work folder (a.npz -> b.npz)
import sys,time,numpy as np; from fields import fields; D=sys.argv[1]; t0=time.time(); z=np.load(D+'/a.npz'); P,F,N,lab=z['P'].astype(float),z['F'].astype(np.int64),z['N'].astype(float),z['lab']
def say(*a): print('%.0fs'%(time.time()-t0),*a,flush=True)
# front wheels are loose pieces; the back ones hang on the body
WF=(-1.2815,.3155); wheel=lab>0; c=P[F].mean(1); wf=wheel[F].all(1); g=wf&(c[:,0]<0); u,i=np.unique(F[g],return_inverse=True); np.savez(D+'/wheel.npz',P=P[u],F=i.reshape(-1,3),N=N[u]); F=F[~wf]
at,fit=fields(P,N); at['P']=P; at['N']=N; say('fields')
def split(name,where=None):
    global F
    g=at[name].copy(); g[np.abs(g)<4e-4]=4e-4*np.sign(g[np.abs(g)<4e-4]+1e-12); at[name]=g; s=g[F]>0; k=s.sum(1); mix=((k==1)|(k==2))&(g[F].min(1)>-.07)
    if where is not None: mix&=where()
    M,sm=F[mix],s[mix]; one=np.where(sm.sum(1)==1,np.argmax(sm,1),np.argmin(sm,1)); r=np.arange(len(M)); a,b,c=M[r,one],M[r,(one+1)%3],M[r,(one+2)%3]; n0=len(g)
    key=np.concatenate([np.minimum(a,b)*n0+np.maximum(a,b),np.minimum(a,c)*n0+np.maximum(a,c)]); u,inv=np.unique(key,return_inverse=True); inv=inv.ravel(); l,h=u//n0,u%n0; t=np.clip(g[l]/(g[l]-g[h]),.03,.97)
    for q in at: v=at[q]; at[q]=np.concatenate([v,v[l]*(1-t)[:,None]+v[h]*t[:,None] if v.ndim==2 else v[l]*(1-t)+v[h]*t])
    at[name][n0:]=0; ab=n0+inv[:len(M)]; ac=n0+inv[len(M):]
    # edges cut here whose other triangle is not cut would tear: they are cut too, so 'where' must follow whole borders
    F=np.concatenate([F[~mix],np.stack([a,ab,ac],1),np.stack([ab,b,c],1),np.stack([ab,c,ac],1)]); say('cut',name,mix.sum())
ORDER=['win','ws','bw','bk','frame','roof','lamp','fog','gril','chin','clad','spoil','tail','refl','third','heart','strip','pipe','pipe2','bump','mirr','mgl','ind','hand','rail','bdg','dec']
for q in ORDER: split(q)
P=at['P']; N=at['N']; m={q:at[q][F].mean(1) for q in at if q not in('P','N')}; c=P[F].mean(1); n=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); n/=np.linalg.norm(n,axis=1)[:,None]+1e-12; ax=np.abs(c[:,0])
NAMES=['plastic','bodypaint','carglass','rearred','headlens','satin','glossblack','grille','frame','mirror_left','amber','reflector','heart','chrome','badge','decal']
K=np.ones(len(F),np.int8); on=lambda q:m[q]>0
K[(n[:,1]<-.55)&(c[:,1]<.45)]=0; K[(c[:,1]<.20)]=0
K[on('bump')]=0; K[on('clad')]=0; K[on('chin')]=6; K[on('strip')]=6; K[on('gril')]=7; K[(m['lamp']>-.011)]=0; K[on('lamp')]=4; K[(m['fog']>-.006)]=0; K[on('fog')]=4
K[on('roof')]=6; K[on('roof')&(c[:,2]<-.95)]=0; K[on('frame')]=8; K[on('win')]=2; K[on('ws')]=2; K[on('spoil')]=6; K[on('bk')&(K==1)]=0; K[on('bw')]=2; K[on('tail')]=3; K[on('refl')]=11; K[on('third')]=3; K[on('heart')]=12; K[on('pipe')&on('pipe2')]=13; K[on('pipe')&~on('pipe2')]=0
K[on('hand')]=13; K[on('rail')]=5; K[on('mirr')]=6; K[on('ind')&on('mirr')]=10; K[on('mgl')]=9; K[on('ant')]=6; K[on('bdg')]=14; K[on('dec')&(K==6)]=15
# the back wheels go; a front one takes their place
CR=(1.2905,.3155); r=np.hypot(P[:,2]-CR[0],P[:,1]-CR[1]); gone=((r<.3215)&(np.abs(P[:,0])>.585))[F].all(1); say('back wheels out',gone.sum()); np.savez(D+'/old.npz',P=P,F=F[gone]); F=F[~gone]; K=K[~gone]
print({NAMES[i]:int((K==i).sum()) for i in range(len(NAMES))}); np.savez(D+'/b.npz',P=P,F=F,N=N,K=K); say("done")
