# Housing areas near the corridor from the map: where their edge meets the road.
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
D='/Volumes/New Volume/Projects/OctoberHunters/data/'; from collections import Counter; seen=set(); out=[]; un=Counter()
for fn in ('zayed_osm.json','mehwar_full_osm.json'):
    for e in json.load(open(D+fn))['elements']:
        t=e.get('tags',{})
        if e['id'] in seen: continue
        seen.add(e['id']); g=e.get('geometry') or [m for q in e.get('members',[]) for m in q.get('geometry',[])]; k=t.get('landuse') or t.get('place') or t.get('residential') or (t.get('barrier') if t.get('barrier') in('gate','wall','lift_gate') else None) or ('apartments' if t.get('building') in('apartments','residential','house','villa') else None)
        if not k: continue
        P=[f(q['lat'],q['lon']) for q in g if q] or ([f(e['lat'],e['lon'])] if 'lat' in e else [])
        if not P: continue
        N=[n for n in map(near,P)]; d=min(N)
        if d[0]>520: continue
        front=[n[1] for n in N if n[0]<d[0]+60]
        if not (t.get('name') or t.get('name:en')): un[k]+=1; continue
        out.append((round(min(front)),round(max(front)),round(d[2]),k,t.get('name'),t.get('name:en',''),len(P)))
for o in sorted(out): print(*o,sep=' | ')
print(un)
