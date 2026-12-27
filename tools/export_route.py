"""Real eastbound centre line, Mall of Arabia to Hyper One, from OpenStreetMap: length, bends, bridges."""
import json, math
D = json.load(open('/Volumes/New Volume/Projects/OctoberHunters/data/mehwar_full_osm.json'))['elements']
LA0, LO0 = 30.02, 31.00
def xy(p): return ((p['lon'] - LO0) * 111320 * math.cos(math.radians(LA0)), (p['lat'] - LA0) * 110574)
W = [([xy(p) for p in w['geometry']], w) for w in D if w['tags'].get('name') == 'محور 26 يوليو' and w['tags']['highway'] in ('trunk', 'motorway')]
W = [(g, w) for g, w in W if g[-1][0] > g[0][0]]
key = lambda p: (round(p[0], 1), round(p[1], 1))
start = {}
for g, w in W: start.setdefault(key(g[0]), []).append((g, w))
best = min(W, key=lambda a: min(math.hypot(p[0] + 2600, p[1] + 1905) for p in a[0]))
chain, tags, cur, seen = [], [], best, set()
while cur and id(cur[1]) not in seen:
    seen.add(id(cur[1])); g, w = cur
    chain += g if not chain else g[1:]; tags.append((w['tags'].get('lanes'), w['tags'].get('bridge'), w['tags'].get('maxspeed'), round(g[0][0])))
    n = start.get(key(g[-1]), []); cur = n[0] if n else None
chain = [p for p in chain if -2700 < p[0] < 2450]
L = [0]
for a, b in zip(chain, chain[1:]): L.append(L[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
def at(s):
    for i in range(len(L) - 1):
        if L[i] <= s <= L[i + 1]:
            t = (s - L[i]) / max(L[i + 1] - L[i], 1e-9); return tuple(chain[i][k] + t * (chain[i + 1][k] - chain[i][k]) for k in (0, 1))
print('length km', round(L[-1] / 1000, 3), 'points', len(chain), 'ways', len(tags)); print(tags)
prev = None
for s in range(0, int(L[-1]) - 100, 200):
    a, b = at(s), at(s + 100); h = math.degrees(math.atan2(b[0] - a[0], b[1] - a[1]))
    d = 0 if prev is None else (h - prev + 180) % 360 - 180; prev = h
    print(f'{s:5d} m  heading {h:6.1f}  turn {d:+6.1f} {"RIGHT" if d > 3 else "LEFT" if d < -3 else ""}  x {a[0]:.0f} y {a[1]:.0f}')
json.dump({'points': chain, 'dist': L}, open('/Users/mohamedhany/Games/OctoberHunters/data/route.json', 'w'))
