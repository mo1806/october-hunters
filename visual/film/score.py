"""October Hunters, the film: music and sound at 120 beats a minute, D Hijaz. Cut to the film: see EDL."""
import wave,glob,re,sys,os,subprocess,numpy as np
from functools import lru_cache
SMP=sys.argv[1]; REC=sys.argv[2]; OWN=sys.argv[3]; OUT=sys.argv[4]
EDL=[("a",0,.958,3.04),("a",79,4.,3.),("a",155,7.,2.),("a",206,9.,2.5),("a",271,11.5,3.5),("b",5,15.,3.),("b",81,18.,2.),("b",130,20.,3.5),("b",236,24.,5.2)]   # clip, first frame of 24 a second, when, how long
R=44100; T=31.; N=int(T*R); rg=np.random.default_rng(26)
def rd(f):
    w=wave.open(f); n,c,b,r=w.getnframes(),w.getnchannels(),w.getsampwidth(),w.getframerate(); d=w.readframes(n)
    if b==3: q=np.frombuffer(d,'u1').reshape(-1,3); a=((q[:,0].astype('i4')<<8)|(q[:,1].astype('i4')<<16)|(q[:,2].astype('i4')<<24))/2147483648.
    elif b==2: a=np.frombuffer(d,'<i2')/32768.
    else: a=np.frombuffer(d,'<i4')/2147483648.
    a=a.reshape(-1,c); a=a if c==2 else np.repeat(a[:,:1],2,1)
    if r!=R: x=np.arange(int(len(a)*R/r))*r/R; a=np.stack([np.interp(x,np.arange(len(a)),a[:,k]) for k in (0,1)],1)
    return a.astype('f4')
def trim(a,th=.04):
    e=np.abs(a).max(1); i=int(np.argmax(e>e.max()*th)); return a[max(0,i-60):]
def band(a,lo,hi,s=.2):
    n=len(a); F=np.fft.rfft(a,axis=0); f=np.fft.rfftfreq(n,1/R)+1e-6; g=1/(1+(lo/f)**(2/s)) if lo else 1.; g=g/(1+(f/hi)**(2/s)); return np.fft.irfft(F*(g[:,None] if a.ndim==2 else g),n,axis=0)
def res(a,k): x=np.arange(int(len(a)/k)-1)*k; return np.stack([np.interp(x,np.arange(len(a)),a[:,c]) for c in (0,1)],1)
NOTE={'c':0,'d':2,'e':4,'f':5,'g':7,'a':9,'b':11}
def midi(s):
    m=re.search(r'(?:^|_)([A-Ga-g])(s|b)?(-?\d)(?=_|\.|$)',s); return None if not m else 12*(int(m[3])+1)+NOTE[m[1].lower()]+({'s':1,'b':-1}.get(m[2],0))
def f0(a,m):   # the octave names differ between makers: listen which octave it is
    x=a[int(.05*R):int(.05*R)+32768].mean(1); x=x-x.mean(); S=np.abs(np.fft.rfft(x*np.hanning(len(x)),131072)); best=None
    for o in (-12,0,12,24):
        f=440*2**((m+o-69)/12); v=0
        for h in range(1,7):
            b=f*h*131072/R; b0,b1=int(b*.985),int(b*1.015)+1
            if b1<len(S): v+=S[b0:b1].max()/h**.35
            c=int(f*(h-.5)*131072/R); v-=.55*S[int(c*.985):int(c*1.015)+1].max()
        if best is None or v>best[0]: best=(v,o)
    return best[1]
class Inst:
    def __init__(s,pat,k=None):
        s.z={}; fs=[f for f in glob.glob(SMP+'/*.wav') if re.search(pat,f)]; off=[]
        for f in fs:
            m=midi(os.path.basename(f)[:-4])
            if m is None: continue
            a=trim(rd(f)); a=a/max(1e-6,np.abs(a[:R]).max()); s.z.setdefault(m,[]).append(a); off.append(f0(a,m))
        s.o=k if k is not None else (max(set(off),key=off.count) if off else 0); s.i=0; print(pat,len(fs),'files',sorted(s.z)[:1],sorted(s.z)[-1:],'octave',s.o,{o:off.count(o) for o in set(off)})
    def __call__(s,m,l,rel=.15,att=0.):
        k=min(s.z,key=lambda q:abs(q+s.o-m)); L=s.z[k]; s.i+=1; a=L[s.i%len(L)]; a=res(a[:int(R*(l+rel+.3)*2**((m-k-s.o)/12))+2000],2**((m-k-s.o)/12)); n=min(len(a),int(R*(l+rel))); a=a[:n].copy(); t=np.arange(n)/R
        e=np.clip((l+rel-t)/rel,0,1)**1.5
        if att: e*=np.clip(t/att,0,1)
        return a*e[:,None]
one=lambda n:(lambda a:a/np.abs(a).max())(trim(rd(sorted(glob.glob(SMP+'/'+n))[0])))
def bus(): return np.zeros((N+R*6,2))
def put(b,a,at,g=1.,pan=0.):
    i=int(at*R); a=np.asarray(a); a=a if a.ndim==2 else np.repeat(a[:,None],2,1); j=max(0,-i); n=min(len(a)-j,len(b)-max(i,0))
    if n>0: b[max(i,0):max(i,0)+n]+=a[j:j+n]*g*np.array([min(1,1-pan),min(1,1+pan)])
def noise(l): return rg.standard_normal((int(R*l),2))
def verb(x,l=2.6,pre=.02,lo=180,hi=6500):
    n=int(R*l); t=np.arange(n)/R; h=band(rg.standard_normal((n,2)),lo,hi)*(10**(-3*t/l))[:,None]; h*=np.clip(t/.012,0,1)[:,None]; h=np.vstack([np.zeros((int(pre*R),2)),h]); h/=np.sqrt((h**2).sum(0)).max()
    M=1<<int(np.ceil(np.log2(len(x)+len(h)))); return np.fft.irfft(np.fft.rfft(x,M,axis=0)*np.fft.rfft(h,M,axis=0),M,axis=0)[:len(x)]
soft=lambda x,d:np.tanh(x*d)/np.tanh(d)
D=62   # D4
# ------------------------------------------------ instruments
vn=Inst(r'Violin_Section_[sS]pic'); va=Inst(r'Viola_Section_spic'); vc=Inst(r'Cello_Section_spic'); vs=Inst(r'Violin_Section_[sS]us'); cs=Inst(r'Cello_Section_susvib'); ct=Inst(r'Cello_Section_trem'); vt=Inst(r'Violin_Section_[tT]rem')
hn=Inst(r'F_Horn_sus'); hs=Inst(r'F_Horn_stac'); tb=Inst(r'Tenor_Trombone_sus'); ts=Inst(r'Tenor_Trombone_stac'); tu=Inst(r'Tuba_sus'); cb=Inst(r'Contrabass_SusVib'); oud=Inst(r'cithara'); fl=Inst(r'Flute_susvib')
drum={k:[trim(rd(f)) for f in sorted(glob.glob(SMP+'/*'+p+'*.wav'))] for k,p in {'bass':'bobobo_bass_','tl':'bobobo_tenor_l_','ts':'bobobo_tenor_s_','tr':'bobobo_treble_s_','trl':'bobobo_treble_l_'}.items()}
def hit(k,v):   # v 0..1 picks a harder take
    L=drum[k]; a=L[min(len(L)-1,int(v*(len(L)-1)+rg.integers(0,2)))]; return a/max(1e-6,np.abs(a).max())*(.35+.65*v)
dr=bus(); st=bus(); br=bus(); lo=bus(); ou=bus(); fx=bus(); am=bus()
def s808(f,l,drive=2.4): t=np.arange(int(R*l))/R; ph=2*np.pi*(f*t+3.2*(1-np.exp(-t*26))); return soft(np.sin(ph)*np.exp(-t/(l*.55)),drive)*np.clip((l-t)/.04,0,1)
def kick(): t=np.arange(int(R*.42))/R; return soft(np.sin(2*np.pi*(47*t+9.5*(1-np.exp(-t*34))/1.6))*np.exp(-t/.16)+.28*np.exp(-t/.0025)*rg.standard_normal(len(t)),1.8)
def clap(): t=np.arange(int(R*.3))/R; e=sum(np.exp(-np.clip(t-d,0,9)/(.008 if d<.03 else .075))*(t>=d) for d in (0,.011,.023,.033)); return band(rg.standard_normal((len(t),2)),900,7500)*e[:,None]*.5
bd=one('*BDrumNewhit_v7_rr1*'); gong=one('*gongHit*'); cym=one('*cymbal_crash1_ff_rr1*'); cy2=one('*susCymb1_hit_fff_rr1*'); anv=one('*Anvil*'); brk=one('*BrakeDrum*'); timp=sorted(glob.glob(SMP+'/*Timpani[23]_Hit_v4_rr1*')); timp=[trim(rd(f)) for f in timp]; timp=[a/np.abs(a).max() for a in timp]; roll=one('*Timpani3_Roll_v5*'); tam=one('*Tamb1_[hH]it*') if glob.glob(SMP+'/*Tamb1_[hH]it*') else one('*Tamb1*')
rev=lambda a,l:a[:int(R*l)][::-1]*(np.linspace(0,1,int(R*l))[:len(a[:int(R*l)])]**1.5)[:,None]
def big(at,g=1.):
    put(dr,bd,at,.95*g); put(dr,kick(),at,.9*g); put(dr,timp[0],at,.55*g); put(dr,cym,at,.42*g,-.25); put(dr,cy2,at,.34*g,.3); put(lo,s808(36.7,1.9),at,.62*g); put(dr,brk,at,.22*g,.1)
def braam(at,root,l,g):
    for k,(i,m) in enumerate([(tu,root-12),(tb,root),(tb,root+7),(hn,root+12),(cb,root-12),(cs,root)]): put(br,i(m,l,.5,.01),at,g*[.8,.75,.55,.6,.5,.5][k],[0,-.35,.35,-.2,.2,0][k])
    t=np.arange(int(R*(l+.4)))/R; f=440*2**((root-81)/12); s=sum(np.stack([((f*(1+d)*t+p)%1)*2-1,((f*(1-d*.8)*t+p*.7)%1)*2-1],1) for d,p in((.003,.1),(-.004,.4),(.009,.7),(.0005,.2)))*.25; o=band(s,40,900)*np.exp(-t/(l*.6))[:,None]+band(s,900,4200)*np.exp(-t/.22)[:,None]*.8; put(br,soft(o*np.clip((l+.4-t)/.3,0,1)[:,None],2.),at,g*.5)
# ------------------------------------------------ 0-4: the sun is low, the car wakes
put(br,cb(38,3.4,.6,1.),0,.30); put(br,cs(38,3.4,.6,1.4),0,.24,-.1); put(br,ct(50,3.4,.5,1.8),.1,.15,.2); put(br,vs(69,2.2,.6,1.4),1.3,.09,.3)
for t,m,l,g in [(.20,D-5,.4,.55),(.40,D-2,.3,.5),(.60,D,.9,.8),(1.20,D+1,.2,.6),(1.40,D+4,.4,.75),(1.65,D+1,.2,.55),(1.85,D,.5,.75),(2.20,D+5,.15,.5),(2.32,D+4,.15,.55),(2.44,D+1,.15,.55),(2.56,D,.9,.8),(2.56,D-12,.9,.6)]: put(ou,oud(m,l,.9),t,g*.8,-.12)
put(dr,bd,1.0,.5); put(lo,s808(36.7,1.2),1.0,.3); put(dr,bd,2.0,.6); put(lo,s808(36.7,1.2),2.0,.36); braam(2.0,38,1.4,.42)
put(dr,roll[int(.3*R):int(2.0*R)]*(np.linspace(.05,1,int(1.7*R))**1.8)[:,None],2.1,.55)
n=0; t=2.5
while t<3.70: v=(t-2.5)/1.2; put(dr,hit(['ts','tr','tl','tr'][n%4],.35+.6*v),t,.26+.42*v,.3*np.sin(n)); t+=.125 if v<.4 else .0625; n+=1
for i in range(10): put(st,vn(D+[0,1,4,5,7,8,10,12][min(7,i*8//10)],.1,.1),2.5+i*.125,.2+.035*i,-.3); put(st,vc(D-12,.1,.1),2.5+i*.125,.24+.03*i,.3)
put(st,vt(D+12,1.3,.1,1.),2.4,.34,.2); put(fx,rev(cym,1.2),2.6,.42)
# ------------------------------------------------ 4-23.5: the run
CH=[0,1,0,0,1,-2,1,0,0,1,0]; TUNE=[(4,57,1.4),(5.5,58,.45),(6,54,.95),(7,57,.95),(9,57,.95),(10,58,.45),(10.5,60,.45),(11,62,1.9),(13,60,.45),(13.5,58,.45),(14,57,.95),(15,50,1.9),(17,51,.95),(20,62,.95),(21,63,.45),(21.5,62,.45),(22,60,.45),(22.5,58,.45),(23,57,.4)]
MOT=[0,1,0,4,1,0,1,0,5,4,1,4,0,1,-2,0]; MO2=[7,8,7,5,4,5,4,1,0,1,4,5,7,5,4,1]
KN=[]
for b in range(39):   # half a second each
    at=4+b*.5; c=CH[b//4]; q=b%4; bare=8<=at<9 or 18<=at<20; half=15<=at<18; M=(MO2 if (b//4)%2 else MOT)[q*4:q*4+4]
    for i,m in enumerate(M):
        t=at+i*.125; ac=1. if i==0 else (.78 if i%2==0 else .6); hm=m+c
        put(st,vn(D+hm,.1,.14),t,.46*ac,-.35); put(st,va(D+hm-12,.1,.14),t,.40*ac,.15); put(st,vc(D-24+c+(12 if i==2 else 0),.1,.14),t,.50*ac,.35)
        if 11<=at<15 or at>=20: put(st,vn(D+hm+12,.1,.12),t,.28*ac,.3)
        put(dr,tam[:int(.09*R)]*np.linspace(1,0,int(.09*R))[:,None],t,(.13 if i%2 else .2),.45)
    root=36.7*2**(c/12)
    K=({0:[0,.375],1:[.25],2:[0],3:[.25]} if not half else {0:[0],1:[.375],2:[],3:[.25]})[q]
    for x in K: put(dr,kick(),at+x,.86); put(lo,s808(root,.46 if not half else .8),at+x,.60); KN.append(at+x)
    if (q in (1,3)) if not half else q==2: put(dr,clap(),at,.66); put(dr,bd,at,.3)
    P=[[('tl',0,.95),('tr',.25,.6),('ts',.375,.55)],[('tr',0,.95),('ts',.125,.5),('tl',.25,.8),('tr',.375,.7)],[('tr',0,.7),('ts',.125,.5),('tl',.25,.85)],[('tr',0,1.),('ts',.125,.55),('tl',.25,.8),('ts',.3125,.6),('tr',.375,.9),('tr',.4375,.75)]][q]
    for k,x,v in P: put(dr,hit(k,v),at+x,.62*v,{'tl':-.2,'tr':.35,'ts':.1}[k])
for t,m,l in TUNE:
    put(br,hn(m,l,.25,.01),t,.74,-.25); put(br,tb(m-12,l,.25,.01),t,.66,.25); put(br,hs(m,.2,.3),t,.4,-.1); put(st,vs(m+12,l,.25,.05),t,.42,.1)
for t,g in [(4,1.),(9,1.05),(11.5,.6),(13,.95),(15,.9),(17,.7),(20,1.05),(21.5,.5)]: big(t,g)
for t,m in [(4,38),(9,38),(13,38),(15,38),(20,38),(22.5,39)]: braam(t,m,1.1,.62)
for a,b_ in ((8.5,.5),(14.5,.5),(19.5,.5),(23.,.5)):
    for q in range(8): put(dr,hit('tr' if q%3 else 'tl',.6+.05*q),a+q*.0625,.6,.15)
for t,m,l in [(5.,D,.2),(5.25,D+1,.2),(5.5,D+4,.3),(12.,D+7,.2),(12.25,D+5,.2),(12.5,D+4,.2),(12.75,D+1,.25),(20.5,D+12,.2),(20.75,D+10,.2),(21.,D+8,.2),(21.25,D+7,.3)]: put(ou,oud(m,l,.5),t,.62,-.3); put(ou,oud(m,l,.5),t+.0625,.36,.3)
for x in (8.98,19.98,23.48): put(fx,rev(cym,.6),x-.6,.40)
# ------------------------------------------------ 24: the name
big(24.,1.25); braam(24.,38,3.2,.95); put(dr,gong,24.,.55); put(lo,s808(36.7,3.4,1.7),24.,.62)
for m,g,p in [(50,.5,-.3),(57,.5,.3),(62,.55,0),(69,.42,-.2),(74,.36,.2)]: put(st,vs(m,3.4,1.8,.01) if m>54 else cs(m,3.4,1.8,.01),24.,g,p); put(br,hn(m,2.6,1.4,.01),24.,g*.75,p) if m<70 else None
big(25.,.5)
for t,m,l,g in [(26.,D,.6,.6),(26.25,D+1,.3,.5),(26.5,D+4,.6,.66),(27.,D+1,.4,.5),(27.25,D,1.6,.75),(27.25,D-12,1.6,.6)]: put(ou,oud(m,l,1.3),t,g*.85,-.1)
put(br,cb(38,3.6,1.6,.8),26.1,.34); put(br,ct(50,3.0,1.6,1.),26.3,.13,.2); put(br,vs(69,2.4,1.6,1.),26.9,.1,.3)
# ------------------------------------------------ the sound of the picture: what came with it, on the same cuts, and some weight below it
nz=lambda a,p=.9:a/max(1e-6,np.abs(a).max())*p
own=lambda k:rd(OWN+'/'+k+'.wav'); ab={k:rd(REC+'/'+k+'.wav') for k in 'ab'}
for k,f0_,at,l in EDL:
    o=int(f0_/24*R)-int(.02*R); x=ab[k][max(0,o):o+int((l+.12)*R)]; t=np.arange(len(x))/R; x=x*(np.clip(t/.02,0,1)*np.clip((len(x)/R-t)/.1,0,1))[:,None]; put(fx,x,at-.02 if o>=0 else at,3.1 if k=='a' else 3.3)
t=np.arange(int(1.*R))/R; put(am,ab['a'][:int(.95*R)]*np.clip(t[:int(.95*R)]/.8,0,1)[:,None],0,1.6)
for t,p in ((4.9,-1),(6.1,1),(7.72,.3)): put(fx,nz(own('whoosh')),t,.5,.8*p)
put(fx,nz(own('splat')),9.08,.8); put(fx,band(nz(res(own('splat'),.55)),40,3000),9.08,.6); put(fx,nz(own('crash1')),13.0,.45); put(fx,nz(own('horn_bus')),5.2,.16,-.8)
th=band(noise(2.6),25,420); u=np.arange(len(th))/R; th*=(np.exp(-u/.7)*(1+.7*np.sin(2*np.pi*3.1*u)*np.sin(2*np.pi*1.3*u+1)))[:,None]; put(fx,nz(th),17.0,.8); put(fx,band(noise(.18),800,8000)*np.exp(-np.arange(int(.18*R))/R/.03)[:,None],17.0,.25)
for t in (15.,16.5): put(fx,nz(own('siren'))[:int(2.*R)]*np.clip((2.-np.arange(int(2.*R))/R)/.3,0,1)[:,None],t,.16,.35)
# ------------------------------------------------ put together
def mufl(x):   # while the egg is in the air, and behind the wheel, the music is heard through glass
    y=band(x[:int(24*R)],25,420); t=np.arange(len(x))/R; w=sum(np.clip((t-a+.03)/.06,0,1)*np.clip((b-t)/.04,0,1) for a,b in ((8.,9.),(18.,20.))); o=x.copy(); n=len(y); o[:n]=x[:n]*(1-w[:n,None])+y*w[:n,None]*.8; return o
kd=np.zeros(N+R*6); tt=np.arange(len(kd))/R
for x in KN: q=tt-x; kd=np.maximum(kd,np.where(q>=0,np.exp(-np.clip(q,0,9)/.09),0))
duck=(1-.42*kd)[:,None]
def nrm(b,p): r=np.sqrt((b[int(4*R):int(23.5*R)]**2).mean()); return b*p/max(r,1e-6)
st=nrm(st,.075); br=nrm(br,.085); dr=soft(nrm(dr,.13),1.15); lo=band(nrm(lo,.12),24,2400); fx=nrm(fx,.105); ou=ou*.30
wet=verb(st*.6+br*.75+ou*1.1,2.8)*.30+verb(dr*.6,1.5,.01)*.16+verb(fx,1.8)*.12
music=mufl((st+band(br,45,9000))*duck+dr+lo*(1-.15*kd)[:,None]+ou+wet)
mix=music*1.0+fx*(1-.25*kd)[:,None]+am*.55
gap=np.ones(len(mix)); t=tt; gap*=1-np.clip((t-23.47)/.05,0,1)*np.clip((24.-t)/.002,0,1)*.985; gap*=1-np.clip((t-3.74)/.05,0,1)*np.clip((4-t)/.002,0,1)*.93
mix=mix*gap[:,None]; L=int(30.5*R); mix=mix[:L]; mix-=band(mix,0,18) if False else 0
g=np.sqrt(np.convolve((mix[::50]**2).max(1),np.ones(70)/70,'same'))   # a gentle leveller, then a ceiling
g=np.interp(np.arange(L),np.arange(len(g))*50,g); mix*=(1/np.maximum(1,(g/.24))**.45)[:,None]
mix=soft(mix*1.75,1.05); mix*=np.clip((L/R-np.arange(L)/R)/2.2,0,1)[:,None]**1.2; mix*=.93/np.abs(mix).max()
w=wave.open(OUT,'wb'); w.setparams((2,2,R,0,'NONE','NONE')); w.writeframes((mix*32767).astype('<i2').tobytes()); w.close()
r=[20*np.log10(np.sqrt((mix[int(x*R):int((x+.5)*R)]**2).mean())+1e-9) for x in np.arange(0,30.5,.5)]; print('level per half second',' '.join('%.0f'%x for x in r)); print('clipped',int((np.abs(mix)>.925).sum()))
for n_,b in (('st',st),('br',br),('dr',dr),('lo',lo),('fx',fx),('ou',ou)): print(n_,'rms 8-21 %.3f peak %.2f'%(np.sqrt((b[4*R:23*R]**2).mean()),np.abs(b).max()))
