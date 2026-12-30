# Sunny N16 2013: where every part of the car lies, measured by hand on ruler pictures of the user's model. Car space: metres, nose to -z, tyres on y 0.
# Every field is a signed distance: above 0 = inside the part.
import numpy as np
def inside(poly,u,v):
    p=np.array(poly,float); d=np.full(len(u),9.); s=np.zeros(len(u),bool)
    for a,b in zip(p,np.roll(p,-1,0)):
        t=np.clip(((u-a[0])*(b[0]-a[0])+(v-a[1])*(b[1]-a[1]))/((b-a)@(b-a)),0,1); d=np.minimum(d,np.hypot(u-a[0]-t*(b[0]-a[0]),v-a[1]-t*(b[1]-a[1]))); q=(a[1]>v)!=(b[1]>v); s^=q&(u<(b[0]-a[0])*(v-a[1])/(b[1]-a[1]+1e-12)+a[0])
    return np.where(s,d,-d)
# side view (z, y)
FRONT=[(-.457,1.047),(-.35,1.113),(-.25,1.171),(-.17,1.210),(-.093,1.240),(-.02,1.257),(.05,1.267),(.193,1.279),(.318,1.279),(.247,.907),(-.457,.880)]
REAR=[(.411,1.279),(.55,1.279),(.693,1.264),(.807,1.236),(.907,1.196),(.903,.929),(.389,.911)]
QUART=[(.930,1.186),(1.05,1.107),(1.15,1.014),(1.197,.964),(1.190,.936),(.930,.930)]
PILLAR=[(.318,1.279),(.411,1.279),(.389,.911),(.247,.907)]
DIVIDE=[(.907,1.196),(.930,1.186),(.930,.930),(.903,.929)]
BELT=[(-.49,.868),(1.19,.934),(1.19,.915),(-.49,.848)]
SAIL=[(-.63,.870),(-.60,.930),(-.457,1.047),(-.457,.872)]
LAMP=[(-2.10,.585),(-2.045,.640),(-1.98,.700),(-1.90,.737),(-1.82,.755),(-1.765,.757),(-1.73,.740),(-1.72,.690),(-1.75,.640),(-1.82,.592)]
TAIL_S=[(1.965,.80),(1.975,.840),(2.0,.870),(2.03,.888),(2.3,.900),(2.3,.625),(2.06,.625),(2.02,.645),(2.0,.670),(1.98,.720)]
# end views (|x|, y)
LAMP_F=[(.385,.590),(.42,.645),(.47,.698),(.53,.732),(.60,.754),(.665,.760),(.80,.760),(.80,.590)]
GRILLE=[(-.1,.738),(.36,.733),(.383,.715),(.36,.660),(.325,.590),(.27,.578),(-.1,.565)]
LOWER=[(-.1,.415),(.50,.415),(.52,.36),(.45,.293),(-.1,.290)]
TAIL_B=[(.405,.625),(.52,.760),(.62,.878),(.65,.892),(.70,.888),(.9,.880),(.9,.625)]
SCREEN=[(-.1,1.296),(.2,1.293),(.4,1.283),(.512,1.274),(.55,1.18),(.60,1.06),(.645,.955),(.645,.944),(-.1,.957)]
BACK=[(-.1,1.284),(.3,1.279),(.49,1.262),(.51,1.245),(.56,1.13),(.605,1.01),(.615,.985),(-.1,.985)]
STICK=[(-.776,.713),(-.697,.713),(-.703,.54),(-.72,.49),(-.745,.455),(-.763,.49),(-.775,.54)]
STRAP=[(.395,.47),(.42,.485),(.455,.478),(.46,.43),(.497,.225),(.49,.203),(.45,.203),(.432,.30),(.408,.43)]
GARN=[(-.1,.879),(.2,.876),(.33,.869),(.356,.853),(.358,.825),(-.1,.825)]
MGLASS=[(.755,.90),(.75,.985),(.77,.995),(.85,.998),(.905,.975),(.92,.95),(.905,.905),(.87,.89),(.78,.883)]
MIRR=[(-.572,.93),(-.560,.98),(-.52,1.02),(-.36,1.03),(-.36,.885),(-.50,.865),(-.545,.895)]
# from above (z, |x|)
VENT=[(-1.435,.33),(-1.40,.315),(-1.15,.365),(-1.137,.40),(-1.130,.50),(-1.155,.517),(-1.39,.435),(-1.44,.365)]
COWL=[(-.998,-.1),(-.985,.2),(-.955,.4),(-.915,.53),(-.86,.62),(-.80,.668),(-.77,.655),(-.79,.62),(-.835,.4),(-.86,-.1)]
def surface(P,g,deg,axis,uv):   # smooth sheet through most of the points
    s=np.where(g)[0][::5]; u,v=P[s][:,uv].T; w=P[s][:,axis]; B=lambda u,v:np.stack([u**i*v**j for i in range(deg+1) for j in range(deg+1-i)],1); k=np.ones(len(u),bool); M=B(u,v)
    for t in range(5): c=np.linalg.lstsq(M[k],w[k],rcond=None)[0]; e=np.abs(M@c-w); k=e<np.quantile(e,.85)
    return lambda Q:B(Q[:,uv[0]],Q[:,uv[1]])@c
def fields(P,N,C):
    X=P[:,0]; x=np.abs(X); y=P[:,1]; z=P[:,2]; Q=np.c_[x,y,z]; no=-.1; f={}
    def put(k,near,*polys):   # polys: (poly,u,v) that all must hold
        g=np.full(len(P),no); g[near]=np.maximum(np.min([inside(p,u[near],v[near]) for p,u,v in polys],0),no); f[k]=g
    side=(x>.45)&(z>-.7)&(z<1.3)&(y>.83)&(np.abs(N[:,0])>.25)&~((x>.735)&(z<-.36)&(y<1.03)); g=np.full(len(P),no); g[side]=np.maximum(np.max([inside(q,z[side],y[side]) for q in (FRONT,REAR,QUART)],0),no); f['win']=g
    g=np.full(len(P),no); g[side]=np.maximum(np.max([inside(q,z[side],y[side]) for q in (PILLAR,DIVIDE,BELT,SAIL)],0),no); f['frame']=g
    top=(y>.93)&(x<.72)&(N[:,1]>.1); fw=surface(Q,(inside(SCREEN,x,y)>.03)&(z<-.2)&(z>-1.)&(N[:,1]>.2),5,2,(0,1)); fb=surface(Q,(inside(BACK,x,y)>.03)&(z>1.0)&(z<1.62)&(N[:,1]>.2),5,2,(0,1))
    for k,poly,s,near in (('ws',SCREEN,fw,top&(z<-.15)),('bw',BACK,fb,top&(z>.95)&(z<1.66))): g=np.full(len(P),no); g[near]=np.maximum(np.minimum(inside(poly,x[near],y[near]),np.where((k=='bw')&(z[near]>1.49),.012,.004)-np.abs(z[near]-s(Q[near]))),no); f[k]=g
    put('bk',top&(z>.95)&(z<1.66),(BACK,x,y)); put('cowl',(z<-.7)&(z>-1.05)&(y>.88)&(x<.70),(COWL,z,x))
    put('lamp',(z<-1.70)&(x>.36)&(y>.55)&(y<.78),(LAMP,z,y),(LAMP_F,x,y)); put('tail',(z>1.94)&(x>.38)&(y>.6)&(y<.92),(TAIL_S,z,y),(TAIL_B,x,y))
    fr=(z<-1.95); put('gril',fr&(y>.54)&(y<.76)&(x<.42),(GRILLE,x,y)); put('low',fr&(y>.27)&(y<.43)&(x<.55),(LOWER,x,y)); put('plate',(z<-2.195)&(x<.2)&(y>.29),([(-.1,.499),(.162,.499),(.166,.315),(-.1,.315)],x,y)); put('strap',(z<-2.08)&(X>.36),(STRAP,X,y)); put('lip',(z<-1.98)&(y<.26),([(-.297,.219),(-.297,.247),(.337,.247),(.343,.220)],X,y))
    put('vent',(z<-1.1)&(z>-1.47)&(y>.86)&(x>.28),(VENT,z,x)); put('stick',(x>.75)&(z<-.66)&(z>-.81)&(y<.75),(STICK,z,y))
    f['amb']=np.where((x>.77)&(np.abs(z+.937)<.08)&(np.abs(y-.708)<.05),(1-np.hypot((z+.937)/.043,(y-.708)/.0205))*.02,no)
    near=(z>-.60)&(z<-.35)&(x>.735)&(y>.86)&(y<1.05); put('mirr',near,(MIRR,z,y)); put('mgl',near&(N[:,2]>.35),(MGLASS,x,y)); f['ind']=np.where(near&(x>.80)&(N[:,2]<.3),np.minimum(.0095-np.abs(y-.932),x-.815),no)
    rr=(z>1.95); f['red']=np.where(rr&(np.abs(y-.505)<.05),np.minimum(.0105-np.abs(y-(.508-.012*(x/.75)**2)),z-2.055),no); put('garn',rr&(y>.8)&(y<.9)&(N[:,2]>-.4),(GARN,x,y)); put('third',(z>2.02)&(y>.96)&(N[:,2]>.15),([(-.1,1.017),(.160,1.015),(.170,1.004),(.162,.993),(-.1,.993)],x,y))
    g=np.full(len(P),no); n=rr&(y<.35)&(z>2.12); g[n]=np.maximum(np.max([np.minimum.reduce([.021-np.abs(X[n]-c),.337-y[n]]) for c in (-.42,-.252,-.062,.130,.312)]+[np.minimum(.009-np.abs(y[n]-.277),.33-np.abs(X[n]+.055))],0),no); f['fin']=g
    f['pipe']=np.where(rr&(y<.30),np.maximum(.039-np.hypot(X-.495,y-.228),no),no); f['ant']=np.where((x<.045)&(z>.88)&(z<1.06)&(y>1.3245),.05,no)
    f['bdg']=np.where((z<-2.03)&(y>.58)&(y<.75)&(x<.1),.0575-np.hypot(X,y-.667),no); f['bdg']=np.maximum(np.maximum(f['bdg'],np.where((z>2.05)&(y>.86)&(y<.97)&(x<.08),(1-np.hypot((X+.003)/.0455,(y-.911)/.033))*.033,no)),no)
    f['bot']=np.maximum(np.where(z<-1.62,.213,np.where(z>1.92,.262,.165))-y,no)
    return f
