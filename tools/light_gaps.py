"""Street lamps where the first stretch (piece 2) had none beside the race road, so that no part of it is black at night. Run after trim_first.py and
before station_gate.py. The silver lamps of visual/avenue.gd (7065 to 7355 m) shine by themselves."""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, shapely
from shapely.geometry import LineString, Point
from road_frame import G, ORG, EDGE, so, frame
from station_gate import inside
f = G + 'data/w/p2.json'; W = json.load(open(f)); o = np.array(ORG[2]); a, b = EDGE[2], EDGE[3]
s, n = so(np.array([q[:2] for q in W['lamps']]) + o); have = sorted([float(x) for x, y in zip(s, n) if abs(y) < 14] + [a - 17, b + 17] + list(np.arange(7065, 7356, 29)))
roads = shapely.union_all([LineString(np.array(r['p'], float)[:, :2] + o).buffer(r['half'] + r['sh'] + .5) for r in W['roads'] if len(r['p']) > 1 and not (r['k'] in ('trunk', 'motorway') and r['name'])])
posts = shapely.union_all([Point(q[0] + o[0], q[1] + o[1]).buffer(2.2) for k in ('piers', 'fly', 'mupi', 'boards') for q in W[k]]); new = 0; none = []
for g0, g1 in zip(have, have[1:]):
    k = round((g1 - g0) / 34)
    for j in range(1, k):
        c = g0 + (g1 - g0) * j / k
        for ds in (0, 4, -4, 8, -8, 12, -12):
            for off in (-8.8, 8.8):
                P_, N_ = frame([c + ds], [off]); p, m = P_[0], N_[0]; P = Point(p)
                if roads.intersects(P) or posts.intersects(P) or inside([p - o], o, 1.2)[0]: continue
                W['lamps'].append([*(p - o).round(2).tolist(), round(math.atan2(m[1], -m[0]), 2), 2.0]); new += 1; break
            else: continue
            break
        else: none.append(round(c))
json.dump(W, open(f, 'w'), ensure_ascii=False, separators=(',', ':')); print('lamps added', new, 'no room at', none)
