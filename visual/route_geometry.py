"""Run from game root with numpy and shapely 2. Pass path to mehwar_full_osm.json."""
import json
import math
from pathlib import Path
import sys
import numpy as np
import shapely as sh

def read(path):
    return json.loads(Path(path).read_text(encoding='utf-8'))

def plot(q, route):
    s = q['s']
    x = np.array(route.interpolate(s+2).coords[0])-route.interpolate(s-2).coords[0]
    x /= np.linalg.norm(x)
    z = np.array([-x[1], x[0]])
    o = np.array(route.interpolate(s).coords[0])-z*q['off']
    w, d = q['w']/2, q['d']
    return sh.Polygon(np.array([[-w,0],[w,0],[w,-d],[-w,-d]]) @ np.stack([x,z])*np.sign(q['off'])+o)

j = read('data/road.json')
names = read('data/names.json')
R = sh.LineString(j['rt'])
s = np.arange(0,6310,2)
sample = sh.line_interpolate_point(R,s)
asphalt = []
checked = 0
for k in range(3):
    w = read(f'data/w/p{k}.json')
    r = w['roads'][0]
    assert r['lanes']==4 and r['half']==7.2
    points = np.array(r['p'])+j['org'][k]
    if k:
        gap = np.linalg.norm(asphalt[-1].coords[-1]-points[0])
        print('asphalt seam',k,'metres',round(gap,4))
        assert gap < .015
    asphalt.append(sh.LineString(points))
    if k==2:
        break
    route = sh.LineString(w['route'])
    ways = sh.union_all([sh.LineString(b['p']).buffer(b['half']) for b in w['roads'] if not b['bridge'] and len(b['p'])>=2])
    shells = sh.union_all([sh.Polygon(b['p']).buffer(0) for b in w['infill']+w['buildings']])
    seen = []
    for q in w['places']:
        f = plot(q,route)
        for what,geom in [('street',ways),('building',shells)]+seen:
            overlap = f.intersection(geom).area
            assert overlap < .01,(q['name'],what,overlap)
        assert any(n==q['name'] and side*q['off']>0 and abs(m-w['base']-q['s'])<1 for m,side,n in names),q['name']
        seen.append((q['name'],f))
        checked += 1
assert not any('أوبرا' in q[2] for q in names)
print('plots checked for footprint overlap and HUD name/side',checked)
d = sh.distance(sample,sh.MultiLineString(asphalt))
print('asphalt vs physics centreline max m',round(d.max(),4))
assert d.max()<.10
if len(sys.argv)>1:
    osm = read(sys.argv[1])
    scale = math.cos(math.radians(30.02))*111320
    ref = sh.MultiLineString([[((p['lon']-31)*scale,(30.02-p['lat'])*110574) for p in b['geometry']]
        for b in osm['elements'] if b.get('tags',{}).get('highway') in ('motorway','trunk','primary') and 'geometry' in b])
    delta = sh.distance(sample,ref)
    print('OSM',osm['osm3s']['timestamp_osm_base'],'nearest major road at',len(s),'points in first 6309 m')
    print('median / 95th / max m',np.round(np.percentile(delta,[50,95,100]),3),'peak location',s[delta.argmax()])
