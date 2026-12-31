# big ruler pictures to measure on. Args: out prefix ; pictures of the x<0 half (side) and both ends, colours and shape
from view import *
z=np.load(S+'w/a.npz'); P,F,W,u,N=z['P'],z['F'],z['W'],z['u'],z['N']; T=pic(0)
for q,(v,lim,R) in {'sf':('L',(-2.35,-.05,0,1.6),680),'sr':('L',(-.05,2.35,0,1.6),680),'f':('front',(-1.0,.35,.1,1.55),1000),'r':('rear',(-1.0,.35,.1,1.55),1000),'t':('top',(-2.3,2.3,-.95,.25),340)}.items():
    a,b,d,sg,_=V[v]; i,bc,_=draw(P,F,a,b,d,sg,lim,R); A=grid(colour(T,u[W],i,bc),lim,R,.05); B=grid(shade(N,F,i,bc,d,sg),lim,R,.05)
    if q in 'fr': o=Image.new('RGB',(A.width+B.width,A.height)); o.paste(A,(0,0)); o.paste(B,(A.width,0))
    else: o=Image.new('RGB',(A.width,A.height*2)); o.paste(A,(0,0)); o.paste(B,(0,A.height))
    o.save(sys.argv[1]+'big_'+q+'.png')
