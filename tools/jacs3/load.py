import sys,os; S=os.environ['JAC_WORK'].rstrip('/')+'/'; sys.path.insert(0,S+'site')
import numpy as np; from PIL import Image; Image.MAX_IMAGE_PIXELS=None
def raw():
    v=np.fromfile(S+'raw/view3.bin','<f4').reshape(-1,3).astype(np.float64); n=np.fromfile(S+'raw/view4.bin','i1').reshape(-1,4)[:,:3]/127.; u=np.fromfile(S+'raw/view5.bin','<f4').reshape(-1,2).astype(np.float64); f=np.fromfile(S+'raw/view6.bin','<u4').reshape(-1,3).astype(np.int64); return v,n,u,f
def pic(i): return np.asarray(Image.open(S+'raw/view%d.bin'%i).convert('RGB'))
def splat(P,C,N,a,b,d,sg,lim,R,up=None):   # a: across, b: up, d: depth axis, sg: which side is near
    w,h=int((lim[1]-lim[0])*R),int((lim[3]-lim[2])*R); x=((P[:,a]-lim[0])*R).astype(int); y=((lim[3]-P[:,b])*R).astype(int); ok=(x>=0)&(x<w)&(y>=0)&(y<h)&(N[:,d]*sg>0); i=np.where(ok)[0]; i=i[np.argsort(P[i,d]*sg)]; im=np.full((h,w,3),90,np.uint8); im[y[i],x[i]]=C[i]; return im
