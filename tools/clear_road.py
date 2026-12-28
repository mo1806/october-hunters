"""Keeps the race road and the road against it free: joining bridges stop at the parapet, monorail columns that would stand on the asphalt become
portals with a leg on each side."""
import numpy as np, shapely
from shapely.geometry import LineString, Point, Polygon
from road_frame import ROAD, ORG, RT, RS, UP, so, frame
LANE = shapely.LineString(RT); _op = ROAD['streams'][0]; OP = np.array(_op['p'], float); OH = np.array(_op['h'], float) if _op['h'] else np.zeros(len(OP)); BACK = shapely.LineString(OP); ODS = np.r_[0, np.cumsum(np.hypot(*np.diff(OP, axis=0).T))]
TREE = shapely.STRtree(shapely.linestrings(np.stack([OP[:-1], OP[1:]], 1)))
def other(p):   # distance to the other carriageway and its height there
    j, d = TREE.query_nearest(shapely.points(p), return_distance=True, all_matches=False); return d, OH[j[1]]
def clear(W, i):
    o = np.array(ORG[i]); roads = []; cut = 0
    for r in W['roads']:
        if not r['bridge'] or r['k'] in ('trunk', 'motorway') and r['name'] or len(r['p']) < 2: roads.append(r); continue
        p = np.array(r['p'], float) + o; h = np.array(r['h'], float); d = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]; n = max(2, int(d[-1] / 1.5)); q = np.linspace(0, d[-1], n); P = np.c_[np.interp(q, d, p[:, 0]), np.interp(q, d, p[:, 1])]; H = np.interp(q, d, h)
        s, f = so(P); od, oh = other(P); e = r['half'] + r['sh'] + .3 + 7.9
        bad = (np.abs(f) < e) & (np.abs(H - np.interp(s, RS, UP)) < 4.6) | (od < e) & (np.abs(H - oh) < 4.6)
        if not bad.any(): roads.append(r); continue
        cut += 1; k = 0
        while k < n:
            if bad[k]: k += 1; continue
            j = k
            while j + 1 < n and not bad[j + 1]: j += 1
            if j - k > 5: roads.append({**r, 'p': (P[k:j + 1:2] - o).round(2).tolist(), 'h': H[k:j + 1:2].round(2).tolist()})
            k = j + 1
    W['roads'] = roads; keep = []; W['portals'] = []
    for q in W['piers']:
        p = np.array(q[:2]) + o; (s,), (f,) = so([p]); (d,), _ = other([p])
        if abs(f) > 8.95 and d > 8.95: keep.append(q); continue
        t = frame([s], [0])[0][0]; n = frame([s], [1])[0][0] - t; legs = []
        for side in (1, -1):   # from the race road outwards until the leg stands beside both roads
            for x in np.arange(9.4, 40, .4):
                if other([p + n * (side * x - f)])[0][0] > 9.3: legs.append(side * x); break
        a, b = [t + n * x - o for x in legs]; W['portals'].append([*a.round(2).tolist(), *b.round(2).tolist(), q[4]])
    W['piers'] = keep; fly = []
    for q in W['fly']:   # columns of bridges stay under the deck they carry
        p = np.array(q[:2]) + o; (s,), (f,) = so([p]); (d,), (oh,) = other([p]); y = np.interp(s, RS, UP)
        if abs(f) < 9.0 and (q[3] > y + .3 or y < .5) or d < 9.0 and (q[3] > oh + .3 or oh < .5): continue
        fly.append(q)
    for k in ('lamps', 'boards', 'mupi'):
        if W.get(k) and k != 'mupi': W[k] = [q for q in W[k] if abs(so([np.array(q[:2]) + o])[1][0]) > 8.45]
    if W['fly'] != fly or cut or W['portals']: print('piece %d: %d joining roads cut, %d portals, %d columns out' % (i, cut, len(W['portals']), len(W['fly']) - len(fly)))
    W['fly'] = fly; return W
