from load import *
from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components as cc
v,n,u,f=raw(); k=float(sys.argv[1])/np.ptp(v[:,0]); lo,hi=v.min(0),v.max(0)
TILT=np.radians(float(sys.argv[2])) if len(sys.argv)>2 else 0.   # a scan that stands nose up is laid flat first
if TILT:
    c_,s_=np.cos(TILT),np.sin(TILT); R_=np.array([[c_,-s_,0],[s_,c_,0],[0,0,1.]]); v=v@R_.T; n=n@R_.T; lo,hi=v.min(0),v.max(0); k=float(sys.argv[1])/np.ptp(v[:,0])
P=np.c_[(v[:,2]-(lo[2]+hi[2])/2),v[:,1]-lo[1],-(v[:,0]-(lo[0]+hi[0])/2)]*k   # game axes: nose to -z ; x = old z
N=np.c_[n[:,2],n[:,1],-n[:,0]]; T=pic(0); X=4096; C=T[np.clip((u[:,1]*X).astype(int),0,X-1),np.clip((u[:,0]*X).astype(int),0,X-1)]
q=np.round(P*1e5).astype(np.int64)+2**20; key=(q[:,0]<<42)+(q[:,1]<<21)+q[:,2]; _,first,inv=np.unique(key,return_index=True,return_inverse=True); inv=inv.ravel(); F=inv[f]; ok=(F[:,0]!=F[:,1])&(F[:,1]!=F[:,2])&(F[:,2]!=F[:,0]); F=F[ok]; W=f[ok]; m=len(first)
_,l=cc(coo_matrix((np.ones(len(F)*2),(np.r_[F[:,0],F[:,1]],np.r_[F[:,1],F[:,2]])),(m,m)),False); cnt=np.bincount(l[F[:,0]]); Q=P[first]
o=np.argsort(-cnt); print('welded',m,'parts',len(cnt))
for i in o[:45]:
    g=l==i; print(i,cnt[i],Q[g].min(0).round(3),Q[g].max(0).round(3))
e=np.sort(np.vstack([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1); c=np.unique(e[:,0]*m+e[:,1],return_counts=True)[1]; print('open',(c==1).sum(),'odd',(c>2).sum())
np.savez(S+'w/a.npz',P=Q,F=F,W=W,u=u,N=N[first],C=C[first],lab=l)
