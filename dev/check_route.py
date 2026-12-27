"""The driven line must stay on the main asphalt and clear of every pier, lamp, sign and building."""
import json, math, shapely, shapely.ops, numpy as np
W = json.load(open('/Users/mohamedhany/Games/OctoberHunters/data/world.json')); L = shapely.LineString(W['route'])
road = shapely.union_all([shapely.LineString(r['p']).buffer(r['half']) for r in W['roads'] if r['k'] == 'trunk' and not r['bridge']]); s = np.arange(120, 5860, 2.0)
lane = [L.parallel_offset(o, 'right') if o > 0 else L.parallel_offset(-o, 'left') if o else L for o in (-5.4, -1.8, 1.8, 5.4)]
print('on asphalt:', [bool(road.buffer(.1).contains(shapely.ops.substring(l, 120, 5860))) for l in lane])
for n, r in (('piers', 1.0), ('lamps', .3), ('mupi', .7), ('fly', .9), ('trees', .3), ('palms', .4), ('boards', .7)): print(n, 'nearest edge to the outer lanes, m', round(min(min(l.distance(shapely.Point(p[:2])) for l in lane) for p in W[n]) - r, 2))
print('buildings', round(min(L.distance(shapely.Polygon(b['p'])) for b in W['buildings'] + W['infill']), 1))
print('length', round(L.length), 'smallest bend radius m', round(min(1 / max(abs(np.unwrap([math.atan2(*(np.array(L.interpolate(x + 5).coords[0]) - np.array(L.interpolate(x - 5).coords[0]))) , math.atan2(*(np.array(L.interpolate(x + 25).coords[0]) - np.array(L.interpolate(x + 15).coords[0])))]).ptp() if hasattr(np.ndarray, 'ptp') else np.ptp(np.unwrap([math.atan2(*(np.array(L.interpolate(x + 5).coords[0]) - np.array(L.interpolate(x - 5).coords[0]))), math.atan2(*(np.array(L.interpolate(x + 25).coords[0]) - np.array(L.interpolate(x + 15).coords[0])))]))) / 20, 1e-6) for x in range(30, 5890, 10))))
