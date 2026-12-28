# The housing areas of the real map: which house belongs to which compound (so it gets that compound's look),
# and the compound walls with their gaps where a street goes in. Writes data/estates.json.
# Run after tools/export_world.py; the order of world.json "infill" is the key.
import json,math,random
import shapely
from shapely import Polygon,LineString,Point,box
from shapely.ops import unary_union
random.seed(26)
W=json.load(open('data/world.json')); R=LineString(W['route'])
k0=math.cos(math.radians(30.02))*111320; f=lambda q:((q['lon']-31.0)*k0,-(q['lat']-30.02)*110574)
D='/Volumes/New Volume/Projects/OctoberHunters/data/'; els={}
for fn in ('zayed_osm.json','mehwar_full_osm.json'):
    for e in json.load(open(D+fn))['elements']: els.setdefault((e['type'],e['id']),e)
# looks: 0 town, 1 Khamayel (peach, tiled corner roofs), 2 modern white and grey, 3 white stone villas, 4 classic beige, 5 public blocks, 6 modern apartments
AREA=[(690997905,4,(3,4),'classic'),(256064627,2,(2,3),'white'),(642043225,2,(2,3),'white'),(642043226,3,(2,3),'white'),(691627328,3,(2,3),'white'),(642043227,3,(3,3),'white'),
 (642043229,3,(2,3),'white'),(98821507,4,(2,3),'classic'),(692933353,1,(4,5),'peach'),(696671261,4,(2,3),'classic'),(696671262,2,(2,3),'white'),(691395677,4,(3,4),'classic'),
 (691395672,5,(5,5),''),(692774610,5,(5,5),''),(691000010,5,(5,5),''),(691000011,5,(5,5),'')]+[(i,5,(5,5),'') for i in (691680880,691680882,691680888,691680890,691680897,691680898,691680899,691680900)]
areas=[]
for i,st,fl,wall in AREA:
    e=els[('way',i)]; P=Polygon([f(q) for q in e['geometry']]).buffer(0); areas.append(dict(P=P,st=st,fl=fl,wall=wall,name=e['tags'].get('name','')))
road=unary_union([LineString(r['p']).buffer(r['half']+r['sh']+1.2,cap_style='flat') for r in W['roads'] if len(r['p'])>1]); shapely.prepare(road)
home=[Polygon(b['p']) for b in W['infill']]; tree=shapely.STRtree(home); other=unary_union([Polygon(b['p']).buffer(1.5) for b in W['buildings'] if len(b['p'])>2])
pl=json.load(open('data/places.json')); gates=[p for p in pl['places'] if p['kind']=='gate']
def frame(s,off):
    a=R.interpolate(max(0,s-2)); b=R.interpolate(s+2); c=R.interpolate(s); l=math.hypot(b.x-a.x,b.y-a.y) or 1; u=((b.x-a.x)/l,(b.y-a.y)/l); return (c.x+u[1]*off,c.y-u[0]*off),u
plots=[]
for p in pl['places']:
    c,u=frame(p['s'],p['off']); sg=1 if p['off']>0 else -1; v=(u[1]*sg,-u[0]*sg); h=p['w']/2+1; plots.append(Polygon([(c[0]+u[0]*x+v[0]*z,c[1]+u[1]*x+v[1]*z) for x,z in((-h,-14),(h,-14),(h,p['d']+1),(-h,p['d']+1))]))
plots=unary_union(plots); drop=set(); walls=[]
for a in areas:
    if not a['wall']: continue
    ring=a['P'].buffer(-1.0).simplify(0.6)
    for q in getattr(ring,'geoms',[ring]):
        free=q.exterior.intersection(R.buffer(270)).difference(road).difference(other).difference(plots)
        for l in getattr(free,'geoms',[free]):
            if l.is_empty or l.length<5: continue
            for i in tree.query(l.buffer(2.0),'intersects'): drop.add(int(i))
            walls.append(dict(k=a['wall'],p=[[round(x,2),round(z,2)] for x,z in l.coords]))
# join pieces that only touch because the ring starts there
look=[]; n={}
for i,b in enumerate(W['infill']):
    c=home[i].centroid; st=0; fl=b['floors']
    for a in areas:
        if a['P'].contains(c):
            st=a['st']; fl=random.randint(*a['fl']); n[a['name']]=n.get(a['name'],0)+1
            if st==2 and R.distance(c)>120 and random.random()<.5: st,fl=6,5
            break
    q=b['p']; near=R.interpolate(R.project(c)); best=max(range(4),key=lambda k:((q[k][0]+q[(k+1)%4][0])/2-c.x)*(near.x-c.x)+((q[k][1]+q[(k+1)%4][1])/2-c.y)*(near.y-c.y))
    e=[math.dist(q[k],q[(k+1)%4]) for k in range(4)]
    look.append([st,fl,best])
# gardens round the houses of the compounds, with trees and palms
grass=[]; trees=[]; palms=[]; own=unary_union([Polygon(b['p']).buffer(2.2) for b in W['buildings'] if len(b['p'])>2]+[h.buffer(1.6) for i,h in enumerate(home) if i not in drop]+[LineString(w['p']).buffer(1.6) for w in walls]+[plots]); shapely.prepare(own)
have=shapely.STRtree([Point(t[0],t[1]) for k in('trees','palms') for t in W[k]]); near=R.buffer(300)
rest=unary_union([a['P'] for a in areas]); town=R.buffer(135).difference(rest)   # the free-standing houses near the road have gardens too
for a in areas+[dict(P=town,wall='town')]:
    if not a['wall']: continue
    hs=[home[i].buffer(7.5,join_style='mitre') for i in range(len(home)) if i not in drop and a['P'].contains(home[i].centroid) and home[i].distance(R)<240]
    G=unary_union(hs).intersection(a['P'].buffer(-1)).difference(road).difference(plots).difference(unary_union([Polygon(b['p']).buffer(1) for b in W['buildings'] if len(b['p'])>2])).buffer(-.6).buffer(.6).simplify(.5)
    for t in getattr(shapely.constrained_delaunay_triangles(G),'geoms',[]): grass+=[[round(x,2),round(z,2)] for x,z in list(t.exterior.coords)[:3]]
    x0,z0,x1,z1=G.bounds; put=[]
    for _ in range(int(G.area/75)):
        x,z=random.uniform(x0,x1),random.uniform(z0,z1); q=Point(x,z); d=R.distance(q)
        if d>190 or not G.contains(q) or own.contains(q) or len(have.query(q.buffer(4),'intersects')) or any((x-u)**2+(z-v)**2<30 for u,v in put): continue
        put.append((x,z)); (palms if random.random()<.22 else trees).append([round(x,2),round(z,2),round(random.uniform(.7,1.15),2)])
json.dump(dict(grass=grass,trees=trees,palms=palms,look=look,drop=sorted(drop),walls=walls),open('data/estates.json','w'),separators=(',',':'))
print(n); print('grass',len(grass)//3,'trees',len(trees),'palms',len(palms)); print('dropped',len(drop),'walls',len(walls),round(sum(LineString(w['p']).length for w in walls)),'m; looks',{k:sum(1 for l in look if l[0]==k) for k in range(7)})
