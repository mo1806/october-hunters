#!/usr/bin/env python3
"""bake_mall.py <relation.json>: data/mall.json from the outline of Mall of Arabia in OpenStreetMap (relation 13478008, `out geom`).
Everything in the mall's own frame: x along the race road, z towards it, origin = face(300, 122) of the first stretch.
Needs shapely 2.1. The outline, the roof, the pavement around it, the car parks between the aisles, and what has to make room."""
import json, math, os, sys, bisect
import numpy as np, shapely
from shapely import LineString, Polygon, MultiPolygon, box
from shapely.ops import unary_union
G = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
LA0, LO0 = 30.02, 31.00
xz = lambda p: ((p['lon'] - LO0) * 111320 * math.cos(math.radians(LA0)), -(p['lat'] - LA0) * 110574)
W = json.load(open(G + '/data/w/p2.json')); rt = W['route']; rs = [0.0]
for a, b in zip(rt, rt[1:]): rs.append(rs[-1] + math.dist(a, b))
def at(s, off):   # the same as corridor.gd
    i = min(max(bisect.bisect_left(rs, s) - 1, 0), len(rs) - 2); f = (s - rs[i]) / (rs[i + 1] - rs[i])
    a, b = rt[max(i - 1, 0)], rt[min(i + 2, len(rs) - 1)]; d = math.dist(a, b); t = ((b[0] - a[0]) / d, (b[1] - a[1]) / d)
    return rt[i][0] + (rt[i + 1][0] - rt[i][0]) * f + t[1] * off, rt[i][1] + (rt[i + 1][1] - rt[i][1]) * f - t[0] * off
a, b = at(298, 0), at(302, 0); d = math.dist(a, b); X = ((b[0] - a[0]) / d, (b[1] - a[1]) / d); Z = (-X[1], X[0]); O = at(300, 122)
loc = lambda p: ((p[0] - O[0]) * X[0] + (p[1] - O[1]) * X[1], (p[0] - O[0]) * Z[0] + (p[1] - O[1]) * Z[1])
out = lambda p: (O[0] + p[0] * X[0] + p[1] * Z[0], O[1] + p[0] * X[1] + p[1] * Z[1])
r1 = lambda q: [round(v, 2) for v in q]
rel = [e for e in json.load(open(sys.argv[1]))['elements'] if e['id'] == 13478008][0]
ring = lambda role: [Polygon([loc(xz(q)) for q in w['geometry']]).buffer(0) for w in rel['members'] if w['role'] == role and 'geometry' in w]
body = ring('outer')[0]; yards = ring('inner'); clean = lambda p, t=0.35: shapely.simplify(p, t)
mall = clean(body).difference(unary_union([clean(y) for y in yards]))
def tris(g):
    v = []
    for t in shapely.constrained_delaunay_triangles(g).geoms:
        c = list(t.exterior.coords)[:3]
        if t.area < 0.02: continue
        if (c[1][0] - c[0][0]) * (c[2][1] - c[0][1]) - (c[1][1] - c[0][1]) * (c[2][0] - c[0][0]) < 0: c.reverse()
        v += [r1(q) for q in c]
    return v
# the long blue roof: rings one inside the other, each a little higher; every triangle hangs between two of them
def roof(g):
    G_ = [(6.0, 0.0), (6.0, 2.2), (9.5, 4.0), (13.5, 5.2), (18.0, 5.8)]; v = []; low = g.buffer(-6.0, join_style=1, quad_segs=3)
    low = shapely.simplify(max(low.geoms, key=lambda q: q.area) if isinstance(low, MultiPolygon) else low, 0.5); prev, h0 = low, 2.2
    for off, h in G_[2:]:
        nxt = shapely.simplify(low.buffer(-(off - 6.0), quad_segs=3), 0.5); band = prev.difference(nxt)
        for t in shapely.constrained_delaunay_triangles(band).geoms:
            c = list(t.exterior.coords)[:3]
            if t.area < 0.05: continue
            if (c[1][0] - c[0][0]) * (c[2][1] - c[0][1]) - (c[1][1] - c[0][1]) * (c[2][0] - c[0][0]) < 0: c.reverse()
            for q in c: v.append(r1((q[0], h0 if prev.boundary.distance(shapely.Point(q)) < 0.02 else h, q[1])))
        prev, h0 = nxt, h
        if nxt.is_empty: break
    if not prev.is_empty: v += [r1((q[0], h0, q[1])) for q in tris(prev)]
    return v, [[r1(q) for q in r.coords[:-1]] for p in ([low] if low.geom_type == 'Polygon' else low.geoms) for r in [p.exterior, *p.interiors]]
# IKEA is a box of its own at the back
ikea = box(258, -345, 428, -262).intersection(mall); rest = mall.difference(box(255, -345, 430, -258))
rest = max(rest.geoms, key=lambda q: q.area) if rest.geom_type == 'MultiPolygon' else rest
sky, curb = roof(rest)
# streets around, for the pavement and the car parks
near = []
for r in W['roads']:
    p = [loc(q) for q in r['p']]
    if len(p) > 1 and LineString(p).distance(body) < 130: near.append((LineString(p), r['half'] + r['sh'], r['k']))
street = unary_union([l.buffer(h) for l, h, _ in near])
walk = body.buffer(9.0).difference(body.buffer(0.01)).difference(street.buffer(0.2)); walk = unary_union([g for g in getattr(walk, 'geoms', [walk]) if g.area > 25])
field = box(-168, -52, 575, 58)
face_ = [f for f in field.buffer(30).difference(street).geoms if 90 < f.area < 1500 and field.contains(f.centroid) and not f.intersects(body.buffer(3)) and f.centroid.x < 510]   # what lies between the aisles
lot = unary_union([f.buffer(0.4) for f in face_]).difference(body.buffer(9))
rng = np.random.default_rng(300); slots = []; taken = []; allpark = unary_union(face_).buffer(0.3)
for l, h, k in near:
    if k != 'service' or not field.contains(l.centroid) or l.centroid.x > 510: continue
    c = list(l.coords); dx, dz = c[-1][0] - c[0][0], c[-1][1] - c[0][1]
    if abs(dz) < 22 or abs(dx) > abs(dz) * 0.35: continue
    n = int((l.length - 7) / 2.75)
    for side in (-1, 1):
        for i in range(n):
            q = l.interpolate(3.5 + (i + 0.5) * 2.75); e = l.interpolate(3.6 + (i + 0.5) * 2.75); u = ((e.x - q.x) / 0.1, (e.y - q.y) / 0.1); v = (-u[1] * side, u[0] * side)
            m = (q.x + v[0] * (h + 2.7), q.y + v[1] * (h + 2.7)); foot = box(m[0] - 2.5, m[1] - 1.2, m[0] + 2.5, m[1] + 1.2)
            if not allpark.contains(shapely.Point(m)) or foot.intersection(street).area > 0.6 or any(foot.intersection(t).area > 0.3 for t in taken): continue
            taken.append(foot); w = out(m); dw = (X[0] * v[0] + Z[0] * v[1], X[1] * v[0] + Z[1] * v[1]); turn = -1 if rng.random() < .35 else 1
            full = rng.random() < .62   # colour -1: only the painted lines
            slots.append([round(w[0], 2), round(w[1], 2), round(math.atan2(dw[0] * turn, dw[1] * turn) + rng.normal(0, .012), 3), int(rng.integers(0, 6)) if full else -1, 1 if rng.random() < .13 else 0])
used = [f for f in face_ if any(f.buffer(0.3).contains(shapely.Point(t.centroid)) for t in taken)]; verge = unary_union([f for f in face_ if f not in used]).difference(body.buffer(9)); lot = unary_union([f.buffer(0.4) for f in used])
# palms along the front pavement, away from doors
gates = [-6.5, 88, 178, 286, 377]; palms = []; f = body.exterior; n = int(f.length / 13)
for i in range(n):
    q = f.interpolate(i * 13.0); e = f.interpolate(i * 13.0 + 0.5); u = (e.x - q.x, e.y - q.y); L = math.hypot(*u) or 1; nrm = (u[1] / L, -u[0] / L); p = shapely.Point(q.x + nrm[0] * 5.0, q.y + nrm[1] * 5.0)
    if body.contains(p): p = shapely.Point(q.x - nrm[0] * 5.0, q.y - nrm[1] * 5.0)
    if p.y > -80 and walk.buffer(-1.2).contains(p) and all(abs(p.x - g) > 12 for g in gates): palms.append(r1((p.x, p.y)) + [round(0.92 + 0.16 * rng.random(), 2)])
# what has to make room: anything standing in here goes (visual/mall.gd)
hull = lambda g: [r1(q) for q in shapely.simplify(max(getattr(g, 'geoms', [g]), key=lambda q: q.area), 1.0).exterior.coords[:-1]]
zone = [hull(body.buffer(9)), hull(unary_union([lot, verge]).buffer(4).difference(box(180, -60, 900, 99))), hull(unary_union([lot, verge]).buffer(4).difference(box(-900, -60, 200, 99)))]
yard = [clean(y.buffer(-3.0)) for y in yards]
data = {'source': 'OpenStreetMap relation 13478008, (c) OpenStreetMap contributors, ODbL', 'outer': [r1(q) for q in shapely.geometry.polygon.orient(clean(body), 1).exterior.coords[:-1]],
    'inner': [[r1(q) for q in shapely.geometry.polygon.orient(clean(y), 1).exterior.coords[:-1]] for y in yards], 'flat': tris(mall), 'sky': sky, 'curb': curb, 'walk': tris(walk), 'lot': tris(lot), 'lawn': [v for y in yard for v in tris(y)],
    'slots': slots, 'palms': palms, 'verge': tris(verge), 'zone': zone}
json.dump(data, open(G + '/data/mall.json', 'w'), separators=(',', ':'), ensure_ascii=False)
print({k: len(v) for k, v in data.items() if k != 'source'}, os.path.getsize(G + '/data/mall.json') // 1024, 'KB')
if len(sys.argv) > 2:
    from PIL import Image, ImageDraw
    im = Image.new('RGB', (1500, 720), (235, 225, 205)); D = ImageDraw.Draw(im); S = 1.6; T = lambda q: (q[0] * S + 430, q[-1] * S + 600)
    for l, h, _ in near: D.line([T(q) for q in l.coords], fill=(150, 150, 150), width=max(1, int(2 * h * S)))
    def tr(v, c):
        for i in range(0, len(v), 3): D.polygon([T(q) for q in v[i:i + 3]], fill=c, outline=tuple(int(x * .85) for x in c))
    tr(data['lot'], (110, 110, 115)); tr(data['verge'], (150, 170, 100)); tr(data['walk'], (205, 170, 130)); tr(data['flat'], (225, 215, 195)); tr(data['lawn'], (130, 160, 90)); tr(sky, (130, 200, 220))
    for q in slots: D.rectangle([T(loc(q))[0] - 3, T(loc(q))[1] - 2, T(loc(q))[0] + 3, T(loc(q))[1] + 2], fill=(200, 40, 40) if q[3] >= 0 else (240, 240, 240))
    for q in palms: D.ellipse([T(q[:2])[0] - 3, T(q[:2])[1] - 3, T(q[:2])[0] + 3, T(q[:2])[1] + 3], fill=(0, 120, 0))
    for i, q in enumerate(data['outer']):
        if i % 2 == 0: D.text(T(q), str(i), fill=(160, 0, 160))
    im.save(sys.argv[2])
