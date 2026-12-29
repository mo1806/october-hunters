"""The whole 26 July Corridor, 6 October to Lebanon Square, from OpenStreetMap (ODbL). Step 1 of 2: roads, heights, monorail, land.
Game frame: x = east, z = south, metres, origin 30.02 N 31.00 E. The stretch Mall of Arabia - Hyper One keeps its own data/world.json (tools/export_world.py).
Writes data/road.json (always loaded: race lane, other lanes, monorail, names) and data/w/p*.json (scenery, one file per piece). Then run dev/bake_full.py.
  python tools/export_full.py [folder for a check picture]"""
import json, math, sys, time, glob, os, collections, numpy as np, shapely
from shapely import LineString, Point, Polygon
G = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/'; LA0, LO0 = 30.02, 31.00
T0 = time.time()
def xz(p): return ((p['lon'] - LO0) * 111320 * math.cos(math.radians(LA0)), -(p['lat'] - LA0) * 110574)
src = open(G + 'tools/export_world.py').read(); ns = {'np': np, 'math': math, 'xz': xz, 'shapely': shapely}
def lift_code(a, b): i = src.index(a); exec(src[i:src.index(b, i)], ns)   # the same line tools as the first stretch, so both meet exactly
lift_code('def resample', 'RT = smooth'); resample, smooth, chain = ns['resample'], ns['smooth'], ns['chain']
lift_code('def left', 'kerbs, strips'); left, runs = ns['left'], ns['runs']
E = {}
for f in sorted(glob.glob(G + 'tools/map/osm?.json')):
    for e in json.load(open(f))['elements']: E[(e['type'], e['id'])] = e
D = [e for e in E.values() if e['type'] == 'way' and 'geometry' in e and 'tags' in e]
OLD = json.load(open(G + 'data/world.json')) if not os.path.exists(G + 'tools/map/world_first.json') else json.load(open(G + 'tools/map/world_first.json'))
if not os.path.exists(G + 'tools/map/world_first.json'): json.dump(OLD, open(G + 'tools/map/world_first.json', 'w'), ensure_ascii=False, separators=(',', ':'))   # untrimmed, so this script can run again
def cum(p): return np.r_[0, np.cumsum(np.hypot(*np.diff(np.asarray(p)[:, :2], axis=0).T))]

# ---- the race lane: eastbound carriageway ----
byid = {w['id']: w for w in D}; g = lambda i: [xz(p) for p in byid[i]['geometry']]
east = json.load(open(G + 'tools/map/east.json')); P = []
for i in east:
    q = g(i); P += q if not P else q[1:]
j = min(range(len(P)), key=lambda k: math.dist(P[k], g(1353930610)[0])); tail = []
for i in (1353930610, 1175582245, 1353930946, 1354364274, 79583092, 1130863044, 1130863043, 1593959577): q = g(i); tail += q if not tail else q[1:]
P = [p for p in P[:j] if p[0] < tail[0][0] - 5] + tail
w_end = (g(1230519112) + g(305790196)[1:])[::-1]   # past the last mapped bridge the lane runs beside the other carriageway
w_end = resample(w_end, 10); n_ = left(w_end); w_end = w_end - n_ * 17.0
P += [tuple(p) for p in w_end if p[0] > P[-1][0] + 45 and p[0] < 18935]
FULL = smooth(P, 22); RT0 = np.array(OLD['route']); S = cum(FULL)
near = lambda p: int(np.argmin(((FULL - p) ** 2).sum(1)))
a, b = near(RT0[0]), near(RT0[-1])
def ease(q, at_end, goal, n=45):   # slides the last 180 m so that the ends meet
    d = goal - (q[-1] if at_end else q[0]); k = np.linspace(0, 1, n); k = k * k * (3 - 2 * k)
    if at_end: q[-n:] += k[:, None] * d
    else: q[:n] += k[::-1, None] * d
    return q
pre = ease(FULL[:a + 1].copy(), True, RT0[0]); post = ease(FULL[b:].copy(), False, RT0[-1]); print('joints moved by', np.hypot(*(FULL[a] - RT0[0])).round(2), np.hypot(*(FULL[b] - RT0[-1])).round(2), 'm')
RT = np.vstack([pre[:-1], RT0, post[1:]]); RS = cum(RT); LINE = LineString(RT); shapely.prepare(LINE); TOTAL = RS[-1]; A, B = RS[len(pre) - 1], RS[len(pre) - 1 + len(RT0) - 1]
print('race lane %.0f m, first stretch %.0f to %.0f' % (TOTAL, A, B)); RN = left(RT)
SEG = shapely.STRtree(shapely.linestrings(np.stack([RT[:-1], RT[1:]], 1)))
def along(p, far=False):
    p = np.asarray(p, float)[:, :2]; pi, si = SEG.query_nearest(shapely.points(p), all_matches=False); k = np.empty(len(p), int); k[pi] = si
    d = RT[k + 1] - RT[k]; L_ = (d ** 2).sum(1); t = np.clip(((p - RT[k]) * d).sum(1) / L_, 0, 1)
    return np.hypot(*(p - RT[k] - d * t[:, None]).T) if far else RS[k] + t * np.sqrt(L_)
def dist(p): return along(p, True)
def frame(sv, off):
    sv = np.atleast_1d(np.asarray(sv, float)); q = np.c_[np.interp(sv, RS, RT[:, 0]), np.interp(sv, RS, RT[:, 1])]; n = np.c_[np.interp(sv, RS, RN[:, 0]), np.interp(sv, RS, RN[:, 1])]; n /= np.hypot(*n.T)[:, None]; return q + n * np.asarray(off, float).reshape(-1, 1), n
def cuts(m, lo, hi): k = max(1, round((hi - lo) / m)); return [lo + (hi - lo) * i / k for i in range(k)]
EDGE = cuts(3000, 0, A) + [A] + cuts(3000, B, TOTAL) + [TOTAL]; FIRST = EDGE.index(A); N = len(EDGE) - 1; print('pieces', N, [round(x) for x in EDGE], 'first stretch is', FIRST)

# ---- height of the race lane: real bridges, slopes of 4 % at most ----
UP = np.zeros(len(RT))
for w in D:
    t = w['tags']
    if t.get('name') == 'محور 26 يوليو' and t.get('bridge') and t.get('highway') in ('trunk', 'motorway'):
        s = along([xz(p) for p in w['geometry']]); lay = max(1, int(t.get('layer', 1)))
        if s.max() - s.min() > 60 and not (s.min() < B and s.max() > A): k = (RS >= s.min()) & (RS <= s.max()); UP[k] = np.maximum(UP[k], 6.9 * lay if lay == 1 else 12.6)
# from the desert road to Ard El Lewa the corridor is one long viaduct that rises and falls (told by a driver who knows it; the map marks only some spans)
HIGH = (15250., 29300.); cross = []
for w in D:
    t = w['tags']
    if (t.get('highway') in ('trunk', 'motorway', 'primary', 'secondary', 'tertiary', 'unclassified', 'residential', 'service') and t.get('name') != 'محور 26 يوليو') or t.get('waterway') == 'canal' or t.get('railway') == 'rail':
        x = LineString([xz(p) for p in w['geometry']])
        if len(x.coords) > 1 and x.intersects(LINE):
            for q in getattr(x.intersection(LINE), 'geoms', [x.intersection(LINE)]): cross.append(along([(q.centroid.x, q.centroid.y)])[0])
wave = 8.0 + 2.7 * np.sin((RS - HIGH[0]) * 2 * np.pi / 720. + .6) + 1.0 * np.sin((RS - HIGH[0]) * 2 * np.pi / 1370. + 2.1)
for c in cross: wave = np.maximum(wave, 6.9 - .03 * np.maximum(0, np.abs(RS - c) - 25))
k = (RS >= HIGH[0]) & (RS <= HIGH[1]); UP[k] = np.maximum(UP[k], wave[k]); print('viaduct', HIGH, 'over', len([c for c in cross if HIGH[0] < c < HIGH[1]]), 'roads and canals, height %.1f to %.1f' % (wave[k].min(), wave[k].max()))
if UP.max() > 0:
    raw = UP.copy(); on = np.nonzero(np.r_[raw[0] > 0, np.diff(raw) != 0, True])[0]
    for lo, hi in zip(on[:-1], on[1:]):
        if raw[lo] > 0 and (hi - lo > 3 or lo % 4 == 0 or lo in (k.argmax(), len(k) - 1 - k[::-1].argmax())): d = np.maximum(0, np.maximum(RS[lo] - RS, RS - RS[hi - 1])); UP = np.maximum(UP, raw[lo] - .038 * d)
    k = np.exp(-.5 * (np.arange(-30, 31) / 9.) ** 2); UP = np.convolve(np.pad(UP, 30, 'edge'), k / k.sum(), 'valid'); UP[UP < .02] = 0
    UP *= np.clip((TOTAL - 60 - RS) / 260, 0, 1); UP *= np.clip((np.minimum(np.abs(RS - A), np.abs(RS - B))) / 100, 0, 1) if False else 1
UP[(RS >= A - 5) & (RS <= B + 5)] = 0
print('raised', [(round(RS[i]), round(RS[j_ - 1]), round(float(UP[i:j_].max()), 1)) for i, j_ in runs(UP > .3, 3)], 'steepest', np.abs(np.diff(UP) / np.diff(RS)).max().round(3))
def up(p): return np.interp(along(p), RS, UP)

# ---- all roads near it ----
def clip(p, far):
    ok = dist(p) < far; out = []; a_ = None
    for i, k in enumerate(np.r_[ok, False]):
        if k and a_ is None: a_ = i
        if not k and a_ is not None:
            if i - a_ > 2: out.append(p[a_:i])
            a_ = None
    return out
C = {'trunk': (7.2, 4, .7, .100, 500, 22), 'motorway': (7.2, 4, .7, .100, 500, 22), 'secondary': (5.0, 3, .4, .094, 420, 16), 'primary': (5.6, 3, .4, .088, 420, 16),
     'trunk_link': (2.6, 1, .5, .082, 420, 7), 'motorway_link': (2.9, 1, .5, .081, 420, 9), 'primary_link': (3.0, 1, .5, .076, 420, 9), 'secondary_link': (2.8, 1, .4, .072, 420, 7), 'tertiary': (3.6, 2, .3, .066, 380, 9),
     'tertiary_link': (2.6, 1, .3, .062, 300, 6), 'unclassified': (3.3, 2, .3, .056, 330, 6), 'residential': (2.9, 1, .3, .050, 260, 5), 'service': (2.5, 1, .2, .044, 170, 3)}
MAIN = 'محور 26 يوليو'; roads = []; spans = []
W_ = []
for c in chain([w for w in D if w['tags'].get('name') == MAIN and w['tags'].get('highway') in ('trunk', 'motorway')]):
    p = smooth(c, 22)
    if along(p[-1:])[0] < along(p[:1])[0] - 300: W_.append(p)
W_.sort(key=lambda p: -along(p[:1])[0]); out = []
for p in W_: print('  other way', round(along(p[:1])[0]), '->', round(along(p[-1:])[0]), 'points', len(p)); out.append(p)
w_all = out[0]
for p in out[1:]:
    s_end = along(w_all[-1:])[0]; k = along(p) < s_end - 1
    if k.sum() > 5: w_all = np.vstack([w_all, p[k]])
w_all = resample(w_all, 4.0)
# where the map draws the two directions nearly on top of each other the other one moves out, so that both keep their full width and a barrier fits between
WIDE = 17.3
def gap(p): s_ = along(p); q, n = frame(s_, 0); return s_, ((np.asarray(p, float)[:, :2] - q) * n).sum(1), n
gs, gd, _ = gap(w_all); grid = np.arange(0, TOTAL + 5, 5.); o_ = np.argsort(gs); dd = np.interp(grid, gs[o_], gd[o_]); need = np.maximum(0, WIDE - dd); need[(grid > A - 150) & (grid < B + 150)] = 0
mx = np.array([need[max(0, k - 8):k + 9].max() for k in range(len(need))]); kr = np.exp(-.5 * (np.arange(-30, 31) / 10.) ** 2); PUSH = np.maximum(np.convolve(np.pad(mx, 30, 'edge'), kr / kr.sum(), 'valid'), 0)
print('other way moved out', [(int(grid[a_]), int(grid[b_ - 1]), round(float(PUSH[a_:b_].max()), 1)) for a_, b_ in runs(PUSH > .3, 3)])
def apart(p):
    s_, d_, n = gap(p); w = np.interp(s_, grid, PUSH); near_ = np.abs(d_ - np.interp(s_, grid, dd)) < 5.0; return np.asarray(p, float)[:, :2] + n * (w * near_)[:, None]
w_all = apart(w_all); WL = LineString(w_all); shapely.prepare(WL)
for w in D:   # real bridges of the other roads: long ones, or over the corridor; small ones over ditches stay level
    t = w['tags']
    if t.get('bridge') and t.get('highway') in C and t.get('name') != MAIN:
        q = LineString([xz(p) for p in w['geometry']])
        if q.length > 45 or q.intersects(LINE): spans.append(q)
BR = shapely.STRtree(spans)
for k, (half, lanes, sh, y, far, sg) in C.items():
    groups = {}
    for w in D:
        t = w['tags']
        if t.get('highway') == k and t.get('tunnel') != 'yes': groups.setdefault(t.get('name') == MAIN and k in ('trunk', 'motorway'), []).append(w)
    for main, ways in groups.items():
        for c in chain(ways):
            for p in clip(smooth(c, sg), far):
                if main and len(p) > 2 and np.median(dist(p)) >= 6: p = apart(p)
                d = dist(p); lk = k.endswith('_link'); side = ((p[:, :2] - frame(along(p), 0)[0]) * frame(along(p), 0)[1]).sum(1)
                if lk and side.min() < -9 and side.max() > 9: lk = False   # crosses the corridor: it passes below
                if main: h = up(p)
                else:
                    on = np.zeros(len(p), bool); hit = BR.query(shapely.points(p), 'dwithin', 2.0); on[hit[0]] = True; u_ = up(p); h = np.zeros(len(p)); s_ = cum(p)
                    if lk: m_ = np.clip(1 - (d - 20) / 90, 0, 1); h = u_ * m_ * m_ * (3 - 2 * m_)   # ramps leave a raised road at its height
                    d2 = np.minimum(d, shapely.distance(WL, shapely.points(p))); under = (d2 < 60) & (u_ > 4) & (not lk)
                    for i_ in np.nonzero(on & ~under)[0][::3]: h = np.maximum(h, 6.9 - .045 * np.maximum(0, np.abs(s_ - s_[i_]) - 6))
                    if not lk: h = np.where(u_ > 4, np.minimum(h, np.maximum(0, d2 - 24) * .05), h)   # low enough where the viaduct passes over
                    if h.max() > 0: kr = np.exp(-.5 * (np.arange(-12, 13) / 5.) ** 2); h = np.convolve(np.pad(h, 12, 'edge'), kr / kr.sum(), 'valid')
                roads.append(dict(k=k, name=MAIN if main else '', half=half, lanes=lanes, sh=sh, y=y, bridge=False, main=main, p=p, h=h))
# the lane drawn for the race is the race lane itself
def is_east(r): return r['main'] and r['p'][-1][0] > r['p'][0][0] + 1 and dist(r['p'][len(r['p']) // 2:][:1])[0] < 6
roads = [r for r in roads if not (r['main'] and np.median(dist(r['p'])) < 6)]
roads.insert(0, dict(k='trunk', name=MAIN, half=7.2, lanes=4, sh=.7, y=.1, bridge=False, main=True, p=RT.copy(), h=UP.copy(), race=True))
roads = [r for r in roads if len(r['p']) > 2 and not (r['main'] and not r.get('race') and cum(r['p'])[-1] < 12)]
# pieces of a road that stand clear of the ground become bridges of their own
def split(r, marks):   # at the given distances along the race lane, exactly
    p, h = r['p'], r['h']; s = along(p); P_, H_, S_ = [p[0]], [h[0]], [s[0]]
    for i in range(1, len(p)):
        for m in (sorted([m for m in marks if min(s[i - 1], s[i]) < m < max(s[i - 1], s[i])], reverse=s[i] < s[i - 1])):
            f = (m - s[i - 1]) / (s[i] - s[i - 1]); P_.append(p[i - 1] + (p[i] - p[i - 1]) * f); H_.append(h[i - 1] + (h[i] - h[i - 1]) * f); S_.append(m)
        P_.append(p[i]); H_.append(h[i]); S_.append(s[i])
    P_, H_, S_ = np.array(P_), np.array(H_), np.array(S_); out = []; a_ = 0; k = lambda i: int(np.searchsorted(marks, (S_[i] + S_[i + 1]) / 2, 'right')) - 1
    for i in range(1, len(P_)):
        if i == len(P_) - 1 or k(i) != k(a_):
            if i - a_ >= 1: out.append((min(max(k(a_), 0), N - 1), P_[a_:i + 1], H_[a_:i + 1]))
            a_ = i
    return out
flat = []
for r in roads:
    m = r['h'] > .05; i = 0
    while i < len(m) - 1:
        j_ = i + 1
        while j_ < len(m) - 1 and m[j_] == m[i]: j_ += 1
        q = dict(r); q['p'] = r['p'][i:j_ + 1]; q['h'] = r['h'][i:j_ + 1]; q['bridge'] = bool(m[i:j_ + 1].max() and r['h'][i:j_ + 1].max() > .25); flat.append(q); i = j_
roads = [r for r in flat if len(r['p']) > 1]; print('roads', len(roads), 'raised', sum(r['bridge'] for r in roads))
ground = [i for i, r in enumerate(roads) if not r['bridge'] and len(r['p']) > 2]
area = np.array([LineString(roads[i]['p']).buffer(roads[i]['half'] + roads[i]['sh'], cap_style='flat') for i in ground]); tree = shapely.STRtree(area)
kerbs, strips = [], []; BIG = ('trunk', 'motorway', 'secondary', 'primary')
def edges(job):   # kerbs and raised strips of one length of road
    i, lo, hi = job; r = roads[i]; full = resample(r['p'], 2.0); p = full[lo:hi]; n = left(full)[lo:hi]; w = r['half'] + r['sh']; ks, ss = [], []
    if len(p) < 8: return ks, ss
    q = [k for k in tree.query(LineString(p).buffer(75)) if ground[k] != i]; nr = shapely.union_all(area[q]).buffer(.05) if q else Polygon(); q = [k for k in q if roads[ground[k]]['k'] in BIG]; big = shapely.union_all(area[q]) if q else Polygon(); shapely.prepare(nr); shapely.prepare(big)
    for s in (1, -1):
        e = p + s * n * (w + .16); free = ~shapely.contains_xy(nr, e)
        for a_, b_ in runs(free, 5): ks.append(e[a_:b_])
        gap = np.full(len(p), 0.0)
        for g_ in np.arange(.8, 60, .5): on = shapely.contains_xy(big, p + s * n * (w + g_)); gap[on & (gap == 0)] = g_
        for a_, b_ in runs(free & (gap > 1.0), 5): ss.append(dict(a=p[a_:b_] + s * n[a_:b_] * (w + .30), b=p[a_:b_] + s * n[a_:b_] * (w + gap[a_:b_] - .30)[:, None], w=float(np.median(gap[a_:b_])), s=s))
    return ks, ss
jobs = []
for i, r in enumerate(roads):
    if r['k'] in BIG and not r['bridge'] and len(r['p']) > 3:
        n = len(resample(r['p'], 2.0)); jobs += [(i, lo, min(lo + 401, n)) for lo in range(0, max(1, n - 8), 400)]
import multiprocessing as mp
with mp.get_context('fork').Pool(4) as pool:
    for ks, ss in pool.map(edges, jobs, 4): kerbs += ks; strips += ss
kept, cells = [], set()
for q in strips:
    mid = (q['a'] + q['b']) / 2; c = [(int(x // 6), int(z // 6)) for x, z in mid]; new = np.array([all((k[0] + dx, k[1] + dz) not in cells for dx in (-1, 0, 1) for dz in (-1, 0, 1)) for k in c])
    for a_, b_ in runs(new, 5): kept.append(dict(a=q['a'][a_:b_], b=q['b'][a_:b_], w=q['w'], s=q['s']))
    cells |= {k for k, f in zip(c, new) if f}
print('took', round(time.time() - T0), 's; kerbs', len(kerbs), 'strips', len(kept))

# ---- monorail: two beams the whole way; it climbs over everything that crosses it ----
raw = []
for c in chain([w for w in D if w['tags'].get('railway') == 'monorail']):
    for p in clip(smooth(c, 25), 420):
        if len(p) > 6: raw.append(p if along(p[-1:])[0] > along(p[:1])[0] else p[::-1])
raw.sort(key=lambda p: along(p[:1])[0]); print('monorail', [(round(along(p[:1])[0]), round(along(p[-1:])[0]), round(float(np.median(np.sign(((p - frame(along(p), np.zeros(len(p)))[0]) * frame(along(p), np.zeros(len(p)))[1]).sum(1)) * dist(p))), 1)) for p in raw])
sv = np.arange(0, TOTAL, 4.0); off = [np.full(len(sv), np.nan), np.full(len(sv), np.nan)]; pts = np.vstack(raw); sp = along(pts); q0, nn = frame(sp, np.zeros(len(sp))); op = ((pts - q0) * nn).sum(1); order = np.argsort(sp); sp, op = sp[order], op[order]
for i, s in enumerate(sv):   # the outermost two beams at each place
    k = op[np.searchsorted(sp, s - 5):np.searchsorted(sp, s + 5)]
    if len(k): off[0][i], off[1][i] = k.min(), k.max()
good = ~np.isnan(off[0]); m0, m1 = np.nonzero(good)[0][[0, -1]]; print('monorail on %.0f to %.0f m, missing %d of %d' % (sv[m0], sv[m1], (~good[m0:m1]).sum(), m1 - m0))
sv = sv[m0:m1 + 1]; mid = []; half = []
for i in range(m0, m1 + 1):
    if good[i]: mid.append((off[0][i] + off[1][i]) / 2); half.append(np.clip((off[1][i] - off[0][i]) / 2, 1.9, 9))
    else: mid.append(np.nan); half.append(np.nan)
fill = lambda v: np.interp(np.arange(len(v)), np.nonzero(~np.isnan(v))[0], np.array(v)[~np.isnan(v)]); mid, half = fill(np.array(mid)), fill(np.array(half))
k = np.exp(-.5 * (np.arange(-30, 31) / 9.) ** 2); k /= k.sum(); sm = lambda v: np.convolve(np.pad(v, 30, 'edge'), k, 'valid'); mid, half = sm(mid), sm(half)
c_, n_ = frame(sv, mid); TWO = [resample(c_ - n_ * half[:, None], 4.0), resample(c_ + n_ * half[:, None], 4.0)]   # right and left beam seen in race direction
stations = []
for e in E.values():
    t = e.get('tags', {})
    if t.get('railway') == 'station' and e['type'] == 'way' and 'geometry' in e:
        q = np.array([xz(p) for p in e['geometry']])
        if dist(q).min() < 200 and LineString(np.vstack(TWO[:1])).distance(Point(q.mean(0))) < 60: stations.append(dict(name=t.get('name:en', t.get('name', '')), ar=t.get('name:ar', t.get('name', '')), en=t.get('name:en', ''), p=q))
for e in E.values():   # stations that are only a point on the map: a box of the usual size
    t = e.get('tags', {})
    if t.get('railway') == 'station' and e['type'] == 'node':
        c = np.array(xz(e)); o = LineString(TWO[0])
        if o.distance(Point(c)) > 60 or any(np.hypot(*(s['p'].mean(0) - c)) < 250 for s in stations): continue
        i = int(np.argmin(((c_ - c) ** 2).sum(1))); t_ = np.array([-n_[i][1], n_[i][0]]); m_ = c_[i]; stations.append(dict(name=t.get('name:en', t.get('name', '')), ar=t.get('name:ar', t.get('name', '')), en=t.get('name:en', ''), p=np.array([m_ + t_ * x * 52 + n_[i] * z * 10 for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))])))
print('stations', [(s['ar'], s['en'], round(along([s['p'].mean(0)])[0])) for s in stations])
over = [r for r in roads if r['bridge']]; ot = shapely.STRtree([LineString(r['p']).buffer(r['half'] + 3) for r in over])
def beam_height(p):
    h = np.full(len(p), 9.4); t_ = np.gradient(p, axis=0); t_ /= np.hypot(*t_.T)[:, None]; sp_ = cum(p); mate = TWO[1][[int(np.argmin(((TWO[1] - q) ** 2).sum(1))) for q in p]]
    for s in stations:   # a station whose hall (107 x 24 m) reaches over a raised carriageway stands above it as a whole
        c = s['p'].mean(0); i = int(np.argmin(((p - c) ** 2).sum(1))); ax = t_[i]; n = np.array([-ax[1], ax[0]]); hall = Polygon([c + ax * x * 54 + n * z * 12.5 for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
        top = [r['h'][shapely.distance(shapely.points(r['p']), hall) < 12].max(initial=0) for r in over if r['main'] and LineString(r['p']).distance(hall) < r['half'] + r['sh'] + 1]
        if top and max(top) > 1: h[np.abs(sp_ - sp_[i]) < 66] = max(top) + 8.4; print('station', s['ar'], 'lifted over the road', round(float(max(top)), 1))
    for i, q in enumerate(p):
        for q in (q, mate[i]):   # either beam
            for k in ot.query(Point(q), 'intersects'): r = over[k]; j_ = int(np.argmin(((r['p'] - q) ** 2).sum(1))); h[i] = max(h[i], r['h'][j_] + 6.9 if r['h'][j_] > 1 else 9.4)
    s = cum(p); out = h.copy()
    for i in np.nonzero(h > 9.4)[0]: out = np.maximum(out, h[i] - .035 * np.maximum(0, np.abs(s - s[i]) - 14))
    k = np.exp(-.5 * (np.arange(-24, 25) / 8.) ** 2); return np.convolve(np.pad(out, 24, 'edge'), k / k.sum(), 'valid')
BH = beam_height(TWO[0]); print('beam height up to', BH.max().round(1)); T3 = [np.c_[TWO[0], BH], np.c_[TWO[1], np.interp(along(TWO[1]), along(TWO[0]), BH)]]
for s in stations: s['h'] = round(float(BH[np.argmin(((TWO[0] - s['p'].mean(0)) ** 2).sum(1))]) - 9.4, 2)
solid_ground = shapely.union_all(area); shapely.prepare(solid_ground); piers = []; STN = shapely.union_all([Polygon(s['p']).buffer(1) for s in stations])
r_, l_ = resample(TWO[0], 1.0), TWO[1]; nr_ = left(r_); ltree = LineString(l_)
for i in range(10, len(r_), 28):
    for j_ in (0, 4, -4, 8, -8, 11, -11, 14, -14, 18):
        k = min(max(i + j_, 0), len(r_) - 1); q = np.array(ltree.interpolate(ltree.project(Point(r_[k]))).coords[0]); v = q - r_[k]; gap = float(np.hypot(*v)); c = r_[k] + v / 2
        if not shapely.intersects(solid_ground, Point(c).buffer(1.2)): break
    else: continue
    hgt = float(np.interp(k, np.linspace(0, len(r_) - 1, len(BH)), BH)); piers.append((*c, math.atan2(v[0], v[1]), gap / 2, hgt, 1.0 if STN.contains(Point(c)) else 0.0))
pt = np.array([p[:2] for p in piers]); beams = []
for t in T3: d2 = np.sqrt(np.maximum(0, ((t[:, None, :2] - pt[None]) ** 2).sum(2).min(1) - half.mean() ** 2)); beams.append(np.c_[t[:, 0], t[:, 2], t[:, 1], np.clip(1 - d2 / 11.5, 0, 1) ** 1.7])
print('piers', len(piers))

print('to here', round(time.time() - T0), 's')
# ---- cut into pieces ----
r2 = lambda p: np.round(np.asarray(p, float), 2).tolist(); piece = [collections.defaultdict(list) for _ in range(N)]; org = []
for i in range(N): q = RT[(RS >= EDGE[i]) & (RS <= EDGE[i + 1])]; org.append([0.0, 0.0] if i == FIRST else [float(round((q[:, 0].min() + q[:, 0].max()) / 2)), float(round((q[:, 1].min() + q[:, 1].max()) / 2))])
which = lambda p: np.clip(np.searchsorted(EDGE, along(np.atleast_2d(p)), 'right') - 1, 0, N - 1)
loc = lambda p, i: np.asarray(p, float)[:, :2] - org[i]
for r in roads:
    for i, p, h in split(r, EDGE):
        if len(p) < 2 or cum(p)[-1] < .5: continue
        piece[i]['roads'].append(dict(k=r['k'], name=r['name'], half=r['half'], lanes=r['lanes'], sh=r['sh'], y=r['y'], bridge=r['bridge'], h=r2(h) if r['bridge'] else [], p=r2(loc(p, i))))
for k in kerbs:
    for i, p, _ in split(dict(p=k, h=np.zeros(len(k))), EDGE):
        if len(p) > 2: piece[i]['kerbs'].append(r2(loc(p, i)))
for q in kept:
    w_ = which((q['a'] + q['b']) / 2); a_ = 0
    for j_ in range(1, len(w_) + 1):
        if j_ == len(w_) or w_[j_] != w_[a_]:
            e = min(j_ + 1, len(w_)); i = int(w_[a_])
            if e - a_ > 3: piece[i]['strips'].append(dict(a=r2(loc(q['a'][a_:e], i)), b=r2(loc(q['b'][a_:e], i)), w=q['w'], s=q['s']))
            a_ = j_
def tracks_of(t, i):   # part of a beam in this piece, one point more so that neighbours meet
    w_ = which(t[:, [0, 2]]); k = np.nonzero(w_ == i)[0]
    if not len(k): return None
    q = t[k[0]:min(k[-1] + 2, len(t))].copy(); q[:, 0] -= org[i][0]; q[:, 2] -= org[i][1]; return np.round(q, 2).tolist()
for i in range(N):
    two = [tracks_of(t, i) for t in beams]; piece[i]['two'] = [t for t in two if t and len(t) > 2]; piece[i]['beams'] = piece[i]['two']
    piece[i]['route'] = r2(loc(RT[(RS >= EDGE[i] - .01) & (RS <= EDGE[i + 1] + .01)], i)); piece[i]['up'] = r2(UP[(RS >= EDGE[i] - .01) & (RS <= EDGE[i + 1] + .01)])
for p in piers: i = int(which([p[:2]])[0]); piece[i]['piers'].append([round(p[0] - org[i][0], 2), round(p[1] - org[i][1], 2)] + [round(float(x), 3) for x in p[2:]])
for s in stations: i = int(which([s['p'].mean(0)])[0]); piece[i]['stations'].append(dict(name=s['name'], ar=s['ar'], en=s['en'], h=s['h'], p=r2(loc(s['p'], i))))
for r in roads:
    if r['bridge']:
        q, h = r['p'], r['h']; step = max(3, int(round(26 / max(1.0, cum(q)[-1] / max(1, len(q) - 1)))))
        for k in range(step // 2, len(q) - 1, step):
            if h[k] > 3.3 and not shapely.intersects(solid_ground, Point(q[k]).buffer(1.0)): i = int(which([q[k]])[0]); u = q[min(k + 1, len(q) - 1)] - q[max(k - 1, 0)]; piece[i]['fly'].append([round(q[k][0] - org[i][0], 2), round(q[k][1] - org[i][1], 2), round(math.atan2(*u), 3), round(float(h[k]), 2), r['half']])
# ---- streams of ordinary traffic besides the race lane ----
streams = []
streams.append(dict(lanes=4, y=.1, p=w_all, h=np.interp(along(w_all), RS, UP)))
for r in roads:
    if r['k'] in ('secondary', 'primary', 'tertiary') and not r['bridge'] and cum(r['p'])[-1] > 450 and r['lanes'] > 1:
        d = dist(r['p']); t = np.gradient(r['p'], axis=0); t /= np.hypot(*t.T)[:, None]; wd = 7.9 + (r['lanes'] - 1) * 1.65 + 1.9; m = (d > wd) & (shapely.distance(WL, shapely.points(r['p'])) > wd) & (np.abs((t * np.c_[frame(along(r['p']), 0)[1][:, 1], -frame(along(r['p']), 0)[1][:, 0]]).sum(1)) > .93)
        for a_, b_ in runs((d < 95) & m, 110): streams.append(dict(lanes=r['lanes'], y=r['y'], p=r['p'][a_:b_], h=np.zeros(b_ - a_)))
print('streams', len(streams), [round(cum(s['p'])[-1]) for s in streams])
km = lambda s: round(float(s), 1)
os.makedirs(G + 'data/w', exist_ok=True)
json.dump(dict(rt=r2(RT), up=r2(UP), edge=[km(x) for x in EDGE], first=FIRST, org=org, a=km(A), b=km(B), total=km(TOTAL), streams=[dict(lanes=s['lanes'], y=s['y'], p=r2(s['p']), h=r2(s['h']) if s['h'].max() > 0 else []) for s in streams],
    two=[np.round(b_, 2).tolist() for b_ in beams], stations=[dict(ar=s['ar'], en=s['en'], p=r2([s['p'].mean(0)])[0], s=km(along([s['p'].mean(0)])[0])) for s in stations]), open(G + 'data/road.json', 'w'), ensure_ascii=False, separators=(',', ':'))
for i in range(N): json.dump(piece[i], open(G + 'tools/map/raw%d.json' % i, 'w'), ensure_ascii=False, separators=(',', ':'))
print('written', os.path.getsize(G + 'data/road.json') // 1024, 'KB;', [{k: len(piece[i][k]) for k in ('roads', 'kerbs', 'strips', 'piers', 'fly', 'stations', 'route')} for i in range(N)])
if len(sys.argv) > 1:
    from PIL import Image, ImageDraw
    for i in range(N):
        q = RT[(RS >= EDGE[i]) & (RS <= EDGE[i + 1])]; x0, z0 = q.min(0) - 300; x1, z1 = q.max(0) + 300; Z = 1900 / max(x1 - x0, z1 - z0); im = Image.new('RGB', (int((x1 - x0) * Z), int((z1 - z0) * Z)), (206, 188, 150)); d = ImageDraw.Draw(im); f = lambda p: [((a_ - x0) * Z, (b_ - z0) * Z) for a_, b_ in p]
        for r in sorted(roads, key=lambda r: (r['bridge'], r['y'])): d.line(f(r['p']), (170, 60, 60) if r['bridge'] else (75, 75, 78), max(1, int(2 * (r['half'] + r['sh']) * Z)))
        d.line(f(RT), (255, 220, 0), 2); d.line(f(w_all), (0, 200, 255), 1)
        for t in TWO: d.line(f(t), (220, 30, 220), 1)
        for s in stations: d.polygon(f(s['p']), (90, 140, 200))
        im.save('%s/full%d.png' % (sys.argv[1], i))
