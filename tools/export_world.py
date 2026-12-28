"""The real corridor for the game, Mall of Arabia to Hyper One, from OpenStreetMap (ODbL).
Game frame: x = east, z = south, metres, origin 30.02 N 31.00 E. Writes data/world.json."""
import json, math, sys, numpy as np, shapely
P = '/Volumes/New Volume/Projects/OctoberHunters/data/'
OUT = '/Users/mohamedhany/Games/OctoberHunters/data/world.json'
LA0, LO0 = 30.02, 31.00
def xz(p): return ((p['lon'] - LO0) * 111320 * math.cos(math.radians(LA0)), -(p['lat'] - LA0) * 110574)
D = {e['id']: e for f in ('zayed_osm.json', 'mehwar_full_osm.json') for e in json.load(open(P + f))['elements']}
D = [e for e in D.values() if 'geometry' in e]
R = json.load(open(OUT.replace('world', 'route')))
route = np.array([(x, -y) for x, y in R['points']])

def resample(p, step):
    p = np.asarray(p, float); keep = np.r_[True, np.hypot(*np.diff(p, axis=0).T) > 0.05]; p = p[keep]
    if len(p) < 2: return p
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]; n = max(2, int(round(s[-1] / step)) + 1); t = np.linspace(0, s[-1], n)
    return np.c_[np.interp(t, s, p[:, 0]), np.interp(t, s, p[:, 1])]
def smooth(p, sigma, step=4.0):
    # the map draws bends as straight pieces; a real road is a curve. End points stay where they are.
    p = resample(p, 1.0); n = len(p); r = int(sigma * 3)
    if n < 6: return resample(p, step)
    r = min(r, n - 1); a = 2 * p[0] - p[r:0:-1]; b = 2 * p[-1] - p[-2:-r - 2:-1]
    k = np.exp(-0.5 * (np.arange(-r, r + 1) / sigma) ** 2); k /= k.sum(); q = np.vstack([a, p, b])
    q = np.c_[np.convolve(q[:, 0], k, 'valid'), np.convolve(q[:, 1], k, 'valid')]
    return resample(q, step)
def chain(ways):
    # joins ways end to end so smoothing also rounds the joints
    key = lambda p: (round(p[0], 1), round(p[1], 1)); g = [[tuple(xz(p)) for p in w['geometry']] for w in ways]; out = []
    starts, ends = {}, {}
    for i, a in enumerate(g): starts.setdefault(key(a[0]), []).append(i); ends.setdefault(key(a[-1]), []).append(i)
    used = set()
    def heading(a, b): return math.atan2(b[1] - a[1], b[0] - a[0])
    for i in sorted(range(len(g)), key=lambda i: len(ends.get(key(g[i][0]), []))):
        if i in used: continue
        used.add(i); c = list(g[i])
        while True:
            n = [j for j in starts.get(key(c[-1]), []) if j not in used]
            if not n: break
            j = min(n, key=lambda j: abs((heading(g[j][0], g[j][1]) - heading(c[-2], c[-1]) + math.pi) % (2 * math.pi) - math.pi))
            if abs((heading(g[j][0], g[j][1]) - heading(c[-2], c[-1]) + math.pi) % (2 * math.pi) - math.pi) > 0.9: break
            used.add(j); c += g[j][1:]
        out.append(c)
    return out
RT = smooth(route, 22); RS = np.r_[0, np.cumsum(np.hypot(*np.diff(RT, axis=0).T))]
LINE = shapely.LineString(RT)
def dist(p): return shapely.distance(shapely.points(np.asarray(p, float)), LINE)
def clip(p, far):
    # pieces of a line that stay near the corridor
    ok = dist(p) < far; out = []; a = None
    for i, k in enumerate(np.r_[ok, False]):
        if k and a is None: a = i
        if not k and a is not None:
            if i - a > 2: out.append(p[a:i])
            a = None
    return out
# class: half width of the lanes, lanes, shoulder, height, corridor distance kept, smoothing
C = {'trunk': (7.2, 4, .7, .100, 500, 22), 'motorway': (7.2, 4, .7, .100, 500, 22), 'secondary': (5.0, 3, .4, .094, 420, 16), 'primary': (5.6, 3, .4, .088, 420, 16),
     'trunk_link': (2.6, 1, .5, .082, 420, 7), 'primary_link': (3.0, 1, .5, .076, 420, 9), 'secondary_link': (2.8, 1, .4, .072, 420, 7), 'tertiary': (3.6, 2, .3, .066, 380, 9),
     'tertiary_link': (2.6, 1, .3, .062, 300, 6), 'unclassified': (3.3, 2, .3, .056, 330, 6), 'residential': (2.9, 1, .3, .050, 330, 5), 'service': (2.5, 1, .2, .044, 190, 3)}
roads = []
for k, (half, lanes, sh, y, far, sg) in C.items():
    groups = {}
    for w in D:
        if w['tags'].get('highway') == k: groups.setdefault((bool(w['tags'].get('bridge')), w['tags'].get('name', '')), []).append(w)
    for (br, name), ways in groups.items():
        h, l = half, lanes
        for c in chain(ways):
            for p in clip(smooth(c, sg), far): roads.append(dict(k=k, name=name, half=h, lanes=l, sh=sh, y=y, bridge=br, p=p))
ground = [i for i, r in enumerate(roads) if not r['bridge']]
area = np.array([shapely.LineString(roads[i]['p']).buffer(roads[i]['half'] + roads[i]['sh'], cap_style='flat') for i in ground]); tree = shapely.STRtree(area)
def others(i, pad, kinds=None):
    # asphalt of the other ground level roads around road i
    q = [k for k in tree.query(shapely.LineString(roads[i]['p']).buffer(75)) if ground[k] != i and (not kinds or roads[ground[k]]['k'] in kinds)]
    u = shapely.union_all(area[q]).buffer(pad) if q else shapely.Polygon(); shapely.prepare(u); return u
def left(p):
    t = np.gradient(p, axis=0); t /= np.maximum(np.hypot(*t.T), 1e-9)[:, None]; return np.c_[t[:, 1], -t[:, 0]]   # seen from above, z = south
def runs(mask, least):
    out = []; a = None
    for i, k in enumerate(np.r_[mask, False]):
        if k and a is None: a = i
        if not k and a is not None:
            if i - a >= least: out.append((a, i))
            a = None
    return out
kerbs, strips = [], []
BIG = ('trunk', 'motorway', 'secondary', 'primary')
for i, r in enumerate(roads):
    if r['k'] not in BIG or r['bridge']: continue
    p = resample(r['p'], 2.0); n = left(p); w = r['half'] + r['sh']; near, big = others(i, .05), others(i, 0, BIG)
    for s in (1, -1):
        e = p + s * n * (w + .16); free = ~shapely.contains_xy(near, e)
        for a, b in runs(free, 5): kerbs.append(e[a:b])
        # raised strip up to the next big road, when that is close (separator or median)
        gap = np.full(len(p), 0.0); open_ = free.copy()
        for g in np.arange(.8, 60, .5):
            on = shapely.contains_xy(big, p + s * n * (w + g)); new = on & (gap == 0); gap[new] = g
        ok = free & (gap > 1.0)
        for a, b in runs(ok, 5):
            A = p[a:b] + s * n[a:b] * (w + .30); B = p[a:b] + s * n[a:b] * (w + gap[a:b] - .30)[:, None]
            strips.append(dict(a=A, b=B, w=float(np.median(gap[a:b])), s=s))
# each gap is seen from both roads: keep the first
kept, cells = [], set()
for q in strips:
    mid = (q['a'] + q['b']) / 2; c = [(int(x // 6), int(z // 6)) for x, z in mid]; new = np.array([k not in cells and all((k[0] + dx, k[1] + dz) not in cells for dx in (-1, 0, 1) for dz in (-1, 0, 1)) for k in c])
    for a, b in runs(new, 5): kept.append(dict(a=q['a'][a:b], b=q['b'][a:b], w=q['w'], s=q['s']))
    cells |= {k for k, f in zip(c, new) if f}
mono = []
for c in chain([w for w in D if w['tags'].get('railway') == 'monorail']):
    for p in clip(smooth(c, 25), 320):
        if len(p) > 20: mono.append(p)
build = []
def inside(w): g = np.array([xz(p) for p in w['geometry']]); return g if dist(g).min() < 520 else None
for w in D:
    t = w['tags']
    if t.get('building', 'no') in ('no', 'roof'): continue
    g = inside(w)
    if g is None: continue
    if np.allclose(g[0], g[-1]): g = g[:-1]
    if len(g) < 3: continue
    build.append(dict(id=w['id'], p=np.round(g, 2).tolist(), levels=float(t.get('building:levels') or 0), name=t.get('name', ''), en=t.get('name:en', ''), kind=t['building'], d=round(float(dist(g).min()), 1)))
stations = [dict(name=w['tags'].get('name', ''), p=np.round([xz(p) for p in w['geometry']], 2).tolist()) for w in D if w['tags'].get('railway') == 'station' and inside(w) is not None]
green = [dict(p=np.round([xz(p) for p in w['geometry']][:-1], 2).tolist()) for w in D if w['tags'].get('landuse') in ('grass', 'village_green') or w['tags'].get('leisure') in ('park', 'garden')]
green = [g for g in green if dist(np.array(g['p'])).min() < 330]
foot = [dict(p=np.round([xz(p) for p in w['geometry']], 2).tolist()) for w in D if w['tags'].get('highway') == 'footway' and w['tags'].get('bridge') and inside(w) is not None]
# ---- placement of things the map does not list (stand-ins until there is video): lamps, trees, houses, billboards ----
rng = np.random.default_rng(26)
road_u = shapely.union_all([a.buffer(.9) for a in area]); bridges = shapely.union_all([shapely.LineString(r['p']).buffer(r['half'] + 2) for r in roads if r['bridge']] or [shapely.Point(1e6, 0)])
blds = shapely.union_all([shapely.Polygon(b['p']).buffer(3) for b in build] + [shapely.Polygon(s_['p']).buffer(6) for s_ in stations] + [bridges])
busy = shapely.union_all([road_u, blds]); shapely.prepare(busy); shapely.prepare(road_u); shapely.prepare(blds)
free = lambda p, pad=0: ~shapely.intersects(busy, shapely.points(np.asarray(p, float)).ravel() if not pad else shapely.buffer(shapely.points(np.asarray(p, float)), pad))
RN = left(RT); RY = lambda t: np.arctan2(t[:, 0], t[:, 1])
def frame(sv, off): # point at distance sv along the route, off metres to the left
    sv = np.asarray(sv, float); q = np.c_[np.interp(sv, RS, RT[:, 0]), np.interp(sv, RS, RT[:, 1])]; n = np.c_[np.interp(sv, RS, RN[:, 0]), np.interp(sv, RS, RN[:, 1])]; return q + n * np.asarray(off, float).reshape(-1, 1), n
lamps, mupi, trees, palms, bush = [], [], [], [], []
for q in kept:
    A, B = q['a'], q['b']; m = (A + B) / 2; t = B - A; t /= np.maximum(np.hypot(*t.T), 1e-6)[:, None]; wd = np.hypot(*(B - A).T); mono_med = np.median(wd) > 9
    if mono_med:
        for i in range(len(m)):
            for _ in range(rng.poisson(.10)):
                p = A[i] + (B[i] - A[i]) * rng.uniform(.06, .94)
                if not shapely.intersects(blds, shapely.Point(p)): bush.append((*p, rng.uniform(.35, 1.1)))
        continue
    for i in range(6, len(m) - 3, 17): lamps.append((*m[i], math.atan2(t[i][0], t[i][1]), 2))
    for i in range(14, len(m) - 3, 34):
        if wd[i] > .7: mupi.append((*m[i], math.atan2(t[i][0], t[i][1])))
    if np.median(wd) > 2.5:
        for i in range(3, len(m) - 3, 5): bush.append((*m[i], rng.uniform(.5, .9)))
# a row of palms and street trees along the outside of the service roads, both sides
for side, off in ((-1, 27.5), (1, 58.5)):
    sv = np.arange(20, RS[-1] - 10, 9.0); p, n = frame(sv, np.full(len(sv), side * off) + rng.uniform(-.4, .4, len(sv))); ok = free(p, 1.2)
    for k, (x, z) in enumerate(p):
        if ok[k] and rng.random() < .88: (palms if (k // 14) % 3 != 1 else trees).append((x, z, rng.uniform(.85, 1.15)))
# garden belt on the north side: lawn with clipped trees, seen in the air photo by the housing authority (s 4060-4400)
lawn = []
belt = shapely.Polygon(np.vstack([frame(np.arange(1900, 5700, 20), np.full(190, 61.))[0], frame(np.arange(1900, 5700, 20), np.full(190, 104.))[0][::-1]])).difference(busy.buffer(2.5)).buffer(-2).buffer(2)
def tri(poly):
    out = []
    for g in getattr(poly, 'geoms', [poly]):
        if g.area < 60: continue
        g = g.simplify(.3); T = shapely.constrained_delaunay_triangles(g)
        for t in T.geoms: c = np.array(t.exterior.coords)[:3]; out += c.round(2).tolist()
    return out
paths = shapely.union_all([shapely.LineString(frame([s_, s_ + 24], [58, 107])[0]).buffer(1.3) for s_ in range(1900, 5700, 46)] + [shapely.LineString(frame(np.arange(1900, 5700, 10), np.full(380, 83.))[0]).buffer(1.5)])
lawn_poly = belt.difference(paths); lawn = tri(lawn_poly); path_t = tri(belt.intersection(paths)); green_t = tri(shapely.union_all([shapely.Polygon(g['p']).buffer(0) for g in green]).difference(busy))
ball = []
sv = np.arange(1905, 5700, 7.5)
for o in (66, 74.5, 91, 100):
    p, n = frame(sv + rng.uniform(-1.5, 1.5, len(sv)), o + rng.uniform(-1, 1, len(sv))); shapely.prepare(lawn_poly); ok = shapely.contains_xy(lawn_poly, p)
    for k, (x, z) in enumerate(p):
        if ok[k]:
            u = rng.random(); (ball if u < .5 else trees if u < .68 else palms if u < .76 else bush if u < .9 else []).append((x, z, rng.uniform(.8, 1.2)))
for g in green:
    P_ = shapely.Polygon(g['p']); 
    for x, z in zip(rng.uniform(P_.bounds[0], P_.bounds[2], int(P_.area / 90)), rng.uniform(P_.bounds[1], P_.bounds[3], int(P_.area / 90))):
        if P_.contains(shapely.Point(x, z)) and free([(x, z)], 1)[0]: trees.append((x, z, rng.uniform(.8, 1.4)))
# houses and flats where the map only has streets or nothing: rows square to the corridor
infill = []; taken = [shapely.box(0, 0, 0, 0)]
MOA = shapely.Polygon(frame([95, 520, 520, 95], [120, 120, 330, 330])[0])
for side in (-1, 1):
    for o in np.arange(52 if side < 0 else 134, 430, 27.0):
        sv = 10.0
        while sv < RS[-1] - 10:
            w, d = rng.uniform(13, 22), rng.uniform(12, 17); far_ = o > 200
            c, n = frame([sv], [side * (o + rng.uniform(-3, 3))]); t = np.array([n[0][1], -n[0][0]]); c = c[0]
            P_ = shapely.Polygon([c + t * a * w / 2 + n[0] * b * d / 2 for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
            gate = (o < 90 and rng.random() < .55) or rng.random() < .2 or (side > 0 and 3150 < sv < 4250) or (side > 0 and 4850 < sv < 5900 and o < 330)
            if not gate and not busy.intersects(P_.buffer(3.0)) and not MOA.intersects(P_) and not (side > 0 and 1150 < sv < 1950 and o < 200) and not any(P_.buffer(2.5).intersects(q) for q in taken[-90:]):
                taken.append(P_); infill.append(dict(p=np.round(np.array(P_.exterior.coords)[:4], 2).tolist(), floors=int(rng.integers(2, 4) if o < 110 else rng.integers(3, 7)), d=float(o)))
                if rng.random() < .8:
                    q = c + t * (w / 2 + 2.2) - side * n[0] * (d / 2 + 1)
                    if free([q], 1)[0]: trees.append((*q, rng.uniform(.8, 1.3)))
            sv += w + rng.uniform(4, 11)
IN = shapely.STRtree([shapely.Polygon(b['p']) for b in infill])
okp = lambda L_: [t for t in L_ if not len(IN.query(shapely.Point(t[0], t[1]).buffer(1.5), 'intersects'))]
trees, palms = okp(trees), okp(palms)
# car parks and paved forecourts by the landmarks, then the town further out as plain blocks
def quad_(s0, s1, o0, o1): return shapely.Polygon(np.vstack([frame(np.arange(s0, s1 + 1, 5.), np.full(len(np.arange(s0, s1 + 1, 5.)), float(o)))[0][::d] for o, d in ((o0, 1), (o1, -1))]))
LOT = [(5725, 5868, 132, 178), (112, 488, 64, 118), (4972, 5084, 112, 127), (5130, 5520, 128, 182), (3632, 3728, 112, 128)]
FORE = [(3284, 3370, 118, 150), (3730, 4010, 112, 140), (5725, 5868, 178, 186), (112, 488, 118, 124), (4095, 4172, 116, 134)]
lots = tri(shapely.union_all([quad_(*q) for q in LOT]).difference(road_u)); fore = tri(shapely.union_all([quad_(*q) for q in FORE]).difference(road_u)); slots = []
for s0, s1, o0, o1 in LOT:
    o = o0 + 3.5; k = 0
    while o < o1 - 2.5:
        sv = np.arange(s0 + 3, s1 - 3, 2.75); p, n = frame(sv, np.full(len(sv), o)); ok = free(p, 2.9)
        for (x, z), m_, f_ in zip(p, n, ok):
            if f_: slots.append((x, z, math.atan2(m_[0], m_[1]) + (math.pi if rng.random() < .3 else 0) + rng.normal(0, .012), int(rng.integers(0, 6)) if rng.random() < .72 else -1, 1 if rng.random() < .13 else 0))
        o += 5.3 if k % 2 == 0 else 11.5; k += 1
        if k > 40: break
keepout = shapely.union_all([quad_(*q) for q in LOT + FORE]).buffer(2); shapely.prepare(keepout)
out_ = lambda L_: [t for t in L_ if not keepout.contains(shapely.Point(t[0], t[1]))]
trees, palms, ball, bush = out_(trees), out_(palms), out_(ball), out_(bush); infill = [b for b in infill if not keepout.intersects(shapely.Polygon(b['p']))]
far = []
for side in (-1, 1):
    for o in np.arange(446, 1500, 44.0):
        for sv in np.arange(-700, RS[-1] + 900, 34.0):
            e = np.clip(sv, 0, RS[-1] - 1); c, n = frame([e], [side * o]); t = np.array([n[0][1], -n[0][0]]); c = c[0] - t * (sv - e) + rng.uniform(-6, 6, 2)
            den = .62 + .38 * math.sin(c[0] / 330 + side) * math.cos(c[1] / 270)
            if rng.random() < den and LINE.distance(shapely.Point(c)) > 425 and not blds.contains(shapely.Point(c)): far.append((*c, math.atan2(n[0][0], n[0][1]), rng.uniform(15, 27), rng.uniform(12, 18), int(rng.integers(3, 7)) if rng.random() < .94 else int(rng.integers(8, 13))))
boards = []
for k, s0 in enumerate(np.arange(180, RS[-1] - 60, 165.0)):
    side = 1 if k % 3 else -1; p, n = frame([s0], [side * (62.5 if side > 0 else 30.5)])
    if free(p, 1.0)[0]: boards.append((*p[0], math.atan2(n[0][0], n[0][1]), int(k), side))
r3 = lambda L_: [[round(float(v), 2) for v in t] for t in L_]
extra = dict(lots=lots, fore=fore, slots=r3(slots), far=r3(far), lamps=r3(lamps), mupi=r3(mupi), trees=r3(trees), palms=r3(palms), bush=r3(bush), ball=r3(ball), lawn=lawn, paths=path_t, grass=green_t, infill=infill, boards=r3(boards), moa=np.round(np.array(MOA.exterior.coords)[:4], 2).tolist())
print({k: len(v) for k, v in extra.items()})
# monorail: one pier every 28 m under both beams; the beam deepens towards each pier; it climbs over the Dahshur flyover
def along(p): return np.array([RS[k] for k in np.argmin(((np.asarray(p)[:, None] - RT[None]) ** 2).sum(2), 1)])
def lift(s_): u = np.clip((s_ - 800) / 170, 0, 1); d = np.clip((1350 - s_) / 170, 0, 1); w = np.minimum(u, d); return 9.4 + 4.0 * w * w * (3 - 2 * w)
order = sorted(range(len(mono)), key=lambda i: -len(mono[i])); ref = resample(mono[order[0]], 1.0); rest = np.vstack([mono[i] for i in order[1:]]); piers = []
STN = shapely.union_all([shapely.Polygon(q['p']).buffer(1) for q in stations]); rn = left(ref)
for i in range(10, len(ref), 28):
    for j in (0, 4, -4, 8, -8, 11, -11):
        k = min(max(i + j, 0), len(ref) - 1); v = rest - ref[k]; o = np.argmin((v ** 2).sum(1)); gap = float(np.hypot(*v[o])); pair = gap < 12
        c = ref[k] + (v[o] / 2 if pair else 0)
        if not shapely.intersects(road_u, shapely.Point(c).buffer(1.2)): break
    else: continue
    piers.append((*c, math.atan2(rn[k][0], rn[k][1]) if not pair else math.atan2(v[o][0], v[o][1]), gap / 2 if pair else 0.0, float(lift(along([ref[k]])[0])), 1.0 if STN.contains(shapely.Point(c)) else 0.0))
pt = np.array([p[:2] for p in piers]); beams = []
for m in mono:
    m = resample(m, 2.0); sv = along(m); d2 = ((m[:, None] - pt[None]) ** 2).sum(2); d = np.sqrt(np.maximum(0, d2.min(1) - np.array([p[3] for p in piers])[d2.argmin(1)] ** 2)); beams.append(np.c_[m[:, 0], lift(sv), m[:, 1], np.clip(1 - d / 11.5, 0, 1) ** 1.7])
extra['piers'] = r3(piers); extra['beams'] = [r3(b) for b in beams]
for r in roads:   # flyover height falls to the ground far from the corridor; its piers stay off the asphalt
    if r['bridge']:
        d = dist(r['p']); w = np.clip((400 - d) / 230, 0, 1); r['h'] = np.round(6.9 * w * w * (3 - 2 * w), 2).tolist()
extra['fly'] = r3([(*q[k], math.atan2(*(q[min(k + 1, len(q) - 1)] - q[k - 1])), h[k], r['half']) for r in roads if r['bridge'] for q, h in [(r['p'], r['h'])] for k in range(5, len(q) - 1, 7) if h[k] > 2.5 and not shapely.intersects(road_u, shapely.Point(q[k]).buffer(1.0))])
print('piers', len(piers), 'flyover piers', len(extra['fly']))
r2 = lambda p: np.round(p, 2).tolist()
json.dump(dict(route=r2(RT), roads=[dict(k=r['k'], name=r['name'], half=r['half'], lanes=r['lanes'], sh=r['sh'], y=r['y'], bridge=r['bridge'], h=r.get('h', []), p=r2(r['p'])) for r in roads], kerbs=[r2(k) for k in kerbs],
     strips=[dict(a=r2(q['a']), b=r2(q['b']), w=q['w']) for q in kept], buildings=build, stations=stations, foot=foot, **extra), open(OUT, 'w'), ensure_ascii=False, separators=(',', ':'))
print('route', round(RS[-1]), 'm; map', round(R['dist'][-1]), 'm; roads', len(roads), 'kerbs', len(kerbs), 'strips', len(kept), 'mono', [round(len(m) * 4) for m in mono], 'buildings', len(build), 'stations', [s['name'] for s in stations], 'green', len(green), 'foot', len(foot))
off = np.array([np.sqrt(((RT - p) ** 2).sum(1)).min() for p in route]); print('largest shift from the map, m', off.max().round(2))
if len(sys.argv) > 1:
    from PIL import Image, ImageDraw
    x0, z0 = RT.min(0) - 150; x1, z1 = RT.max(0) + 150
    def draw(path, box, S):
        X, Z, W, H = box; im = Image.new('RGB', (int(W * S), int(H * S)), (206, 188, 150)); d = ImageDraw.Draw(im); f = lambda p: [((a - X) * S, (b - Z) * S) for a, b in p]
        for g in green: d.polygon(f(g['p']), (120, 150, 80))
        for r in sorted(roads, key=lambda r: (r['bridge'], r['y'])): d.line(f(r['p']), (110, 90, 90) if r['bridge'] else (75, 75, 78), max(1, int(2 * (r['half'] + r['sh']) * S)), joint='curve')
        for q in kept: d.polygon(f(q['a']) + f(q['b'][::-1]), (225, 205, 150) if q['w'] > 9 else (190, 190, 190))
        for i in range(0, len(lawn), 3): d.polygon(f(lawn[i:i + 3]), (110, 150, 70))
        for b in infill: d.polygon(f(b['p']), (190, 160, 120))
        for L_, c in ((trees, (30, 90, 30)), (palms, (0, 130, 60)), (ball, (60, 160, 60)), (bush, (120, 130, 60)), (lamps, (255, 255, 0)), (boards, (255, 0, 255))):
            for t in L_: d.ellipse((*[v - 2 for v in f([t[:2]])[0]], *[v + 2 for v in f([t[:2]])[0]]), c)
        for k in kerbs: d.line(f(k), (255, 255, 255), 1)
        for b in build: d.polygon(f(b['p']), (150, 110, 80))
        for s in stations: d.polygon(f(s['p']), (90, 140, 200))
        for m in mono: d.line(f(m), (200, 30, 30), max(1, int(1.2 * S)))
        im.save(path)
    draw(sys.argv[1] + '/map_all.png', (x0, z0, x1 - x0, z1 - z0), .28)
    draw(sys.argv[1] + '/map_juhayna.png', (-1750, 1000, 900, 560), 1.6)
    draw(sys.argv[1] + '/map_galleria.png', (0, -200, 900, 860), 1.6)
