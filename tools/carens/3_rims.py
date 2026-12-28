# Between the halves: straightens the ragged borders between the parts, for all parts at once so no gap opens. b.npz -> d.npz
import sys,time,numpy as np; D=sys.argv[1]; t0=time.time(); z=np.load(D+'/b.npz'); P,F,W,K=z['P'].copy(),z['F'].astype(np.int64),z['W'],z['K']; n=len(P); rng=np.random.default_rng(3)
# black posts between the side windows: front edge, back edge at the foot of the glass and at its top
c=P[F].mean(1); t=(c[:,1]-1.12)/.416; side=(K==2)&(np.abs(c[:,0])>.62)&(np.abs(c[:,2])<1.6)
for a0,b0,a1,b1 in ((-.205,-.036,-.222,-.052),(-1.035,-.985,-1.052,-1.000),(-1.262,-1.200,-1.085,-1.030)): K=np.where(side&(c[:,2]>a0+(a1-a0)*t)&(c[:,2]<b0+(b1-b0)*t),0,K)
# lips of the glass that look inwards or stand across are frame, not glass: from the driver's seat they were shards
g=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); g/=np.linalg.norm(g,axis=1)[:,None]+1e-12; o=c-np.c_[0*c[:,0],0*c[:,0]+.7,c[:,2]*.5]; o/=np.linalg.norm(o,axis=1)[:,None]; lip=(K==2)&((g*o).sum(1)<.35); K=np.where(lip,0,K); print('lips',lip.sum())
# door gaps, drawn sharp: read from the depth of the scan (z, height)
from PIL import Image
M=lambda q:[(x*.002562-2.3,1.72-y*.002562) for x,y in q]
LINES=[M(q) for q in ([(1208,255),(1222,310),(1228,400),(1222,460),(1205,495),(1212,553)],[(862,255),(868,330),(867,553)],[(394,250),(402,305),(424,340),(490,405),(540,480),(560,520),(552,553)],[(552,553),(1212,553)],[(92,392),(160,398),(290,410)])]
pic=np.asarray(Image.open(D+'/new.png')).copy(); X=len(pic); i=np.where((K==1)&(np.abs(c[:,0])>.62))[0]; near=np.zeros(len(i),bool)
def far(p):
    d=np.full(len(p),9.)
    for l in LINES:
        for (z0,y0),(z1,y1) in zip(l,l[1:]): v=np.array([z1-z0,y1-y0]); q=p[:,[2,1]]-[z0,y0]; h=np.clip(q@v/(v@v),0,1); d=np.minimum(d,np.linalg.norm(q-h[:,None]*v,axis=1))
    return d
i=i[far(c[i])<.03]; t=np.repeat(i,400); q=rng.random((len(t),2)); o=q.sum(1)>1; q[o]=1-q[o]; q=np.c_[1-q.sum(1),q]; d=far((P[F[t]]*q[:,:,None]).sum(1)); u=(W[t]*q[:,:,None]).sum(1); k=np.clip((d-.0016)/.0022,0,1); g=k<1
y=np.clip(((1-u[g,1])*X).astype(int),0,X-1); x=np.clip((u[g,0]*X).astype(int),0,X-1); dark=np.full((X,X),1.); np.minimum.at(dark,(y,x),k[g]); pic[...,:3]=(pic[...,:3]*(.12+.88*dark[...,None])).astype(np.uint8); Image.fromarray(pic).save(D+'/pic.png'); print('gap texels',(dark<1).sum(),'%.0fs'%(time.time()-t0))
def borders():
    e=np.vstack([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); k=np.tile(K,3); e.sort(1); key=e[:,0]*n+e[:,1]; o=np.argsort(key,kind='stable'); key=key[o]; k=k[o]
    st=np.r_[True,key[1:]!=key[:-1]]; i=np.where(st)[0]; c=np.diff(np.r_[i,len(key)]); lo=np.minimum.reduceat(k,i); hi=np.maximum.reduceat(k,i); b=(c!=2)|(lo!=hi); q=key[i][b]; return q//n,q%n
a,b=borders(); print('border edges',len(a))
for turn in range(14):
    a,b=borders(); deg=np.bincount(a,minlength=n)+np.bincount(b,minlength=n); s=np.r_[a,b]; t=np.r_[b,a]; o=np.argsort(s,kind='stable'); s=s[o]; t=t[o]; first=np.searchsorted(s,np.arange(n)); v=np.where(deg==2)[0]; p=t[first[v]]; q=t[first[v]+1]
    d=P[q]-P[p]; L=np.linalg.norm(d,axis=1); h=np.clip(((P[v]-P[p])*d).sum(1)/np.maximum(L*L,1e-12),0,1); off=np.linalg.norm(P[v]-P[p]-d*h[:,None],axis=1)
    if turn in (2,5,8):   # first the teeth: every point goes a little towards the middle of its neighbours
        near=np.clip(.6*(.5*(P[p]+P[q])-P[v]),-.003,.003); P[v]+=near; continue
    ok=(off<.0018)&(L<.045)&(p!=q); pr=np.full(n,2.); pr[v[ok]]=rng.random(ok.sum()); w=ok&(pr[v]<pr[p])&(pr[v]<pr[q]); to=np.where(np.linalg.norm(P[v]-P[p],axis=1)<np.linalg.norm(P[v]-P[q],axis=1),p,q); m=np.arange(n); m[v[w]]=to[w]; F=m[F]
    g=(F[:,0]!=F[:,1])&(F[:,1]!=F[:,2])&(F[:,2]!=F[:,0]); F,W,K=F[g],W[g],K[g]
a,b=borders(); print('left',len(a),'triangles',len(F),'%.0fs'%(time.time()-t0)); np.savez(D+'/d.npz',P=P,F=F,W=W,K=K)
for i in range(6):
    f=np.sort(np.vstack([F[K==i][:,[0,1]],F[K==i][:,[1,2]],F[K==i][:,[2,0]]]),axis=1); c=np.unique(f[:,0]*n+f[:,1],return_counts=True)[1]; print(i,(K==i).sum(),'open',(c==1).sum(),'odd',(c>2).sum())
