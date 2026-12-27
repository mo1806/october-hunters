"""Real building footprints around the first stretch, in game metres (x right, z back, eastbound centre line = x 0)."""
import json, math
D = json.load(open('/Volumes/New Volume/Projects/OctoberHunters/data/zayed_osm.json'))['elements']
LA0, LO0 = 30.02, 31.00
def xy(p): return ((p['lon'] - LO0) * 111320 * math.cos(math.radians(LA0)), (p['lat'] - LA0) * 110574)
A = ((31.00156 - LO0) * 96390, (30.01484 - LA0) * 110574); B = ((31.00674 - LO0) * 96390, (30.01823 - LA0) * 110574)
L = math.hypot(B[0] - A[0], B[1] - A[1]); tx, ty = (B[0] - A[0]) / L, (B[1] - A[1]) / L
out = []
for e in D:
    if 'building' not in e.get('tags', {}) or 'geometry' not in e: continue
    g = [xy(p) for p in e['geometry']][:-1]
    q = [((x - A[0]) * ty - (y - A[1]) * tx, -((x - A[0]) * tx + (y - A[1]) * ty)) for x, y in g]
    cx = sum(p[0] for p in q) / len(q); cz = sum(p[1] for p in q) / len(q)
    if -1300 < cz < 500 and abs(cx) < 600:
        t = e['tags']; lv = t.get('building:levels')
        out.append({'pts': [[round(a, 2), round(b, 2)] for a, b in q], 'levels': float(lv) if lv else 0, 'name': t.get('name', ''), 'kind': t['building']})
json.dump({'heading_deg': math.degrees(math.atan2(tx, ty)), 'buildings': out}, open('/Users/mohamedhany/Games/OctoberHunters/data/stretch.json', 'w'), ensure_ascii=False)
print('heading', round(math.degrees(math.atan2(tx, ty)), 1), 'buildings', len(out)); [print(round(b['pts'][0][0]), round(b['pts'][0][1]), b['kind'], b['levels'], b['name']) for b in out]
