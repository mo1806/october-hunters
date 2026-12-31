# every part in its own colour, to check the cut. Args: car, work folder, out.png
import os,sys; os.environ['JAC_WORK']=sys.argv[2]; from view import *; from cars import CARS
z=np.load(sys.argv[2]+'/car/b.npz'); P,F,N,K=z['P'],z['F'],z['N'],z['K']; mats=['plastic','bodypaint']+[p['mat'] for p in CARS[sys.argv[1]]['parts']]
COL={'plastic':(60,60,60),'bodypaint':(210,170,120),'carglass':(60,140,230),'rearred':(230,30,30),'headlens':(240,240,140),'glossblack':(40,20,70),'grille':(20,110,60),'frame':(110,60,140),'mirror_left':(120,255,255),'amber':(255,150,0),'reflector':(255,90,160),'heart':(255,0,120),'chrome':(255,255,255),'badge':(0,255,120)}
c=np.array([COL[m] for m in mats])[K]; o=[]
for q in ('L','front','rear','top'):
    a,b,d,sg,lim=V[q]; lim=(lim[0]*1.06,lim[1]*1.06,lim[2],lim[3]); i,bc,_=draw(P,F,a,b,d,sg,lim,430 if q in 'Ltop' else 760); s=shade(N,F,i,bc,d,sg).astype(float)/255; o.append(Image.fromarray((c[i]*(.35+.65*s)*(i>=0)[...,None]).astype(np.uint8)))
W=max(o[0].width,o[1].width*2); im=Image.new('RGB',(W,o[0].height+o[1].height+o[3].height)); im.paste(o[0],(0,0)); im.paste(o[1],(0,o[0].height)); im.paste(o[2],(o[1].width,o[0].height)); im.paste(o[3],(0,o[0].height+o[1].height)); im.save(sys.argv[3])
