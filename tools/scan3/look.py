# pictures of the raw scan, colours above, shape below. Args: out prefix, pixels a metre
from view import *
z=np.load(S+'w/a.npz'); P,F,W,u,N=z['P'],z['F'],z['W'],z['u'],z['N']; T=pic(0); R=float(sys.argv[2])
for q,(a,b,d,sg,lim) in V.items():
    lim=(lim[0]*1.08,lim[1]*1.08,lim[2],lim[3]); i,bc,_=draw(P,F,a,b,d,sg,lim,R); grid(colour(T,u[W],i,bc),lim,R).save(sys.argv[1]+q+'.png'); grid(shade(N,F,i,bc,d,sg),lim,R).save(sys.argv[1]+q+'_s.png')
