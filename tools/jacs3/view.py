from load import *
import ctypes; from numpy.ctypeslib import ndpointer as nd
_l=ctypes.CDLL(S+'w/rast.so'); _l.rast.argtypes=[nd(np.float32),ctypes.c_int64,ctypes.c_int,ctypes.c_int,nd(np.float32),nd(np.int32),nd(np.float32)]; _l.rast.restype=None
Lt=np.array([.45,.7,.55]);Lt/=np.linalg.norm(Lt)
def draw(P,F,a,b,dp,sg,lim,R,back=False):   # -> face id, barycentric (h,w,3), depth
    w,h=int(round((lim[1]-lim[0])*R)),int(round((lim[3]-lim[2])*R)); Q=np.stack([(P[:,a]-lim[0])*R,(lim[3]-P[:,b])*R,P[:,dp]*sg],1).astype(np.float32); V=Q[F]
    zb=np.full(h*w,-99,np.float32); i=np.full(h*w,-1,np.int32); bc=np.zeros(h*w*2,np.float32); _l.rast(np.ascontiguousarray(V),len(F),w,h,zb,i,bc); bc=bc.reshape(h,w,2); return i.reshape(h,w),np.dstack([1-bc.sum(2),bc]),zb.reshape(h,w)
def shade(N,F,i,bc,dp,sg):
    n=(N[F[i]]*bc[...,None]).sum(2); n/=np.linalg.norm(n,axis=2)[...,None]+1e-9; m=n*np.where(np.arange(3)==dp,sg,1); s=np.clip(.22+.78*np.abs(m@Lt),0,1); s[i<0]=.35; return np.repeat((s*255).astype(np.uint8)[...,None],3,2)
def colour(T,uv3,i,bc):
    X=T.shape[0]; q=(uv3[i]*bc[...,None]).sum(2); c=T[np.clip((q[...,1]*X).astype(int),0,X-1),np.clip((q[...,0]*X).astype(int),0,X-1),:3].copy(); c[i<0]=90; return c
def grid(im,lim,R,step=.1):   # ruler lines every step metres
    from PIL import ImageDraw,ImageFont; p=Image.fromarray(im); d=ImageDraw.Draw(p); f=ImageFont.load_default(15); import math
    k=math.ceil(lim[0]/step-1e-6)
    while k*step<lim[1]: x=(k*step-lim[0])*R; d.line([(x,0),(x,p.height)],fill=(0,170,255) if k%5 else (255,60,200)); d.text((x+2,1),'%.2f'%(k*step),fill=(255,255,0),font=f); k+=1
    k=math.ceil(lim[2]/step-1e-6)
    while k*step<lim[3]: y=(lim[3]-k*step)*R; d.line([(0,y),(p.width,y)],fill=(0,170,255) if k%5 else (255,60,200)); d.text((2,y+1),'%.2f'%(k*step),fill=(255,255,0),font=f); k+=1
    return p
V={'R':(2,1,0,1,(-2.2,2.2,0,1.6)),'L':(2,1,0,-1,(-2.2,2.2,0,1.6)),'front':(0,1,2,-1,(-1,1,0,1.6)),'rear':(0,1,2,1,(-1,1,0,1.6)),'top':(2,0,1,1,(-2.2,2.2,-1,1))}
