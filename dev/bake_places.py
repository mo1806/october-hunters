# picks a free plot for every place near its real position and writes data/places.json
# (which filler houses and plants make room is stored too, so the game does not search at start)
import json,math,sys
W=json.load(open('data/world.json')); R=W['route']; S=[0]
for a,b in zip(R,R[1:]): S.append(S[-1]+math.hypot(b[0]-a[0],b[1]-a[1]))
import bisect
def at(s,off):
    i=max(0,min(len(S)-2,bisect.bisect_left(S,s)-1)); t=(s-S[i])/(S[i+1]-S[i]); a,b=R[i],R[i+1]
    p=(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t); u=R[min(i+2,len(R)-1)]; v=R[max(i-1,0)]; d=(u[0]-v[0],u[1]-v[1]); l=math.hypot(*d)
    return (p[0]+d[1]/l*off,p[1]-d[0]/l*off)
# kind: width, depth, height
SIZE={'show':(34,20,7.5),'food':(20,13,5.4),'bank':(22,15,9),'fuel':(46,30,6),'shop':(44,28,9),'care':(48,24,20),'firm':(36,22,22),'gate':(30,5,7),'statue':(16,16,9),'mac':(24,15,5.6),'slides':(70,50,18)}
Wh,Bk='#f2f2ee','#101114'
# s, off (+ left of the road), kind, Arabic, sign, board colour, letter colour, second colour
P=[
(293,-34,'gate','القرية السياحية السادسة','القرية السياحية السادسة\nTourist Village 6','#7d6a4c',Wh,'#e0cda8'),
(2560,-150,'gate','فرست هايتس','First Heights\nفرست هايتس','#2c3038',Wh,'#e6e3dc'),
(2780,-150,'gate','بريما هايتس','Prima Heights\nبريما هايتس','#4a3a2a',Wh,'#e8e2d6'),
(4330,-92,'gate','حي الخمائل','الخمائل\nKHAMAYL','#7a3f22',Wh,'#e6c79c'),
(4640,-92,'gate','حي الخمائل بوابة 2','الخمائل\nKHAMAYL','#7a3f22',Wh,'#e6c79c'),
(128,56,'gate','مول العرب بوابة 1','Mall of Arabia\nGate 1','#2a2a2c',Wh,'#b8894a'),
(480,134,'bank','البنك التجاري الدولي','CIB','#0b3f7a',Wh,'#f08a1c'),
(556,139,'shop','مكتبات ألف','ألف Alef','#c4161c',Wh,'#2a2a2c'),
(832,133,'shop','سعودي ماركت','Seoudi سعودي','#0c7a3c',Wh,'#e8e4da'),
(1192,-46,'food','سي جَل','Sea Gull','#0d4f86',Wh,'#e9e4d6'),
(1399,-39,'bank','البنك الأهلي المصري','البنك الأهلي\nNBE','#0a6b3c','#f3c12c','#e6dcc6'),
(1615,-90,'gate','ويست جيت هيلز','West Gate Hills\nويست جيت هيلز','#6b4c2a',Wh,'#d8c4a0'),
(1752,73,'show','بيجو','PEUGEOT',Bk,Wh,'#1c62b8'),
(1800,71,'show','سكودا','ŠKODA','#0e3a2f','#78faae','#e8e8e4'),
(1945,-36,'food','سفن مارت','7 Mart','#c8102e',Wh,'#0b7a4b'),
(1960,-51,'show','ماتجر','MATGR','#17181c',Wh,'#e05a1a'),
(1990,-63,'show','بي أوتو','B AUTO','#1b1f2a',Wh,'#c9a227'),
(2018,-64,'food','زعتر وزيت','Zaatar w Zeit','#5a7d1e',Wh,'#f0ead6'),
(2044,-65,'food','حميد','Hameed حميد','#a8201a',Wh,'#f0c14b'),
(2117,-69,'food','ستاربكس','STARBUCKS','#00623b',Wh,'#3b2a20'),
(2201,-113,'shop','أوسكار','OSCAR أوسكار','#e4002b',Wh,'#f4f1ea'),
(2434,47,'gate','مدينة مبارك التعليمية','مدينة مبارك التعليمية\nEducational City','#1a4a7c',Wh,'#d8cfb8'),
(2481,-130,'care','مستشفى المحور','مستشفى المحور\nMehwar Hospital','#0a4f9c',Wh,'#e2e8ec'),
(2640,-54,'show','إكس بنج','XPENG',Bk,Wh,'#7ac143'),
(2684,-62,'show','بايك','BAIC','#8a1016',Wh,'#d8d8d8'),
(2851,141,'fuel','موبيل','Mobil','#f4f4f2','#0b3a8c','#d01020'),
(3030,-150,'gate','كليوباترا سكوير','Cleopatra Square\nكليوباترا سكوير','#7a5a2c',Wh,'#dcc8a0'),
(3160,-48,'shop','بي تك','B.TECH','#f36f21',Wh,'#1f3b7a'),
(3230,140,'food','ستاربكس جالريا','STARBUCKS','#00623b',Wh,'#3b2a20'),
(3331.3,-42,'fuel','تشيل أوت','CHILLOUT\nتشيل أوت','#1f2a36','#f6b21b','#e2571e'),   # by hand in places.json: 21 x 24 m at -30, between its real service roads
(3388,-54,'mac','ماكدونالدز',"McDonald's",'#b5121b',Wh,'#ffc20e'),
(3432,200,'gate','الأكاديمية الوطنية للتدريب','الأكاديمية الوطنية للتدريب\nNational Training Academy','#14305c','#e8c766','#e4ddca'),
(3523,-47,'food','سكند كب','Second Cup','#8c1d2c',Wh,'#2a1c16'),
(3597,-110,'shop','سيراميك مظلوم','مظلوم Mazloum','#1a4f8f',Wh,'#e6e2d8'),
(3936,128,'bank','البنك التجاري الدولي','CIB','#0b3f7a',Wh,'#f08a1c'),
(4011,75,'statue','تمثال الشيخ زايد','الشيخ زايد','#8a6a3a',Wh,'#cdb88e'),
(4122,250,'care','مستشفى رفيدة','مستشفى رفيدة\nRofayda Hospital','#a3216b',Wh,'#efe6ea'),
(4145,-120,'shop','مترو ماركت','metro','#d31f26',Wh,'#f7c600'),
(4463,150,'shop','مؤسسة السلاب','السلاب El Sallab','#c21a1f',Wh,'#e9e9e6'),
(4503,230,'firm','شركة جهينة','JUHAYNA جهينة','#0a5fa8',Wh,'#4aa3df'),
(4980,120,'show','فولفو','VOLVO','#14233c',Wh,'#cfd4d8'),
(5640,150,'food','حلقة السمك','حلقة السمك','#0b5e8c',Wh,'#e8b23a'),
(5600,205,'slides','كريزي ووتر','Crazy Water','#0a86c8','#ffd21f','#e8452c'),
(5682,150,'food','ستوديو مصر','Studio Misr\nستوديو مصر','#5b1a12','#f0c14b','#d8b98a'),
(5700,176,'food','ألان لو نوتر','Alain Le Nôtre','#3a2418','#e8d2a0','#efe6d6'),
(5725,150,'food',"تشيليز","chili's",'#b4121b',Wh,'#1f6b35'),
]
# places that already have a body in the world: only the name that shows while passing, and a road sign if they are hard to see
K=[(300,122,'مول العرب'),(866,-51,'موبيل · أون ذا رن'),(1384,71,'ذا آيل'),(1518,33,'محطة جامعة النيل'),(3327,146,'جاليريا ٤٠'),(3676,213,'المرشدي مول'),(3880,200,'أركان بلازا'),(3940,345,'كراون بلازا'),(4135,173,'هيئة المجتمعات العمرانية'),(4909,258,'ترافكو'),(5055,171,'مجرة مول'),(5110,368,'أمريكانا بلازا'),(5182,163,'سيراميكا كليوباترا'),(5271,290,'كليو جاردنز'),(5458,29,'محطة الشيخ زايد'),(5796,186,'هايبر وان')]
own=['7 Mart','MATGR El Sheikh Zayed Showroom','Zaatar w Zeit','Hameed','ستاربكس']
seg=[]
for r in W['roads']:
    for a,b in zip(r['p'],r['p'][1:]): seg.append((a[0],a[1],b[0],b[1],r['half']+r['sh']+1.6))
G={}
for q in seg:
    n=int(math.hypot(q[2]-q[0],q[3]-q[1])/20)+1
    for i in range(n+1):
        x=q[0]+(q[2]-q[0])*i/n; z=q[1]+(q[3]-q[1])*i/n
        for dx in(-1,0,1):
            for dz in(-1,0,1): G.setdefault((int(x//30)+dx,int(z//30)+dz),set()).add(q)
def road(p):
    for x0,z0,x1,z1,h in G.get((int(p[0]//30),int(p[1]//30)),()):
        dx,dz=x1-x0,z1-z0; L=dx*dx+dz*dz or 1; t=max(0,min(1,((p[0]-x0)*dx+(p[1]-z0)*dz)/L))
        if math.hypot(p[0]-x0-t*dx,p[1]-z0-t*dz)<h: return True
    return False
def inside(p,Q):
    c=False
    for i in range(len(Q)):
        a,b=Q[i],Q[i-1]
        if (a[1]>p[1])!=(b[1]>p[1]) and p[0]<(b[0]-a[0])*(p[1]-a[1])/(b[1]-a[1])+a[0]: c=not c
    return c
def grid(s,o,w,d,sg,step=3.0,m=0.0):
    # points of the plot in the plane frame at its front middle
    a=at(s-2,0); b=at(s+2,0); l=math.hypot(b[0]-a[0],b[1]-a[1]); u=((b[0]-a[0])/l,(b[1]-a[1])/l); v=(u[1]*sg,-u[0]*sg); c=at(s,o*sg)
    nx=max(2,int(w/step)); nz=max(2,int(d/step)); W2=w/2+m
    return [(c[0]+u[0]*x+v[0]*z,c[1]+u[1]*x+v[1]*z) for i in range(nx+1) for k in range(nz+1) for x in[-W2+2*W2*i/nx] for z in[-m+(d+2*m)*k/nz]]
B=[b['p'] for b in W['buildings'] if b['name'] not in own and not(b['name']=='' and b['id'] and len(b['p'])<9 and False)]
extra=[[at(300+x,z) for x,z in((-200,120),(200,120),(200,330),(-200,330))],[at(866+x,z) for x,z in((-32,-18),(32,-18),(32,-66),(-32,-66))],[at(5796+x,z) for x,z in((-58,150),(58,150),(58,290),(-58,290))],[at(3327+x,z) for x,z in((-40,118),(40,118),(40,240),(-40,240))],[at(3880+x,z) for x,z in((-90,90),(90,90),(90,300),(-90,300))]]
B+=extra
def box(Q): return min(p[0] for p in Q)-1,min(p[1] for p in Q)-1,max(p[0] for p in Q)+1,max(p[1] for p in Q)+1
BB=[(box(q),q) for q in B]; IB=[(box(b['p']),b['p'],i) for i,b in enumerate(W['infill'])]
pts=[(p[0],p[1]) for p in W['piers']+W['fly']+W['boards']]
SMALL={'7 Mart':(13,11),'MATGR':(20,16),'B AUTO':(20,16),'Zaatar w Zeit':(16,12),'Hameed حميد':(16,12)}
used=[]; out=[]
for s,off,kind,ar,sign,c1,c2,c3 in P:
    w,d,h=SIZE[kind]; w,d=SMALL.get(sign,(w,d)); sg=1 if off>0 else -1; best=None
    front0=abs(off)-d/2
    cand=sorted(((abs(ds)+abs(do)*1.3,ds,do) for ds in range(-70,71,5) for do in range(-40,71,5)),key=lambda c:c[0])
    for _,ds,do in cand:
        o=front0+do
        if o<17: continue
        if any(road(p) for p in grid(s+ds,o,w,d,sg,1e9,1.0)) or any(q['off']*sg>0 and abs(q['s']-s-ds)<(q['w']+w)/2+2 and o<abs(q['off'])+q['d']+2 and abs(q['off'])<o+d+2 for q in out): continue
        g=grid(s+ds,o,w,d,sg,3.0,1.0)
        if any(road(p) for p in g): continue
        if any(b[0]<=p[0]<=b[2] and b[1]<=p[1]<=b[3] and inside(p,q) for b,q in BB for p in g): continue
        if any(b[0]<p[0]<b[2] and b[1]<p[1]<b[3] for p in pts for b in[box(g)]) : 
            if any(math.hypot(p[0]-x,p[1]-z)<3 for p in pts for x,z in g): continue
        best=(s+ds,o,g,ds,do); break
    if not best: print('NO ROOM',sign.replace('\n',' '),s,off); continue
    s2,o,g,ds,do=best; used.append(g)
    out.append(dict(s=s2,off=round(o*sg,1),kind=kind,name=ar,sign=sign,col=c1,ink=c2,alt=c3,w=w,d=d,h=h)); print(f"{sign.splitlines()[0]:28s} s {s}->{s2} off {off}->{o*sg:.0f}")
def frame(p,o):   # plot coordinates of a point
    a=at(o['s']-2,0); b=at(o['s']+2,0); l=math.hypot(b[0]-a[0],b[1]-a[1]); u=((b[0]-a[0])/l,(b[1]-a[1])/l); sg=1 if o['off']>0 else -1; c=at(o['s'],o['off']); x,z=p[0]-c[0],p[1]-c[1]
    return x*u[0]+z*u[1],(x*u[1]-z*u[0])*sg
cut={'infill':[]}
for b,q,i in IB:
    m=(sum(x for x,_ in q)/len(q),sum(z for _,z in q)/len(q))
    for o,g in zip(out,used):
        if math.hypot(m[0]-g[0][0],m[1]-g[0][1])>130: continue
        front=min(60,abs(o['off'])) if o['kind']!='mac' else 90
        if any(abs(x)<o['w']/2+3 and -front<z<o['d']+3 for c in list(q)+[m] for x,z in[frame(c,o)]) or any(inside(c,q) for c in g[::3]): cut['infill'].append(i); break
for k,front in(('trees',16),('palms',12),('ball',5),('bush',3),('slots',9),('mupi',2)):
    cut[k]=[i for i,p in enumerate(W[k]) if any(abs(x)<o['w']/2+2.5 and -front<z<o['d']+2.5 for o in out for x,z in[frame(p,o)])]
json.dump(dict(places=out,known=[dict(s=a,off=b,name=c) for a,b,c in K],own=own,cut=cut),open('data/places.json','w'),ensure_ascii=False,indent=None,separators=(',',':'))
print(len(out),'places',{k:len(v) for k,v in cut.items()})
