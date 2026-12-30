# Sunny N16, before the cut: takes the loose front wheels and the back wheels off, the lumps of the scan (mud spikes at the back wheels, wiper on the bonnet, two lumps on the roof) away,
# closes the sides again with the car's own profile and lifts the back arch a little so four equal wheels fit. Args: work folder (a.npz -> c.npz, wheel.npz)
import sys,numpy as np; D=sys.argv[1]; z=np.load(D+'/a.npz'); P,F,N,lab,C=z['P'].astype(float),z['F'].astype(np.int64),z['N'].astype(float),z['lab'],z['C']
wh=lab>0; g=wh[F].all(1)&(P[F].mean(1)[:,0]<0); u,i=np.unique(F[g],return_inverse=True); np.savez(D+'/wheel.npz',P=P[u],F=i.reshape(-1,3),N=N[u]); F=F[~wh[F].all(1)]
x=np.abs(P[:,0]); y=P[:,1]; Z=P[:,2]
off=(np.hypot(Z-1.244,y-.265)<.273)&(x>.555); F=F[~off[F].all(1)]
def sheet(sel,reg,a,b,up,deg=4,over=True):   # points of reg that stand above the even sheet through sel go down onto it
    B=lambda q:np.stack([q[:,a]**i*q[:,b]**j for i in range(deg+1) for j in range(deg+1-i)],1); s=np.where(sel&~reg)[0][::5]; k=np.ones(len(s),bool)
    for t in range(4): c=np.linalg.lstsq(B(P[s][k]),P[s][k][:,up],rcond=None)[0]; e=np.abs(B(P[s])@c-P[s][:,up]); k=e<np.quantile(e,.85)
    f=B(P[reg])@c; print('sheet',reg.sum(),'mm',(1000*np.quantile(e,.8)).round(2)); w=np.where(reg)[0]; hi=P[w,up]>f if over else np.ones(len(w),bool); P[w[hi],up]=f[hi]
X=P[:,0]; nu=N[:,1]
bon=(Z>-1.30)&(Z<-1.00)&(x<.60)&(nu>.8)&(y>.8)&~((x>.29)&(x<.54)&(Z<-1.11)); arm=(X>.17)&(X<.45)&(Z>-1.19)&(Z<-1.0+.35*np.clip(X-.2,0,1))&(y>.90)&~((X>.33)&(Z<-1.125)); sheet(bon,arm,0,2,1,3)
noz=(y>.85)&(((X>-.275)&(X<-.165)&(Z>-1.145)&(Z<-1.035))|((X>-.075)&(X<-.015)&(Z>-1.235)&(Z<-1.165))); sheet(bon,noz,0,2,1,3,False)   # the washer jets
roof=(Z>-.15)&(Z<1.0)&(x<.47)&(y>1.25)&(nu>.8); lump=(y>1.26)&(((X>-.515)&(X<-.43)&(Z>-.13)&(Z<.09))|((X>.41)&(X<.49)&(Z>.39)&(Z<.79))); sheet(roof,lump,0,2,1,4,False)
back=(Z>1.08)&(Z<1.56)&(x<.45)&(y>1.0)&(nu>.2); stick=(Z>1.50)&(Z<1.64)&(X>-.06)&(X<.27)&(y>1.0)&(y<1.09); sheet(back,stick,0,2,1,4)
# garbled letters on the boot lid go flat, the right ones are painted there
for a,b,c,d in ((-.512,-.338,.763,.809),(-.432,-.345,.696,.748)):
    r=(Z>1.9)&(X>a)&(X<b)&(y>c)&(y<d); e=(Z>1.9)&(X>a-.012)&(X<b+.012)&(y>c-.012)&(y<d+.012)&~r; B=lambda q:np.stack([q[:,0]**i*q[:,1]**j for i in range(3) for j in range(3-i)],1); P[r,2]=B(P[r])@np.linalg.lstsq(B(P[e]),P[e,2],rcond=None)[0]
# ---- the mud ----
A=(Z>.20)&(Z<1.06)&(y<.415)&(y>.10)&(x>.60)&~((Z<.62)&(y>.345)); B_=(Z>1.43)&(Z<1.905)&(y<.425)&(y>.10)&(x>.60); bad=A|B_
def prof(z0,z1):
    s=(Z>z0)&(Z<z1)&(x>.5)&(y<.5); q=np.arange(.10,.50,.002); m=np.array([x[s&(np.abs(y-t)<.0025)].max(initial=0) for t in q]); return q,m
from scipy.ndimage import gaussian_filter1d as gf
ya,ma=prof(.05,.15); yb,mb=prof(1.915,1.935); la=ya[ma>.69][0]; lb=yb[mb>.69][0]; print('bottoms',la,lb)
top=lambda zz:np.interp(zz,[1.45,1.55,1.60,1.70,1.80,1.86,1.90,1.925,1.95],[.812,.803,.794,.780,.7715,.767,.763,.761,.759]); m46=np.interp(.46,yb,mb)
ma=np.where(ma>.69,gf(np.where(ma>.69,ma,ma[ma>.69][0]),1.2),ma)-.0003; mb=np.where(mb>.69,gf(np.where(mb>.69,mb,mb[mb>.69][0]),2.5),mb)-.0003
XA=lambda zz,yy:np.interp(yy,ya,ma)-np.interp(zz,[.1,.3,.5,.7,.9,1.0],[0,.0005,.003,.006,.010,.012]); XB=lambda zz,yy:np.interp(yy,yb,mb)-m46+top(zz)
arch=[(.915,.10),(.920,.22),(.932,.30),(.950,.36),(.980,.43)]; arcb=[(1.553,.10),(1.552,.26),(1.545,.34),(1.527,.39),(1.505,.43)]   # the edge of the opening (z, y)
VP=[]; VF=[]; nv=0
def patch(xf,z0,z1,y0,y1,inward):   # z0, z1: functions of y ; a grid of 3 mm, then a lip inwards at the bottom and at the arch
    global nv
    ny=int((y1-y0)/.003)+1; nz=int(max(abs(z1(y1)-z0(y1)),abs(z1(y0)-z0(y0)))/.004)+1; yy=np.linspace(y0,y1,ny); t=np.linspace(0,1,nz); Yg=np.repeat(yy[:,None],nz,1); Zg=z0(yy)[:,None]*(1-t)+z1(yy)[:,None]*t; Xg=xf(Zg.ravel(),Yg.ravel()).reshape(ny,nz)
    def quad(G,flip):
        a,b=G.shape[:2]; i=np.arange(a*b).reshape(a,b); q=np.stack([i[:-1,:-1],i[:-1,1:],i[1:,1:],i[1:,:-1]],-1).reshape(-1,4); return np.concatenate([q[:,[0,1,2]],q[:,[0,2,3]]])[:,::-1 if flip else 1]
    G=np.stack([Xg,Yg,Zg],-1); e=G[:,-1] if inward>0 else G[:,0]; d=np.linspace(0,1,40)[None,:,None]; well=e[:,None]*(1-d)+(e*np.array([0,1,1])+np.array([.56,0,0]))[:,None]*d; b=G[0]; floor=b[:,None]*(1-d)+(b*np.array([0,1,1])+np.array([.56,0,0]))[:,None]*d
    for M in (G,well,floor):
        f=quad(M,False); m=M.reshape(-1,3); n=np.cross(m[f[:,1]]-m[f[:,0]],m[f[:,2]]-m[f[:,0]]).mean(0); want=n[0]>0 if M is G else (n[2]*inward>0 if M is well else n[1]<0)
        if not want: f=f[:,::-1]
        for s in (1,-1): VP.append(m*[s,1,1]); VF.append((f if s>0 else f[:,::-1])+nv); nv+=len(m)
za=lambda yy:np.interp(yy,[p[1] for p in arch],[p[0] for p in arch]); zb=lambda yy:np.interp(yy,[p[1] for p in arcb],[p[0] for p in arcb])
patch(XA,lambda yy:np.where(yy>.349,.616,.196)*1.,za,la+.001,.419,1); patch(XB,zb,lambda yy:yy*0+1.909,lb+.001,.429,-1)
cen=P[F].mean(1); c_=np.abs(cen[:,0]); F=F[~bad[F].any(1)]; print('mud out',int(bad.sum()))
n0=len(P); Q=np.concatenate(VP); P=np.concatenate([P,Q]); F=np.concatenate([F,np.concatenate(VF)+n0]); C=np.concatenate([C,np.full((len(Q),3),20,C.dtype)])
# ---- the back arch 3.5 cm higher at the top, nothing at its ends ----
x=np.abs(P[:,0]); y=P[:,1]; Z=P[:,2]; s=lambda t:np.clip(t,0,1)**2*(3-2*np.clip(t,0,1)); P[:,1]+=np.where((x>.55),.035*np.exp(-((Z-1.244)/.19)**2)*s((y-.38)/.17)*s((.84-y)/.26),0)
u,i=np.unique(F,return_inverse=True); P,C,F=P[u],C[u],i.reshape(-1,3); c=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); N=np.stack([sum(np.bincount(F[:,j],c[:,k],len(P)) for j in range(3)) for k in range(3)],1); N/=np.linalg.norm(N,axis=1)[:,None]+1e-20
np.savez(D+'/c.npz',P=P,F=F,N=N,C=C); print('left',len(P),len(F))
