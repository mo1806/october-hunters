"""The whole corridor, step 2 of 2: landmarks, houses, fields, canals, plants. Needs tools/export_full.py first. Writes data/w/p*.json, and data/names.json.
The houses and fields made here are only filler: data/w has been changed since (city work of 2026-12-28, real land in tools/sat/2_land.py), so running this again loses that.
  python tools/export_land.py [folder for check pictures]"""
import warnings; warnings.filterwarnings('ignore')
import sys, os, math, json, collections, multiprocessing as mp; sys.path.insert(0, os.path.dirname(__file__))
from clear_road import clear as clear_road_
from road_frame import *
from shapely import LineString, Point, Polygon
from full_places import PLACES, LOTS, GANTRIES, KNOWN, SIZE, COMPOUNDS, SKIP
E = osm(); r2 = lambda p: np.round(np.asarray(p, float), 2).tolist(); r3 = lambda L: [[round(float(v), 2) for v in t] for t in L]
def tags(e): return e.get('tags', {})
WAYS = [(e, np.array([xz(p) for p in e['geometry']])) for e in E.values() if e['type'] == 'way' and 'geometry' in e]
WS = np.array([so([g.mean(0)]) for _, g in WAYS])[:, :, 0]   # middle of every way: along, left
def zone(s): return 'oct' if s < ROAD['a'] else 'zayed' if s < 15000 else 'desert' if s < 16150 else 'farm' if s < 26650 else 'cairo'
def tri(poly, least=60, simple=.3):
    out = []
    if poly.is_empty or poly.bounds[0] > 9e6: return out
    for g in getattr(poly, 'geoms', [poly]):
        if g.geom_type != 'Polygon' or g.area < least: continue
        for t in shapely.constrained_delaunay_triangles(g.simplify(simple)).geoms: out += np.array(t.exterior.coords)[:3].tolist()
    return out
def band(s0, s1, o0, o1, step=10.):
    s = np.unique(np.r_[np.arange(s0, s1, step), s1]); return Polygon(np.vstack([frame(s, np.full(len(s), float(o0)))[0], frame(s, np.full(len(s), float(o1)))[0][::-1]])).buffer(0)
def plot(s, o, w, d, pad=0.):   # rectangle whose front is o metres from the lane, going away from it
    c, n = frame([s], [o]); n = n[0] * (1 if o > 0 else -1); t = np.array([n[1], -n[0]]); c = c[0]; h = w / 2 + pad; return Polygon([c + t * x + n * z for x, z in ((-h, -pad), (h, -pad), (h, d + pad), (-h, d + pad))])
def quad(b): return np.array(b.exterior.coords)[:4]
def piece(i):
    raw = {k: [] for k in ('stations', 'piers', 'fly', 'strips', 'kerbs', 'two', 'beams')} | json.load(open(G + 'tools/map/raw%d.json' % i)); o_ = np.array(ORG[i]); a, b = EDGE[i], EDGE[i + 1]; rng = np.random.default_rng(100 + i); W = raw; mid_zone = zone((a + b) / 2)
    P = lambda r: np.array(r['p']) + o_
    road = shapely.union_all([LineString(P(r)).buffer(r['half'] + r['sh'], cap_style='flat') for r in raw['roads'] if len(r['p']) > 1]); beams = shapely.union_all([LineString(np.array(t)[:, [0, 2]] + o_).buffer(2.6) for t in raw['two']] or [Point(1e7, 0)]); pier = shapely.union_all([Point(p[0] + o_[0], p[1] + o_[1]).buffer(1.6) for p in raw['piers'] + raw['fly']] or [Point(1e7, 0)])
    stn = shapely.union_all([Polygon(np.array(s['p']) + o_).buffer(8) for s in raw['stations']] or [Point(1e7, 0)])
    # water: canals keep their real course
    canals = []; rails = []
    for (e, g), (s, o) in zip(WAYS, WS):
        t = tags(e)
        if t.get('waterway') in ('canal', 'river', 'drain') or t.get('natural') == 'water':
            ss = so(g); 
            if ss[0].max() < a or ss[0].min() > b or np.abs(ss[1]).min() > 420: continue
            canals.append(Polygon(g).buffer(0) if t.get('natural') == 'water' and len(g) > 3 and np.allclose(g[0], g[-1]) else LineString(g).buffer(float(t.get('width', 0) or 0) / 2 or (10 if 'name' in t else 5), cap_style='flat'))
        if t.get('railway') == 'rail' and a - 50 < s < b + 50 and abs(o) < 600: rails.append(g)
    here = band(a, b, -430, 430, 20); water = shapely.union_all(canals).intersection(here) if canals else Polygon(); bank = water.buffer(9).difference(water).intersection(here) if not water.is_empty else Polygon(); iron = shapely.union_all([LineString(g).buffer(3.4) for g in rails]) if rails else Polygon()
    # mapped buildings
    builds, blocks, foot = [], [], []
    for (e, g), (s, o) in zip(WAYS, WS):
        t = tags(e)
        if t.get('building', 'no') in ('no', 'roof', 'train_station') or not a <= s < b or abs(o) > 430 or e['id'] in SKIP or len(g) < 4: continue
        q = Polygon(g).buffer(0)
        if q.is_empty or q.geom_type != 'Polygon' or q.area < 20 or q.buffer(-.5).intersects(road) or q.intersects(beams): continue
        box = q.minimum_rotated_rectangle; foot.append(q); fl = float(t.get('building:levels') or 0)
        if t.get('name') and q.area > 60: builds.append(dict(id=e['id'], p=r2(np.array(q.exterior.coords)[:-1] - o_), levels=fl, name=t['name'], en=t.get('name:en', ''), kind=t['building'], d=round(abs(float(o)), 1), floors=int(fl or (6 if mid_zone == 'cairo' else 4)))); continue
        if q.area / box.area > .72 and box.geom_type == 'Polygon':
            x, y = quad(box)[1] - quad(box)[0], quad(box)[2] - quad(box)[1]
            if min(np.hypot(*x), np.hypot(*y)) > 5 and max(np.hypot(*x), np.hypot(*y)) < 60: blocks.append((box, abs(o), int(fl or (rng.integers(5, 12) if mid_zone == 'cairo' else rng.integers(3, 6))), 0 if mid_zone != 'cairo' or rng.random() < .45 else 7)); continue
        builds.append(dict(id=e['id'], p=r2(np.array(q.exterior.coords)[:-1] - o_), levels=fl, name='', en='', kind=t['building'], d=round(abs(float(o)), 1), floors=int(fl or 5)))
    built = shapely.union_all([q.buffer(1.5) for q in foot] or [Point(1e7, 0)]); fixed = shapely.union_all([road.buffer(1.0), beams, pier, stn, water.buffer(3), iron, built]); shapely.prepare(fixed); shapely.prepare(road)
    # ---- landmarks: the nearest free plot to where the map has them ----
    places, plots, told = [], [], []
    for s, o, kind, ar, sign, c1, c2, c3, *more in PLACES:
        if not a <= s < b: continue
        w, d, h = more[0] if more else SIZE[kind]; sg = 1 if o > 0 else -1; best = None; front0 = abs(o) - d / 2
        for _, ds, do in sorted((abs(ds) + abs(do) * 1.3, ds, do) for ds in range(-120, 121, 5) for do in range(-60, 96, 5)):
            f = front0 + do
            if f < 13 or not a + w / 2 + 4 < s + ds < b - w / 2 - 4: continue
            q = plot(s + ds, f * sg, w, d, 1.0)
            if fixed.intersects(q) or any(q.intersects(p) for p in plots): continue
            best = (s + ds, f, q); break
        if not best: told.append('NO ROOM ' + ar); continue
        s2, f, q = best; plots.append(plot(s2, f * sg, w + 5, d + 3).union(plot(s2, max(13, f - 13) * sg, w, 13)).buffer(0)); places.append(dict(s=round(s2 - a, 1), off=round(f * sg, 1), kind=kind, name=ar, sign=sign, col=c1, ink=c2, alt=c3, w=w, d=d, h=h))
        if abs(s2 - s) + abs(f - front0) > 60: told.append('%s moved %.0f along, %.0f away' % (ar, s2 - s, f - front0))
    taken = shapely.union_all(plots or [Point(1e7, 0)])
    lots = shapely.union_all([band(s0, s1, o0, o1, 5) for s0, s1, o0, o1 in LOTS if a <= s0 < b] or [Point(1e7, 9).buffer(1)]).difference(fixed).difference(taken); slots = []
    for s0, s1, o0, o1 in LOTS:
        if not a <= s0 < b: continue
        o = min(abs(o0), abs(o1)) + 3.5; sg = 1 if o0 > 0 else -1; k = 0
        while o < max(abs(o0), abs(o1)) - 2.5:
            sv = np.arange(s0 + 3, s1 - 3, 2.75); p, n = frame(sv, np.full(len(sv), o * sg))
            for (x, z), m in zip(p, n):
                if lots.contains(Point(x, z).buffer(2.6)): slots.append((x - o_[0], z - o_[1], math.atan2(m[0], m[1]) + (math.pi if rng.random() < .3 else 0) + rng.normal(0, .012), int(rng.integers(0, 6)) if rng.random() < .72 else -1, 1 if rng.random() < .13 else 0))
            o += 5.3 if k % 2 == 0 else 11.5; k += 1
    # show cars
    busy = shapely.union_all([fixed, taken, lots.buffer(1.5), bank.buffer(1)]); shapely.prepare(busy); free = lambda q: not busy.intersects(q)
    # ---- compounds with their own look and walls ----
    areas = []
    for (e, g) in WAYS:
        if e['id'] in COMPOUNDS or tags(e).get('name', '') in COMPOUNDS:
            st, fl, wall = COMPOUNDS[tags(e).get('name', '')]
            if len(g) > 3: areas.append((Polygon(g).buffer(0), st, fl, wall))
    walls = []; wline = []
    for q, st, fl, wall in areas:
        if not wall: continue
        for ring in getattr(q.buffer(-1.0).simplify(.6), 'geoms', [q.buffer(-1.0).simplify(.6)]):
            if ring.is_empty: continue
            l = ring.exterior.intersection(band(a, b, -270, 270, 20)).difference(road.buffer(1.4)).difference(built).difference(taken).difference(beams.buffer(2))
            for x in getattr(l, 'geoms', [l]):
                if x.geom_type == 'LineString' and x.length > 6: walls.append(dict(k=wall, p=r2(np.array(x.coords) - o_))); wline.append(x)
    wbuf = shapely.union_all([x.buffer(1.6) for x in wline] or [Point(1e7, 0)]); shapely.prepare(wbuf)
    infill = []; homes = []; trees, palms, bush, ball, lamps, mupi = [], [], [], [], [], []
    def home(q, d, fl, st):
        c = np.array(q.centroid.coords[0]); s, o = so([c]); p = quad(q); near = frame(s, [0])[0][0]
        e = max(range(4), key=lambda k: ((p[k] + p[(k + 1) % 4]) / 2 - c) @ (near - c)); infill.append(dict(p=r2(p - o_), floors=int(fl), d=float(round(d)), look=[int(st), int(fl), int(e)])); homes.append(q)
    for q, d, fl, st in blocks:
        if not taken.intersects(q): home(q, d, fl, st)
    def rows(s0, s1, sides, o0, o1, dep, wid, gap, look, floors, skip=.15, step=None, pad=1.0):
        tree_ = []
        for side in sides:
            o = o0
            while o < o1:
                sv = s0 + 4.0; dd = rng.uniform(*dep)
                while sv < s1 - 4:
                    w = rng.uniform(*wid); st, fl = look, rng.integers(*floors)
                    q = plot(sv + w / 2, side * (o + rng.uniform(0, 2.0)), w, dd)
                    if rng.random() > skip and free(q.buffer(pad)) and not wbuf.intersects(q):
                        c = q.centroid; s_ = st
                        for A_, l_, f_, _ in areas:
                            if A_.contains(c): s_, fl = l_, int(rng.integers(f_[0], f_[1] + 1)); break
                        home(q, o, fl, s_)
                        if mid_zone != 'cairo' and rng.random() < .45:
                            t = np.array(plot(sv + w + 2.5, side * (o - 1.5), 1, 1).centroid.coords[0])
                            if free(Point(t).buffer(1)): tree_.append((*t, rng.uniform(.8, 1.3)))
                    sv += w + rng.uniform(*gap)
                o += dd + (step or 9.0)
        return tree_
    fields = {'grass': [], 'soil': []}; far = []; lawn = []; paths = []
    zones = []; s = a
    for z, end in (('oct', ROAD['a']), ('first', ROAD['b']), ('zayed', 15000), ('desert', 16150), ('farm', 26650), ('cairo', TOTAL)):
        lo, hi = max(a, s if z == 'oct' else {'first': ROAD['a'], 'zayed': ROAD['b'], 'desert': 15000, 'farm': 16150, 'cairo': 26650}[z]), min(b, end)
        if hi - lo > 5: zones.append((z, lo, hi))
    for z, lo, hi in zones:
        if z in ('oct', 'zayed'):
            trees += rows(lo, hi, (-1, 1), 46, 430, (12, 17), (13, 24), (4, 11), 0, (3, 7), .25, 11)
            for side, o0, o1 in ((-1, 30, 42), (1, 58, 74), (-1, 60, 72)):
                L = band(lo, hi, side * o0, side * o1).difference(busy.buffer(1.5)).difference(shapely.union_all([h.buffer(2) for h in homes[-1600:]] or [Polygon()])).difference(wbuf).buffer(-1.2).buffer(1.2); pv = band(lo, hi, side * (o1 - 2.6), side * o1).intersection(L); L = L.difference(pv); lawn += tri(L); paths += tri(pv, 8)
                sv = np.arange(lo + 4, hi - 4, 7.5); p, _ = frame(sv, side * rng.uniform(o0 + 2, o1 - 4, len(sv))); shapely.prepare(L)
                for x, zz in p[shapely.contains_xy(L, p)]: u = rng.random(); (ball if u < .40 else trees if u < .60 else palms if u < .82 else bush if u < .95 else []).append((x, zz, rng.uniform(.8, 1.2)))
        elif z == 'desert':
            trees += rows(lo, hi, (-1, 1), 150, 430, (12, 18), (14, 24), (10, 30), 0, (2, 5), .55, 20)
            for side in (-1, 1):
                for _ in range(int((hi - lo) / 5)):
                    x = frame([rng.uniform(lo, hi)], [side * rng.uniform(24, 200)])[0][0]
                    if free(Point(x).buffer(2)): (palms if rng.random() < .6 else bush).append((*x, rng.uniform(.7, 1.2)))
        elif z == 'cairo':
            rows(lo, hi, (-1, 1), 17, 430, (9, 14), (9, 15), (0.1, 1.6), 7, (4, 11), .06, 2.6)
            rows(lo, hi, (-1, 1), 16, 125, (7, 10), (6.2, 9), (0.1, .8), 7, (3, 9), .06, 1.2, pad=.25)
        elif z == 'farm':
            for side in (-1, 1):
                o = 22.0 if side > 0 else 34.0
                while o < 425:
                    wd = rng.uniform(34, 58) if o < 90 else rng.uniform(50, 100); sv = lo
                    while sv < hi - 8:
                        ln = min(rng.uniform(45, 125), hi - sv); q = band(sv, sv + ln - 2.5, side * o, side * (o + wd - 2.5), 20)
                        m = np.array(q.centroid.coords[0]); town = .5 + .5 * math.sin(m[0] / 410. + side) * math.cos(m[1] / 330. + m[0] / 900.); u = rng.random(); c_ = q.difference(busy)
                        if u < .16 + .30 * town:   # a clump of red brick houses that grew into the fields
                            rows(sv, sv + ln, (side,), o, o + wd - 8, (9, 13), (9, 15), (.3, 5), 7, (2, 7), .22, 3.5)
                        elif u < .64: fields['grass'] += tri(c_.simplify(1), 80, 1.0)
                        elif u < .82: fields['soil'] += tri(c_.simplify(1), 80, 1.0)
                        else:   # date palms in rows
                            fields['grass'] += tri(c_.simplify(1), 80, 1.0)
                            if o < 200:
                                for x_ in np.arange(sv + 4, sv + ln - 4, 8.5):
                                    for y_ in np.arange(o + 4, o + wd - 4, 9.0):
                                        x = frame([x_], [side * y_])[0][0] + rng.uniform(-.7, .7, 2)
                                        if free(Point(x).buffer(1.2)): palms.append((*x, rng.uniform(.85, 1.25)))
                        if o < 230:   # trees and bushes on the edges of the plots
                            for k in range(int(ln / 13)):
                                x = frame([sv + k * 13 + rng.uniform(0, 5)], [side * (o + wd - 1.2)])[0][0]
                                if rng.random() < .62 and free(Point(x).buffer(1.0)): v = rng.random(); (trees if v < .40 else palms if v < .62 else bush).append((*x, rng.uniform(.7, 1.3)))
                        sv += ln
                    o += wd
        # the horizon
        dens = {'oct': .60, 'zayed': .62, 'desert': .18, 'farm': .22, 'cairo': .95, 'first': 0}[z]
        if dens:
            for side in (-1, 1):
                for o in np.arange(452, 1500 if z != 'cairo' else 1150, 46.0 if z != 'cairo' else 34.0):
                    for sv in np.arange(lo, hi, 36.0 if z != 'cairo' else 27.0):
                        c, n = frame([sv], [side * o]); c = c[0] + rng.uniform(-6, 6, 2); den = dens + .38 * math.sin(c[0] / 330 + side) * math.cos(c[1] / 270)
                        if rng.random() < den: far.append((*(c - o_), math.atan2(n[0][0], n[0][1]), rng.uniform(15, 27), rng.uniform(12, 18), int(rng.integers(3, 7)) if z not in ('cairo',) else int(rng.integers(5, 13))))
    if far: m = np.abs(so(np.array([f[:2] for f in far]) + o_)[1]) > 436; far = [f for f, k in zip(far, m) if k]
    # trees by the canals
    if not bank.is_empty:
        for g in getattr(bank, 'geoms', [bank]):
            l = g.exterior.length if g.geom_type == 'Polygon' else 0
            rim = g.buffer(-4).boundary
            for k in range(int(l / 14)):
                x = np.array(rim.interpolate(rng.uniform(0, 1), normalized=True).coords[0]) if not rim.is_empty else None
                if x is not None and not fixed.intersects(Point(x)): (trees if rng.random() < .6 else palms).append((*x, rng.uniform(.8, 1.4)))
    # lamps in the separators, small adverts, bushes in the wide middle
    for q in raw['strips']:
        A, B = np.array(q['a']) + o_, np.array(q['b']) + o_; m = (A + B) / 2; t = B - A; t /= np.maximum(np.hypot(*t.T), 1e-6)[:, None]; wd = np.hypot(*(B - A).T)
        if np.median(wd) > 9:
            for k in range(len(m)):
                for _ in range(rng.poisson(.07)):
                    p = A[k] + (B[k] - A[k]) * rng.uniform(.06, .94)
                    if not pier.intersects(Point(p)): bush.append((*p, rng.uniform(.35, 1.1)))
            for k in range(8, len(m) - 3, 18):   # poles along both edges of the wide middle
                p = A[k] + t[k] * 1.4
                if abs(so([p])[1][0]) < 45: lamps.append((*p, math.atan2(t[k][0], t[k][1]), 2))
            continue
        for k in range(6, len(m) - 3, 17): lamps.append((*m[k], math.atan2(t[k][0], t[k][1]), 2))
        for k in range(14, len(m) - 3, 34):
            if wd[k] > .7: mupi.append((*m[k], math.atan2(t[k][0], t[k][1])))
        if np.median(wd) > 2.5:
            for k in range(3, len(m) - 3, 6): bush.append((*m[k], rng.uniform(.5, .9)))
    ls = so([l[:2] for l in lamps])[0] if lamps else np.zeros(0)   # nowhere without street lamps
    for s in np.arange(a + 20, b - 10, 36.0):
        if len(ls) and np.abs(ls - s).min() < 60: continue
        up_ = np.interp(s, RS, UP); p, n = frame([s], [-9.6]); 
        if up_ < .05 and not road.intersects(Point(p[0]).buffer(.4)): lamps.append((*p[0], math.atan2(n[0][0], n[0][1]), 2))
    if homes:   # nothing grows through a house
        H = shapely.STRtree(homes); ok = lambda L: [t for t in L if not len(H.query(Point(t[0], t[1]).buffer(1.5), 'intersects'))]; trees, palms, bush, ball = ok(trees), ok(palms), ok(bush), ok(ball)
    rf = road.buffer(.6); shapely.prepare(rf); clear = lambda L: [t for t in L if not rf.contains(Point(t[0], t[1])) and not pier.contains(Point(t[0], t[1]))]; trees, palms, bush, ball = clear(trees), clear(palms), clear(bush), clear(ball)
    boards = []
    for k, s in enumerate(np.arange(a + 90, b - 60, 190.0)):
        for side in ((1, -1) if k % 3 else (-1, 1)):
            for o in (30, 38, 48, 62):
                p, n = frame([s], [side * float(o)])
                if free(Point(p[0]).buffer(1.2)) and not any(h.distance(Point(p[0])) < 9 for h in homes): boards.append((*p[0], math.atan2(n[0][0], n[0][1]), k, side)); break
            else: continue
            break
    mv = lambda L: r3([(t[0] - o_[0], t[1] - o_[1], *t[2:]) for t in L]); tm = lambda L: r3([(t[0] - o_[0], t[1] - o_[1]) for t in L]); gr = tri(bank, 20, .5) + fields['grass']
    W.update(buildings=builds, foot=[], lots=tm(tri(lots, 20)), fore=[], slots=r3(slots), far=r3(far), lamps=mv(lamps), mupi=mv(mupi), trees=mv(trees), palms=mv(palms), bush=mv(bush), ball=mv(ball), lawn=tm(lawn), paths=tm(paths), grass=tm(gr), soil=tm(fields['soil']), water=tm(tri(water, 10, .5)), infill=infill, boards=mv(boards), estate_walls=walls, places=places, iron=[r2(g - o_) for g in rails], brick=mid_zone in ('farm', 'cairo'),
        gantries=[[round(s - a, 1), p] for s, p in GANTRIES if a <= s < b], base=a)
    for k in ('stations', 'piers', 'fly', 'strips', 'kerbs', 'two', 'beams'): W.setdefault(k, [])
    clear_road_(W, i); json.dump(W, open(G + 'data/w/p%d.json' % i, 'w'), ensure_ascii=False, separators=(',', ':'))
    if len(sys.argv) > 1:
        from PIL import Image, ImageDraw
        q = RT[(RS >= a) & (RS <= b)]; x0, z0 = q.min(0) - 260; x1, z1 = q.max(0) + 260; Z = 2600 / max(x1 - x0, z1 - z0); im = Image.new('RGB', (int((x1 - x0) * Z), int((z1 - z0) * Z)), (206, 188, 150)); d = ImageDraw.Draw(im); f = lambda p, o=o_: [((x + o[0] - x0) * Z, (y + o[1] - z0) * Z) for x, y in [t[:2] for t in p]]
        for L, c in ((W['grass'], (120, 160, 70)), (W['soil'], (120, 90, 60)), (W['lawn'], (90, 170, 60)), (W['paths'], (220, 200, 170)), (W['lots'], (90, 90, 95)), (W['water'], (60, 110, 150))):
            for k in range(0, len(L), 3): d.polygon(f(L[k:k + 3]), c)
        for r in raw['roads']: d.line(f(r['p']), (170, 60, 60) if r['bridge'] else (70, 70, 74), max(1, int(2 * (r['half'] + r['sh']) * Z)))
        for h in infill: d.polygon(f(h['p']), {7: (165, 80, 55), 0: (200, 165, 120), 1: (230, 160, 110)}.get(h['look'][0], (235, 230, 220)), (60, 50, 40))
        for h in builds: d.polygon(f(h['p']), (90, 120, 190))
        for w in walls: d.line(f(w['p']), (255, 255, 255), 1)
        for L, c in ((trees, (20, 90, 20)), (palms, (0, 130, 70)), (lamps, (255, 255, 0)), (boards, (255, 0, 255))):
            for t in L: u, v = f([t], (0, 0))[0]; d.ellipse((u - 1.5, v - 1.5, u + 1.5, v + 1.5), c)
        for p in places: d.polygon(f(np.array(plot(p['s'] + a, p['off'], p['w'], p['d']).exterior.coords), (0, 0)), (230, 30, 30))
        im.save('%s/land%d.png' % (sys.argv[1], i))
    return i, told, {k: len(W[k]) for k in ('buildings', 'infill', 'trees', 'palms', 'bush', 'ball', 'lamps', 'far', 'grass', 'soil', 'water', 'places', 'boards', 'slots', 'estate_walls', 'iron')}, [[p['s'] + a, 1 if p['off'] > 0 else -1, p['name']] for p in places]
ONLY = [int(a[5:]) for a in sys.argv if a.startswith('only=')]; sys.argv = [a for a in sys.argv if not a.startswith('only=')]   # only=3: just that piece
if __name__ == '__main__':
    names = [[s, 1 if o > 0 else -1, n] for s, o, n in KNOWN]; old = json.load(open(G + 'data/places.json')); names += [[round(q['s'] + ROAD['a'], 1), 1 if q['off'] > 0 else -1, q['name']] for q in old['places'] + old['known']]
    with mp.get_context('fork').Pool(4) as pool:
        for i, told, n, nm in pool.imap_unordered(piece, [k for k in range(N) if k != FIRST and (not ONLY or k in ONLY)]): print(i, n); names += nm; [print('   ', t) for t in told]
    names.sort(); ONLY or json.dump(names, open(G + 'data/names.json', 'w'), ensure_ascii=False, separators=(',', ':')); print(len(names), 'names along the road')
