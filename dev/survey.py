"""Cut across the corridor every 250 m and list what the map has on each side."""
import json, math
D = json.load(open('/Volumes/New Volume/Projects/OctoberHunters/data/zayed_osm.json'))['elements']
LA0, LO0 = 30.02, 31.00
def xy(p): return ((p['lon'] - LO0) * 111320 * math.cos(math.radians(LA0)), (p['lat'] - LA0) * 110574)
W = [(e, [xy(p) for p in e['geometry']]) for e in D if 'geometry' in e]
main = [(e, g) for e, g in W if e['tags'].get('name') == 'محور 26 يوليو' and e['tags'].get('highway') in ('trunk', 'motorway')]
east = [(e, g) for e, g in main if g[-1][0] > g[0][0]]
pts = [(p, q) for e, g in east for p, q in zip(g, g[1:]) if 30.970 < p[0] / 96400 + LO0 < 31.027]
def near(x):
    for p, q in pts:
        if min(p[0], q[0]) <= x < max(p[0], q[0]):
            t = (x - p[0]) / (q[0] - p[0]); L = math.hypot(q[0] - p[0], q[1] - p[1])
            return (x, p[1] + t * (q[1] - p[1])), ((q[0] - p[0]) / L, (q[1] - p[1]) / L)
for x in range(-2600, 2500, 250):
    r = near(x)
    if not r: print(x, 'gap'); continue
    (cx, cy), (tx, ty) = r; nx, ny = -ty, tx; hits = []
    for e, g in W:
        t = e['tags']; k = t.get('highway') or t.get('railway')
        if not k or k in ('footway', 'service', 'path', 'steps'): continue
        for p, q in zip(g, g[1:]):
            a = (p[0] - cx) * tx + (p[1] - cy) * ty; b = (q[0] - cx) * tx + (q[1] - cy) * ty
            if a * b <= 0 and a != b:
                s = a / (a - b); o = ((p[0] + s * (q[0] - p[0]) - cx) * nx + (p[1] + s * (q[1] - p[1]) - cy) * ny)
                if abs(o) < 110: hits.append((round(o), f"{k}{'/' + t['lanes'] if 'lanes' in t else ''}{'^' if t.get('bridge') else ''}"))
    nb = [round(min(math.hypot(px - cx, py - cy) for px, py in g)) for e, g in W if 'building' in e['tags'] and min(math.hypot(px - cx, py - cy) for px, py in g) < 220]
    print(x, f'{LA0 + cy / 110574:.5f},{LO0 + cx / 96400:.5f}', sorted(set(hits)), 'buildings', len(nb))
