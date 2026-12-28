"""data/w/p2.json: the first stretch (tools/map/world_first.json) without the parts its neighbours draw now. Lists that places.json counts through keep
their order; what goes is listed in `cut`."""
import json, numpy as np, os
from road_frame import G, ROAD, so
from clear_road import clear
A, B = ROAD['a'], ROAD['b']; W = json.load(open(G + 'tools/map/world_first.json')); R = json.load(open(G + 'tools/map/raw2.json'))
def inside(p):
    s = so(np.asarray(p, float)[:, :2])[0]; return (s > A + .5) & (s < B - .5)
was = {k: len(v) for k, v in W.items() if isinstance(v, list)}
for k in ('roads', 'kerbs', 'strips', 'two', 'beams', 'piers', 'stations', 'fly', 'route', 'up'): W[k] = R[k]
for k in ('far', 'lamps', 'boards'): W[k] = [q for q, i in zip(W[k], inside(W[k])) if i]
for k in ('lots', 'fore', 'lawn', 'paths', 'grass'):
    t = np.array(W[k]).reshape(-1, 3, 2); W[k] = t[inside(t.mean(1))].reshape(-1, 2).round(2).tolist()
W['buildings'] = [b for b in W['buildings'] if inside([np.mean(b['p'], 0)])[0]]
W['cut'] = {k: np.nonzero(~inside([np.mean(q['p'], 0) for q in W[k]] if k == 'infill' else W[k]))[0].tolist() for k in ('trees', 'palms', 'ball', 'bush', 'slots', 'mupi', 'infill')}
W['base'] = A; W['gantries'] = []; W['brick'] = False
clear(W, ROAD['first']); json.dump(W, open(G + 'data/w/p2.json', 'w'), separators=(',', ':'), ensure_ascii=False)
for k in was: print(k, was[k], '->', len(W[k]) - len(W['cut'].get(k, [])), end='   ')
