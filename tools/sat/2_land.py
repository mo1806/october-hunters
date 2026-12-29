"""Real houses, fields, palm groves and gardens beside the corridor, from tools/map/sat.npz (see 1_read.py). Changes data/w/p*.json in place and touches
nothing else there: roads, landmarks, shops, car parks, lamps and walls stay. Can be run again. Afterwards: tools/check_rail.py, dev/clear_lane.
  python tools/sat/2_land.py [folder for check pictures] [only=3]"""
import warnings; warnings.filterwarnings('ignore')
import sys, os, json, math, multiprocessing as mp; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import numpy as np, shapely
from shapely import LineString, Point, Polygon
from road_frame import *
from station_gate import inside
from full_places import COMPOUNDS
Z = np.load(G + 'tools/map/sat.npz'); Q = Z['q'].astype(float); AREA = Z['area']; HH = Z['h'].astype(float); PRES = Z['pres'].astype(float); CONF = Z['conf'].astype(float); X0, Z0 = Z['org']; NDVI = Z['ndvi'] / 200.; WC = Z['wc']; RED = Z['red']
C = Q.mean(1); SV, OF = so(C); FL = np.hypot(*(Q[:, 1] - Q[:, 0]).T), np.hypot(*(Q[:, 2] - Q[:, 1]).T); BIG = {}
for k, b in enumerate(Z['big']): BIG[int(b)] = Z['bc'][Z['bi'] == k][:-1].astype(float)
NEAR, FAR, FIELD = 430, 1500, 900
E = osm(); tg = lambda e: e.get('tags', {})
FIRST_LOOK = {690997905: (4, 0), 256064627: (2, 0), 642043225: (2, 0), 642043226: (3, 0), 691627328: (3, 0), 642043227: (3, 0), 642043229: (3, 0), 98821507: (4, 0), 692933353: (1, 0), 696671261: (4, 0), 696671262: (2, 0), 691395677: (4, 0)} | {i: (5, 0) for i in (691395672, 692774610, 691000010, 691000011, 691680880, 691680882, 691680888, 691680890, 691680897, 691680898, 691680899, 691680900)}   # as in dev/bake_estates.py
AREAS = []
for e in E.values():
    if e['type'] != 'way' or len(e.get('geometry', ())) < 4: continue
    st = FIRST_LOOK[e['id']][0] if e['id'] in FIRST_LOOK else COMPOUNDS[tg(e)['name']][0] if tg(e).get('name') in COMPOUNDS else None
    if st is not None: AREAS.append((Polygon([xz(p) for p in e['geometry']]).buffer(0), st))
def zone(s): return 'town' if s < 15000 else 'desert' if s < 16150 else 'farm' if s < 26650 else 'cairo'
def tri(poly, least, simple):
    out = []
    for g in getattr(poly, 'geoms', [poly]):
        if g.geom_type != 'Polygon' or g.area < least: continue
        g = g.simplify(simple).buffer(0)
        for h in getattr(g, 'geoms', [g]):
            if h.is_empty: continue
            for t in shapely.constrained_delaunay_triangles(h).geoms: out += np.array(t.exterior.coords)[:3].tolist()
    return out
def untri(L): t = np.array(L, float).reshape(-1, 3, 2); return shapely.union_all(shapely.make_valid(shapely.polygons(t)), grid_size=.01) if len(t) else Polygon()
def cells(m, i0, j0):   # the marked 10 m cells as one shape with soft corners
    i, j = np.nonzero(m)
    if not len(i): return Polygon()
    x, z = X0 + (j + j0) * 10., Z0 + (i + i0) * 10.; return shapely.union_all(shapely.box(x - .05, z - .05, x + 10.05, z + 10.05)).buffer(4.5).buffer(-8.5).buffer(4)
def at(L, p): p = np.atleast_2d(p); j = ((p[:, 0] - X0) / 10).astype(int).clip(0, L.shape[1] - 1); i = ((p[:, 1] - Z0) / 10).astype(int).clip(0, L.shape[0] - 1); return L[i, j]
def band(s0, s1, o0, o1, step=20.):
    s = np.unique(np.r_[np.arange(s0, s1, step), s1]); return Polygon(np.vstack([frame(s, np.full(len(s), float(o0)))[0], frame(s, np.full(len(s), float(o1)))[0][::-1]])).buffer(0)
def plot(s, o, w, d, pad=0.):
    c, n = frame([s], [o]); n = n[0] * (1 if o > 0 else -1); t = np.array([n[1], -n[0]]); c = c[0]; h = w / 2 + pad; return Polygon([c + t * x + n * z for x, z in ((-h, -pad), (h, -pad), (h, d + pad), (-h, d + pad))])
def piece(i):
    F = G + 'data/w/p%d.json' % i; W = json.load(open(F)); B4 = BEFORE[str(i)]; W.update({x: json.loads(json.dumps(v)) for x, v in B4.items()}); o_ = np.array(ORG[i], float); a, b = EDGE[i], EDGE[i + 1]; first = i == FIRST; rng = np.random.default_rng(500 + i); had = {k: len(W.get(k) or []) for k in ('infill', 'far', 'grass', 'soil', 'trees', 'palms')}
    P = lambda p: np.array(p, float)[:, :2] + o_; U = lambda L: shapely.union_all(L) if len(L) else Polygon()
    road = U([LineString(P(r['p'])).buffer(r['half'] + r['sh'], cap_style='flat') for r in W['roads'] if len(r['p']) > 1])
    lane_ = a > 15000   # alleys between brick houses are about 3 m wide, narrower than the game draws them: the houses may stand on their edge
    solid = U([LineString(P(r['p'])).buffer(1.5 if lane_ and r['k'] in ('residential', 'service', 'unclassified') and not r['bridge'] else r['half'] + r['sh'] + .9, cap_style='flat') for r in W['roads'] if len(r['p']) > 1])
    fixed = [solid, LineString(RT).buffer(11), LineString(np.array(ROAD['streams'][0]['p'], float)).buffer(11)] + [LineString(P(np.array(t)[:, [0, 2]])).buffer(2.8) for t in W['two']] + [Point(p[0] + o_[0], p[1] + o_[1]).buffer(1.9) for p in W['piers'] + W['fly']] + [LineString([(q[0] + o_[0], q[1] + o_[1]), (q[2] + o_[0], q[3] + o_[1])]).buffer(2) for q in W.get('portals') or []]
    fixed += [Polygon(P(s['p'])).buffer(8) for s in W['stations']] + [LineString(P(g)).buffer(4) for g in W.get('iron') or []] + [Point(q[0] + o_[0], q[1] + o_[1]).buffer(3) for q in W['slots']]
    own = [Polygon(P(q['p'])).buffer(0) for q in W['buildings'] if 'sat' not in q and len(q['p']) > 2]; W['buildings'] = [q for q in W['buildings'] if 'sat' not in q]
    water = untri([(x + o_[0], z + o_[1]) for x, z in W.get('water') or []]); lots = untri([(x + o_[0], z + o_[1]) for x, z in W['lots'] + W['fore']])
    places = json.load(open(G + 'data/places.json'))['places'] if first else W['places']; plots = []
    for q in places: f = abs(q['off']); sg = 1 if q['off'] > 0 else -1; plots.append(plot(q['s'] + a, q['off'], q['w'] + 5, q['d'] + 3).union(plot(q['s'] + a, max(10, f - 14) * sg, q['w'], min(14, max(1, f - 10)))))
    if first: plots += [band(a + s0, a + s1, o0, o1, 5) for s0, s1, o0, o1 in ((830, 902, -18, -68), (5735, 5858, 148, 292), (3284, 3370, 116, 242), (3725, 3975, 108, 432), (4105, 4160, 116, 140))]   # landmarks built by hand in world/corridor.gd and visual/
    if first:   # Mall of Arabia keeps its own ground (data/mall.json, in the frame of world.face(300, 122))
        m0, m1 = frame([a + 298, a + 302], [0, 0])[0]; X_ = (m1 - m0) / np.hypot(*(m1 - m0)); Y_ = np.array([-X_[1], X_[0]]); O_ = frame([a + 300], [122])[0][0]
        plots += [Polygon([O_ + X_ * x + Y_ * z for x, z in q]).buffer(0) for q in json.load(open(G + 'data/mall.json'))['zone']]
    taken = U(plots); hard = U(fixed + [water.buffer(3), lots.buffer(1)] + [q.buffer(1.5) for q in own]).union(taken); shapely.prepare(hard); walls = U([LineString(P(q['p'])).buffer(.7) for q in ((json.load(open(G + 'data/estates.json'))['walls'] if first else W.get('estate_walls')) or [])]); shapely.prepare(walls)
    # ---- houses: every outline seen from above, on its own spot ----
    me = (SV >= a) & (SV < b) if 0 < i < N - 1 else (SV >= a) if i else (SV < b); k = np.nonzero(me & (np.abs(OF) < NEAR) & (AREA > 38) & (CONF > .62))[0]; k = k[np.argsort(-AREA[k])]
    infill = []; homes = []; big = 0; gone = {'road': 0, 'wall': 0, 'twin': 0}; cell = {}
    for h in k:
        z = zone(SV[h]); q = Q[h]; c = C[h]; u, v = q[1] - q[0], q[2] - q[1]; lu, lv = FL[0][h], FL[1][h]
        if min(lu, lv) < 4.5: continue
        g = math.sqrt(min(1, AREA[h] / (lu * lv))) if AREA[h] < 700 else 1.; box = Polygon(c + (q - c) * g); shape = Polygon(BIG[h]).buffer(0) if int(h) in BIG and len(BIG[h]) > 2 else box
        if shape.geom_type != 'Polygon': shape = box
        large = AREA[h] > 1100 or max(lu, lv) * g > 58
        if hard.intersects(shape if large else box):   # a corner over the kerb: a little smaller; more than that: the map's thing stands there
            for k_ in (.88, .76) if not large else ():
                box = Polygon(c + (q - c) * g * k_)
                if not hard.intersects(box): break
            else: gone['road'] += 1; continue
        if walls.intersects(shape if large else box): gone['wall'] += 1; continue
        near_ = [homes[n] for x in range(-1, 2) for y in range(-1, 2) for n in cell.get((int(c[0] // 60) + x, int(c[1] // 60) + y), ())]; this = shape if large else box; bad = max([this.intersection(o).area for o in near_] or [0]) / this.area
        if bad > .12: gone['twin'] += 1; continue
        if bad > 0 and not large: this = box = Polygon(c + (np.array(box.exterior.coords)[:4] - c) * .88)
        hgt = HH[h] * (1.25 if z == 'cairo' else 1.0); fl = int(np.clip(round(hgt / 3.2), {'town': 2, 'desert': 1, 'farm': 1, 'cairo': 2}[z] if AREA[h] > 70 else 1, 14))
        n = len(homes); homes.append(this); [cell.setdefault((x, y), []).append(n) for x in range(int(this.bounds[0] // 60), int(this.bounds[2] // 60) + 1) for y in range(int(this.bounds[1] // 60), int(this.bounds[3] // 60) + 1)]
        if large: p = np.array(shape.exterior.coords)[:-1]; big += 1; W['buildings'].append(dict(id=int(7e9) + int(h), p=(p - o_).round(2).tolist(), levels=0, name='', en='', kind='yes', d=round(abs(float(OF[h])), 1), floors=min(fl, 8), sat=1)); continue
        st = 7 if z in ('farm', 'cairo') else 0
        if z == 'cairo' and rng.random() < .35 or z == 'desert' and rng.random() < .3: st = 7 - st
        pt = Point(c)
        for A_, l_ in AREAS:
            if A_.contains(pt): st = l_; break
        p = np.array(box.exterior.coords)[:4]; ln = frame([SV[h]], [0])[0][0]; e = max(range(4), key=lambda j: ((p[j] + p[(j + 1) % 4]) / 2 - c) @ (ln - c) / max(1, np.hypot(*((p[j] + p[(j + 1) % 4]) / 2 - c))))
        infill.append(dict(p=(p - o_).round(2).tolist(), floors=fl, d=float(round(abs(OF[h]))), look=[int(st), fl, int(e)]))
    W['infill'] = infill; W['sat'] = 1; HT = shapely.STRtree(homes) if homes else None
    # ---- the town further out: single big houses, small ones together, same places and heights ----
    k = np.nonzero(me & (np.abs(OF) >= NEAR + 6) & (np.abs(OF) < (FAR if zone((a + b) / 2) != 'cairo' else 1150)) & (AREA > 45) & (CONF > .62))[0]; far = []; lump = {}; step = 34. if zone((a + b) / 2) != 'cairo' else 36.
    for h in k:
        if AREA[h] > 260: far.append(h)
        else: lump.setdefault((int(C[h][0] // step), int(C[h][1] // step)), []).append(h)
    out = []
    def add(c, w, d, yaw, h): out.append((*(c - o_), yaw, w, d, int(np.clip(round(h / 3.2), 1, 14))))
    up = 1.25 if zone((a + b) / 2) == 'cairo' else 1.0
    for h in far: u = Q[h][1] - Q[h][0]; g = math.sqrt(min(1, AREA[h] / (FL[0][h] * FL[1][h]))); add(C[h], FL[0][h] * g, FL[1][h] * g, math.atan2(-u[1], u[0]), HH[h] * up)
    for L in lump.values():
        L = np.array(L); w_ = AREA[L]; c = (C[L] * w_[:, None]).sum(0) / w_.sum(); m = L[w_.argmax()]; u = Q[m][1] - Q[m][0]; g = math.sqrt(min(w_.sum() * 1.1, step * step * .8) / (FL[0][m] * FL[1][m])); r = np.clip(FL[0][m] / FL[1][m], .6, 1.7); s_ = math.sqrt(FL[0][m] * FL[1][m]) * g; add(c, s_ * math.sqrt(r), s_ / math.sqrt(r), math.atan2(-u[1], u[0]), float((HH[L] * w_).sum() / w_.sum()) * up)
    W['far'] = [[round(float(v), 2) for v in t] for t in out]
    # ---- fields, bare soil, gardens: 10 m cells of the satellite picture ----
    here = band(a, b, -FIELD, FIELD); bx = here.bounds; j0, i0 = max(0, int((bx[0] - X0) / 10)), max(0, int((bx[1] - Z0) / 10)); j1, i1 = int((bx[2] - X0) / 10) + 1, int((bx[3] - Z0) / 10) + 1; n = NDVI[i0:i1, j0:j1]; w = WC[i0:i1, j0:j1]; xc, zc = np.meshgrid(X0 + (np.arange(j0, j0 + n.shape[1]) + .5) * 10, Z0 + (np.arange(i0, i0 + n.shape[0]) + .5) * 10); s_, f_ = so(np.c_[xc.ravel(), zc.ravel()]); s_, f_ = s_.reshape(n.shape), f_.reshape(n.shape)
    farm = (s_ > 15800) & (s_ < 27600); green = np.where(farm, n > .36, n > .27); soil = farm & ~green & ((w == 40) | (w == 30) & (n > .15)) | ~farm & (w == 40) & ~green & (n > .12)
    away = U([road.buffer(.7), water, lots, taken]); big_ = U([Polygon(P(q['p'])).buffer(.5) for q in W['buildings'] if len(q['p']) > 2])
    def land(m, least, simple): g = cells(m, i0, j0).intersection(here); return g.simplify(simple).buffer(0).difference(away).difference(big_)
    strips = band(a, b, -46, 46, 10)
    gr, sl = land(green, 90, 2.0), land(soil, 150, 2.5); keep = untri([(x + o_[0], z + o_[1]) for x, z in W['lawn']]); ok = strips.union(cells((n > .2) & ~farm, i0, j0).buffer(3)); lawn = keep.intersection(ok); gr = gr.difference(lawn)
    near_h = U([homes[x].buffer(.6) for x in HT.query(lawn, 'intersects')]) if HT is not None and not lawn.is_empty else Polygon(); lawn = lawn.difference(near_h); path = untri([(x + o_[0], z + o_[1]) for x, z in W['paths']]).intersection(lawn.buffer(4)).difference(near_h)
    bank = water.buffer(9).difference(water).intersection(here).difference(U([road.buffer(.7), taken])) if not water.is_empty else Polygon(); gr = gr.union(bank); sl = sl.difference(gr)
    tm = lambda L: [[round(float(x - o_[0]), 2), round(float(z - o_[1]), 2)] for x, z in L]
    crop = gr.difference(bank).intersection(cells(green & farm & ~(w == 10), i0, j0)); gr = gr.difference(crop); W['crop'] = tm(tri(crop, 60, 1.0)); W['grass'] = tm(tri(gr, 60, 1.0)); W['soil'] = tm(tri(sl, 120, 1.5)); W['lawn'] = tm(tri(lawn, 12, .3)); W['paths'] = tm(tri(path, 6, .3))
    # ---- plants: the ones by the road and the water stay, the rest grows where the picture is green ----
    cut = W.get('cut', {}) if first else None; rf = U([hard, road.buffer(1.5)]); shapely.prepare(rf); wide = water.buffer(13); shapely.prepare(wide)
    def free(p, room):   # not in a house, on a road or in the way through a petrol station
        if not len(p): return np.zeros(0, bool)
        g = shapely.points(p); m = np.ones(len(p), bool)
        if HT is not None: m[np.unique(HT.query(g, 'dwithin', distance=room)[0])] = False
        return m
    counts = {}; fresh = {'trees': [], 'palms': [], 'bush': []}
    dens = np.zeros(n.shape); dist = np.abs(f_); T_ = w == 10
    dens = np.where(farm, np.where(T_ & (n > .3), .62, np.where(green, .012, .01 * (n > .25))), np.where(n > .27, np.clip((n - .2) * 2.2, .1, .75), 0)) * np.where(dist < 130, 1.0, np.where(dist < 260, .6, np.where(dist < NEAR, .34, np.where(dist < 650, .12 * T_, 0)))) * (dist > 13) * (s_ >= a) * (s_ < b)
    got = rng.poisson(dens); ii, jj = np.nonzero(got); rep = got[ii, jj]; p = np.c_[xc[ii, jj].repeat(rep), zc[ii, jj].repeat(rep)] + rng.uniform(-5, 5, (rep.sum(), 2)); fm = farm[ii, jj].repeat(rep)
    if len(p):
        m = free(p, 1.9) & ~shapely.contains_xy(rf, p) & ~inside(p - o_, o_, 2.2); p, fm = p[m], fm[m]; r = rng.random(len(p)); kind = np.where(fm, np.where(r < .66, 1, np.where(r < .92, 0, 2)), np.where(r < .60, 0, np.where(r < .82, 1, 2)))
        for x, q in enumerate(('trees', 'palms', 'bush')): fresh[q] = [[round(float(u - o_[0]), 2), round(float(v - o_[1]), 2), round(float(rng.uniform(.75, 1.25)), 2)] for u, v in p[kind == x]]
    for q in ('trees', 'palms', 'bush', 'ball'):
        L = W[q]; pt = np.array([t[:2] for t in L], float).reshape(-1, 2) + o_; f = np.abs(so(pt)[1]) if len(pt) else np.zeros(0); z = so(pt)[0] if len(pt) else np.zeros(0)
        stay = ((f < np.where((z > 15000), 24, 46)) | (shapely.contains_xy(wide, pt) if len(pt) and not water.is_empty else False)) & free(pt, 1.5) if len(pt) else np.zeros(0, bool)
        if first: cut[q] = sorted({*cut.get(q, []), *np.nonzero(~stay)[0].tolist()}); W[q] = L + fresh.get(q, [])
        else: W[q] = [t for t, m in zip(L, stay) if m] + fresh.get(q, [])
    for q, room in (('boards', 5.0), ('lamps', 1.0), ('mupi', 1.5)):   # nothing of the street furniture inside a house: here the house goes for a lamp, the board for a house
        L = W.get(q) or []; m = free(np.array([t[:2] for t in L], float).reshape(-1, 2) + o_, room)
        if q == 'boards': W[q] = [t for t, x in zip(L, m) if x]
        elif not m.all():
            hit = {int(x) for x in HT.query(shapely.points(np.array([t[:2] for t, x in zip(L, m) if not x], float) + o_), 'dwithin', distance=room)[1]}; bad = {tuple((np.array(homes[x].exterior.coords)[0] - o_).round(2)) for x in hit}; W['infill'] = [h for h in W['infill'] if tuple(h['p'][0]) not in bad]
    json.dump(W, open(F, 'w'), ensure_ascii=False, separators=(',', ':'))
    if DRAW: picture(i, W, o_, a, b, B4)
    return i, {k: '%d>%d' % (v, len(W[k]) - (len(cut.get(k, [])) if first and k in ('trees', 'palms') else 0)) for k, v in had.items()}, 'big', big, gone, 'KB', os.path.getsize(F) // 1000
def picture(i, W, o_, a, b, B4):
    from PIL import Image, ImageDraw
    q = RT[(RS >= a) & (RS <= b)]; x0, z0 = q.min(0) - 470; x1, z1 = q.max(0) + 470; S = 2000 / max(x1 - x0, z1 - z0); im = Image.new('RGB', (int((x1 - x0) * S), int((z1 - z0) * S)), (214, 196, 152)); d = ImageDraw.Draw(im); f = lambda p: [((t[0] + o_[0] - x0) * S, (t[1] + o_[1] - z0) * S) for t in p]
    for k, c in (('soil', (128, 92, 62)), ('crop', (96, 170, 50)), ('grass', (112, 158, 66)), ('lawn', (80, 170, 60)), ('paths', (225, 205, 175)), ('lots', (100, 100, 105)), ('water', (60, 110, 160))):
        L = W.get(k) or []; [d.polygon(f(L[j:j + 3]), c) for j in range(0, len(L), 3)]
    for r in W['roads']: d.line(f(r['p']), (60, 60, 66), max(1, int(2 * (r['half'] + r['sh']) * S)))
    for h in W['infill']: d.polygon(f(h['p']), {7: (165, 80, 55), 0: (205, 165, 115), 1: (230, 150, 100)}.get(h['look'][0], (238, 232, 222)), (60, 50, 40))
    for h in W['buildings']: d.polygon(f(h['p']), (110, 130, 170) if 'sat' in h else (60, 90, 200))
    for k, c in (('trees', (20, 90, 20)), ('palms', (0, 120, 80))):
        for t in W[k][(len(B4[k]) if i == FIRST else 0):]: u, v = f([t])[0]; d.ellipse((u - 1.3, v - 1.3, u + 1.3, v + 1.3), c)
    im.save('%s/sat%d.png' % (DRAW, i))
ONLY = [int(x[5:]) for x in sys.argv if x.startswith('only=')]; DRAW = next((x for x in sys.argv[1:] if '=' not in x), None)
import gzip
KEEP = G + 'tools/map/land_before.json.gz'   # the lists this script thins out, as they were, so that it can run again
if not os.path.exists(KEEP):
    old = {str(i): {x: q[x] for x in ('trees', 'palms', 'bush', 'ball', 'lawn', 'paths', 'boards', 'cut', 'grass') if x in q} for i in range(N) for q in [json.load(open(G + 'data/w/p%d.json' % i))]}
    with gzip.open(KEEP, 'wt') as f_: json.dump(old, f_, separators=(',', ':'))
BEFORE = json.load(gzip.open(KEEP, 'rt'))
if __name__ == '__main__':
    with mp.get_context('fork').Pool(4) as pool:
        for r in pool.imap_unordered(piece, [k for k in (8, 2, 0, 1, 3, 7, 5, 6, 4) if not ONLY or k in ONLY]): print(*r, flush=True)
