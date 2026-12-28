# Second half: lightens every part by itself (borders kept), takes the shading of the full scan, writes the file for build_cars. Args: folder, folder with trimesh and pymeshlab, output.glb
import sys,time; D=sys.argv[1]; sys.path.insert(0,sys.argv[2])
import numpy as np; from concurrent.futures import ProcessPoolExecutor
NAMES=['plastic','bodypaint','carglass','rearred','headlens','chrome']; GOAL=[52000,120000,13000,5000,12000,13000]
def light(i):
    z=np.load(D+'/d.npz'); g=z['K']==i; same=clean(z,g) if i==0 else np.full(g.sum(),i==2); a=plain(i,same) if same.sum()>1000 else None; b=drawn(i,~same,24000 if i==0 else GOAL[i]) if (~same).sum()>50 else None
    both=[q for q in (a,b) if q]; at=np.cumsum([0]+[len(q[0]) for q in both]); return i,np.vstack([q[0] for q in both]),np.vstack([q[1]+at[k] for k,q in enumerate(both)]),np.vstack([q[2] for q in both])
DOT=np.array([0.45898,0.94727])   # an even dark spot of the picture
def clean(z,g):   # the dark plastic; only the rims keep the picture
    c=z['P'][z['F'][g]].mean(1); rim=np.zeros(len(c),bool)
    for ax in (1.288,-1.375): rim|=(np.hypot(c[:,2]-ax,c[:,1]-.318)<.262)&(np.abs(c[:,0])>.6)
    return ~rim
def plain(i,g2):   # one colour all over: only the form counts
    import pymeshlab as ml
    z=np.load(D+'/d.npz'); P,F,W=z['P'],z['F'],z['W']; g=np.where(z['K']==i)[0]; w=W[g][g2]; g=g[g2]; u,inv=np.unique(F[g],return_inverse=True); m=ml.MeshSet(verbose=False); m.add_mesh(ml.Mesh(vertex_matrix=P[u],face_matrix=inv.reshape(-1,3)))
    m.meshing_decimation_quadric_edge_collapse(targetfacenum=int(38000 if i==0 else GOAL[i]),qualitythr=.4,preserveboundary=True,boundaryweight=4.0,optimalplacement=True,preservenormal=True,planarquadric=True)
    q=m.mesh(0); f=q.face_matrix(); return q.vertex_matrix(),f,np.tile(DOT,(len(f),3,1))
def drawn(i,g2,goal):
    import pymeshlab as ml,os
    z=np.load(D+'/d.npz'); P,F,W,K,N=z['P'],z['F'],z['W'],z['K'],np.load(D+'/n.npy'); g=np.where(K==i)[0][g2]; f=F[g]; w=W[g]; u,inv=np.unique(f,return_inverse=True); f=inv.reshape(-1,3); m=ml.MeshSet(verbose=False)
    from PIL import Image; o=D+'/part%d'%i; Image.new('RGB',(8,8)).save(o+'.png'); open(o+'.mtl','w').write('newmtl a\nmap_Kd part%d.png\n'%i)   # only a file with a picture is accepted here
    with open(o+'.obj','w') as h:
        h.write('mtllib part%d.mtl\nusemtl a\n'%i); np.savetxt(h,P[u],'v %.6f %.6f %.6f'); np.savetxt(h,w.reshape(-1,2),'vt %.6f %.6f'); k=np.arange(1,len(f)*3+1).reshape(-1,3); np.savetxt(h,np.stack([f[:,0]+1,k[:,0],f[:,1]+1,k[:,1],f[:,2]+1,k[:,2]],1),'f %d/%d %d/%d %d/%d')
    m.load_new_mesh(o+'.obj')
    m.meshing_decimation_quadric_edge_collapse_with_texture(targetfacenum=max(int(goal),200),qualitythr=.4,extratcoordw=1.0,preserveboundary=True,boundaryweight=6.0,optimalplacement=True,preservenormal=True)
    q=m.mesh(0); [os.remove(o+e) for e in ('.png','.mtl','.obj')]; return q.vertex_matrix(),q.face_matrix(),q.wedge_tex_coord_matrix().reshape(-1,3,2)
if __name__=='__main__':
    t0=time.time(); z=np.load(D+'/d.npz'); P,F=z['P'],z['F']; n=len(P); c=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); N=np.stack([sum(np.bincount(F[:,j],c[:,i],n) for j in range(3)) for i in range(3)],1); N/=np.linalg.norm(N,axis=1)[:,None]+1e-12; 
    # the scanner's ripples out of the paint and the glass: every normal leans to its neighbours, seams and edges stay
    e=np.sort(np.vstack([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]])[np.tile(np.isin(z['K'],(1,2)),3)],axis=1); e=np.unique(e[:,0]*n+e[:,1]); a,b=e//n,e%n
    keep=None
    for k in range(60):
        if k==5: keep=N.copy()
        w=np.clip(((N[a]*N[b]).sum(1)-.90)*12,0,1); d=1+np.bincount(a,w,n)+np.bincount(b,w,n); N=np.stack([(N[:,j]+np.bincount(a,w*N[b,j],n)+np.bincount(b,w*N[a,j],n))/d for j in range(3)],1); N/=np.linalg.norm(N,axis=1)[:,None]+1e-12
    k=np.clip((np.degrees(np.arccos(np.clip((N*keep).sum(1),-1,1)))-7)/9,0,1)[:,None]; N=N*(1-k)+keep*k; N/=np.linalg.norm(N,axis=1)[:,None]+1e-12   # handles, creases and grooves keep their form
    np.save(D+'/n.npy',N); print('%.0fs smooth'%(time.time()-t0),flush=True)
    # nearest corner of the full scan, by a grid of 4 mm boxes
    G=.004; q=np.floor(P/G).astype(np.int64)+4096; key=q[:,0]*2**28+q[:,1]*2**14+q[:,2]; o=np.argsort(key); ks=key[o]
    def shade(v,own):   # smooth normals of the full scan where they agree with our own
        best=np.full(len(v),9.); out=own.copy(); b=np.floor(v/G).astype(np.int64)+4096
        for dx in (-1,0,1):
            for dy in (-1,0,1):
                for dz in (-1,0,1):
                    k=(b[:,0]+dx)*2**28+(b[:,1]+dy)*2**14+b[:,2]+dz; a=np.searchsorted(ks,k); e=np.searchsorted(ks,k,'right')
                    for s in range(int(min((e-a).max(),12))):
                        g=a+s<e; j=o[np.minimum(a+s,len(o)-1)]; d=np.linalg.norm(P[j]-v,axis=1); g&=(d<best)&((N[j]*own).sum(1)>.5); best[g]=d[g]; out[g]=N[j[g]]
        return out
    with ProcessPoolExecutor(3) as ex: parts=sorted(ex.map(light,[1,0,2,5,4,3]),key=lambda q:q[0])
    print('%.0fs light'%(time.time()-t0),[len(p[2]) for p in parts]); import trimesh; from PIL import Image
    # the tyres of the scan are flat and lumpy: out, and round ones turned on a lathe in
    PR=np.array([(.948,.250),(.968,.262),(.980,.278),(.985,.300),(.979,.318),(.966,.330),(.948,.3365),(.902,.3375),(.898,.331),(.890,.331),(.886,.3375),(.856,.3375),(.852,.331),(.844,.331),(.840,.3375),(.808,.3375),(.804,.331),(.796,.331),(.792,.3375),(.752,.3365),(.735,.328),(.722,.300),(.728,.270),(.745,.250)]); TY=[]
    q=parts[0]; c=q[1][q[2]].mean(1); out=np.zeros(len(c),bool)
    for ax in (1.288,-1.375):
        h=np.hypot(c[:,2]-ax,c[:,1]-.318); out|=(h>.262)&(h<.349)&(np.abs(c[:,0])>.58)&(np.abs(c[:,0])<1.0)
        for sd in (1,-1):
            m=96; t=np.arange(m)*2*np.pi/m; v=np.stack([np.repeat(PR[:,0]*sd,m),.318+np.outer(PR[:,1],np.sin(t)).ravel(),ax+np.outer(PR[:,1],np.cos(t)).ravel()],1); j=np.arange(m); f=[]
            for k in range(len(PR)-1): a=k*m+j; b=k*m+(j+1)%m; f+=[np.c_[a,b,b+m],np.c_[a,b+m,a+m]]
            f=np.vstack(f); g=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); mid=v[f].mean(1)-[.86*sd,.318,ax]; k=int(np.abs(np.hypot(mid[:,1],mid[:,2])-.3375).argmin()); f=f if g[k]@(mid[k]*[0,1,1])>0 else f[:,::-1]; TY.append((v,f))
    print('old tyre triangles out',out.sum()); vv=[q[1]]; ff=[q[2][~out]]; ww=[q[3][~out]]; NT=len(q[1])
    for v,f in TY: ff.append(f+sum(len(x) for x in vv)); vv.append(v); ww.append(np.tile(DOT,(len(f),3,1)))
    parts[0]=(0,np.vstack(vv),np.vstack(ff),np.vstack(ww))
    allv=np.vstack([p[1] for p in parts]); sizes=np.cumsum([0]+[len(p[1]) for p in parts])
    pic=Image.open(D+'/pic.png'); pic.putalpha(255); sc=trimesh.Scene()
    for i,v0,f,w in parts:
        own=np.zeros_like(v0); c=np.cross(v0[f[:,1]]-v0[f[:,0]],v0[f[:,2]]-v0[f[:,0]])
        for j in range(3): np.add.at(own,f[:,j],c)
        own/=np.linalg.norm(own,axis=1)[:,None]+1e-12; nn=shade(v0,own)
        if i==0: nn[NT:]=own[NT:]
        if i in (0,1,2):   # and once more on the light mesh, where one step reaches further
            e=np.unique(np.sort(np.vstack([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]),axis=1),axis=0); a,b=e.T; n=len(v0); first_=nn.copy()
            for k in range(170 if i else 12):
                h=np.clip(((nn[a]*nn[b]).sum(1)-.955)*25,0,1); d=1+np.bincount(a,h,n)+np.bincount(b,h,n); nn=np.stack([(nn[:,j]+np.bincount(a,h*nn[b,j],n)+np.bincount(b,h*nn[a,j],n))/d for j in range(3)],1); nn/=np.linalg.norm(nn,axis=1)[:,None]+1e-12
            k=np.clip((np.degrees(np.arccos(np.clip((nn*first_).sum(1),-1,1)))-7)/9,0,1)[:,None]; nn=nn*(1-k)+first_*k; nn/=np.linalg.norm(nn,axis=1)[:,None]+1e-12
        v=allv[sizes[i]:sizes[i+1]].copy(); v[:,1]-=allv[:,1].min(); v[:,0]*=.878; nn[:,0]/=.878; nn/=np.linalg.norm(nn,axis=1)[:,None]+1e-12
        k,inv=np.unique(np.c_[f.ravel(),np.round(w.reshape(-1,2)*1e5)],axis=0,return_inverse=True); inv=inv.ravel(); first=np.zeros(len(k),int); first[inv]=np.arange(len(inv)); fv=f.ravel()[first]
        mat=trimesh.visual.material.PBRMaterial(name=NAMES[i],baseColorTexture=pic,metallicFactor=[.8,.1,.1,.1,.55,1.0][i],roughnessFactor=[.82,.35,.1,.12,.10,.14][i],alphaMode='OPAQUE')
        me=trimesh.Trimesh(v[fv],inv.reshape(-1,3),vertex_normals=nn[fv],process=False); me.visual=trimesh.visual.TextureVisuals(uv=w.reshape(-1,2)[first],material=mat); sc.add_geometry(me,node_name=NAMES[i],geom_name=NAMES[i]); print(NAMES[i],len(f),len(k))
    sc.export(sys.argv[3]); print('%.0fs done'%(time.time()-t0))
