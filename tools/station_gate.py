"""Keeps the way through the three petrol stations (game/pit.gd) free: pavement edges, strips, lamps, posters and trees leave it. Run after export_land.py."""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from road_frame import G, ORG, EDGE, so
SITES = [(6875.0, -27.2, 110.0), (9340.5, -25.0, 110.0), (13440.0, -34.5, 130.0)]; BAY, HALF, START = 20.0, 4.6, -3.26
def inside(P, o, room):
    s, f = so(np.asarray(P, float)[:, :2] + o); bad = np.zeros(len(s), bool)
    for c, b, R in SITES:
        d = np.abs(s - c); u = np.clip((BAY + R - d) / R, 0, 1); p = START + (b - START) * (1 - np.cos(math.pi * u)) / 2
        left = np.where((p + HALF > -9.9) & (d < BAY + R), -7.3, p + HALF)
        bad |= (d < BAY + R) & (f < left + room) & (f > p - HALF - room)
    return bad
def fine(P):   # a point every metre, so that a cut lands where it should
    P = np.asarray(P, float); d = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]; n = max(2, int(d[-1]) + 1); q = np.linspace(0, d[-1], n); return np.c_[np.interp(q, d, P[:, 0]), np.interp(q, d, P[:, 1])]
def runs(bad):
    k = 0; n = len(bad)
    while k < n:
        if bad[k]: k += 1; continue
        j = k
        while j + 1 < n and not bad[j + 1]: j += 1
        if j - k > 1: yield k, j + 1
        k = j + 1
def main():
    for i in sorted({int(np.searchsorted(EDGE, c, 'right') - 1) for c, *_ in SITES}):
        f = G + 'data/w/p%d.json' % i; W = json.load(open(f)); o = np.array(ORG[i]); told = {}
        out = []
        for L in W['kerbs']:
            if not inside(L, o, 40).any(): out.append(L); continue
            P = fine(L); bad = inside(P, o, .75)
            if bad.any(): out += [P[a:b].round(2).tolist() for a, b in runs(bad)]; told['kerbs'] = told.get('kerbs', 0) + 1
            else: out.append(L)
        W['kerbs'] = out; out = []
        for q in W['strips']:
            A, B = np.array(q['a'], float), np.array(q['b'], float); bad = inside(A, o, .75) | inside(B, o, .75)
            if bad.any(): out += [{**q, 'a': q['a'][a:b], 'b': q['b'][a:b]} for a, b in runs(bad)]; told['strips'] = told.get('strips', 0) + 1
            else: out.append(q)
        W['strips'] = out
        for k, room in (('lamps', 1.2), ('mupi', 1.6), ('trees', 2.2), ('palms', 1.6), ('bush', 1.4), ('ball', 1.4), ('boards', 2.5)):
            if not W.get(k) or not isinstance(W[k][0], list): continue
            bad = inside([q[:2] for q in W[k]], o, room); told[k] = int(bad.sum())
            if W.get('cut') and k in W['cut']: W['cut'][k] = sorted({*W['cut'][k], *np.nonzero(bad)[0].tolist()})   # piece 2 counts its plants, so they are only marked
            else: W[k] = [q for q, b in zip(W[k], bad) if not b]
        if i == 3 and not any(q['kind'] == 'fuel' and abs(q['s'] + EDGE[i] - 13440) < 30 for q in W['places']):   # export_land finds no room for it between the forecourt lanes
            W['places'].append(dict(s=round(13440 - EDGE[i], 1), off=-40.0, kind='fuel', name='تشيل أوت', sign='CHILLOUT\nتشيل أوت', col='#1f2a36', ink='#f6b21b', alt='#e2571e', w=21, d=24, h=6)); told['station'] = 1
        json.dump(W, open(f, 'w'), ensure_ascii=False, separators=(',', ':')); print('piece', i, told)
if __name__ == '__main__': main()
