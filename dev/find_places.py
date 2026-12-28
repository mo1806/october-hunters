# every named place near the corridor: s along the route, side (+ = left), matching building footprint
import json,math
W=json.load(open('data/world.json')); R=W['route']
S=[0]
for a,b in zip(R,R[1:]): S.append(S[-1]+math.hypot(b[0]-a[0],b[1]-a[1]))
k0=math.cos(math.radians(30.02))*111320
f=lambda la,lo:((lo-31.0)*k0,-(la-30.02)*110574)
def near(p):
    best=(1e9,0,0)
    for i in range(len(R)-1):
        a,b=R[i],R[i+1]; dx,dz=b[0]-a[0],b[1]-a[1]; L=dx*dx+dz*dz
        if not L: continue
        t=max(0,min(1,((p[0]-a[0])*dx+(p[1]-a[1])*dz)/L)); q=(a[0]+t*dx,a[1]+t*dz); d=math.hypot(p[0]-q[0],p[1]-q[1])
        if d<best[0]:
            l=math.sqrt(L); off=(p[0]-a[0])*dz/l-(p[1]-a[1])*dx/l   # same sign as Corridor.at: +off = (t.y,-t.x)
            best=(d,S[i]+t*l,off)
    return best
def inside(p,P):
    c=False
    for i in range(len(P)):
        a,b=P[i],P[i-1]
        if (a[1]>p[1])!=(b[1]>p[1]) and p[0]<(b[0]-a[0])*(p[1]-a[1])/(b[1]-a[1])+a[0]: c=not c
    return c
D='/Volumes/New Volume/Projects/OctoberHunters/data/'; out=[]
for fn in ('zayed_osm.json','mehwar_full_osm.json'):
    for e in json.load(open(D+fn))['elements']:
        t=e.get('tags',{}); n=t.get('name') or t.get('brand')
        if not n or t.get('highway') and e['type']=='way': continue
        P=[]
        if e['type']=='node': c=f(e['lat'],e['lon'])
        elif 'geometry' in e:
            P=[f(g['lat'],g['lon']) for g in e['geometry'] if g]; c=(sum(p[0] for p in P)/len(P),sum(p[1] for p in P)/len(P))
        else: continue
        d,s,off=near(c)
        if d>420: continue
        kind=[f'{k}={t[k]}' for k in('shop','amenity','building','tourism','office','leisure','landuse','barrier','brand') if k in t]
        hit=[ ('B',i,b['name']) for i,b in enumerate(W['buildings']) if inside(c,b['p'])]+[('I',i) for i,b in enumerate(W['infill']) if inside(c,b['p'])]
        out.append((round(s),round(off),n,t.get('name:en',''),' '.join(kind),hit,len(P)))
out.sort(key=lambda o:o[0]); seen=set()
for o in out:
    if (o[0],o[2]) in seen: continue
    seen.add((o[0],o[2])); print(*o,sep=' | ')
