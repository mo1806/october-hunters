"""Does the monorail (beams and the stations as they are drawn, 107 x 24 m) touch the raised road? Prints every place where it does."""
import json, sys, numpy as np, shapely
from shapely.geometry import LineString, Polygon
G = __file__.rsplit('/', 2)[0] + '/'; d = json.load(open(G + 'data/road.json')); rt = np.array(d['rt']); up = np.array(d['up']); s = np.r_[0, np.cumsum(np.hypot(*np.diff(rt, axis=0).T))]
st = d['streams'][0]; O = np.array(st['p']); oh = np.array(st['h'] or [0.] * len(O)); bad = 0
DECK = [('race', LineString(rt), rt, up), ('other', LineString(O), O, oh)]; near = lambda P, q: int(((P - q) ** 2).sum(1).argmin())
for i in range(len(d['org'])):
    for q in json.load(open(G + 'data/w/p%d.json' % i)).get('stations', []):
        p = np.array(q['p']) + np.array(d['org'][i]); p = p[:-1] if np.allclose(p[0], p[-1]) else p; c = p.mean(0); e = np.roll(p, -1, 0) - p; ax = e[np.hypot(*e.T).argmax()]; ax = ax / np.hypot(*ax); n = np.array([-ax[1], ax[0]])
        B = Polygon([c + ax * x * 53.5 + n * z * 11.6 for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]); low = 7.0 + q.get('h', 0)
        for name, L, P, h in DECK:
            gap = B.distance(L) - 8.6; clear = low - h[near(P, c)]; ok = gap > .5 or clear > 5.0; bad += not ok
            print('station s%.0f %s: %s road %.1f m to the side, %.1f m above it%s' % (s[near(rt, c)], q['ar'], name, gap, clear, '' if ok else '   <-- INSIDE'))
for b in d['two']:
    b = np.array(b); xz = b[:, [0, 1]] if np.ptp(b[:, 2]) < 40 else b[:, [0, 2]]; y = b[:, 2] if np.ptp(b[:, 2]) < 40 else b[:, 1]
    for name, L, P, h in DECK:
        hit = np.nonzero(shapely.distance(L, shapely.points(xz)) < 9.2)[0]
        if not len(hit): continue
        for g in np.split(hit, np.nonzero(np.diff(hit) > 8)[0] + 1):
            clear = np.array([y[k] - h[near(P, xz[k])] for k in g]); sk = [s[near(rt, xz[k])] for k in g]; ok = clear.min() > 5; bad += not ok; print('beam over %s s%.0f-%.0f: %.1f m clear%s' % (name, min(sk), max(sk), clear.min(), '' if ok else '   <-- INSIDE'))
print('RAIL', bad, 'clashes'); sys.exit(bad > 0)
