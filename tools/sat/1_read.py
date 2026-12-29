"""Satellite data for the land beside the corridor -> tools/map/sat.npz. Needs rasterio, shapely, scipy and the folder with the downloads:
  google.csv  Google Open Buildings v3 (CC BY 4.0): rows of the S2 cell 145 near the road
  ms.gz       Microsoft Global ML Building Footprints (ODbL), quadkey 122121122
  height.npy  Google Open Buildings 2.5D Temporal, 2023 (CC BY 4.0): [-, height, presence] every 4 m
  wc.tif      ESA WorldCover 2021 (CC BY 4.0); B04 B08 B11: Sentinel-2 of 2026-12-13 (Copernicus)
  python tools/sat/1_read.py <folder>"""
import sys, os, json, math, gzip, csv, time; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import numpy as np, shapely, rasterio
from rasterio.warp import transform, reproject, Resampling
from rasterio.transform import from_origin
from scipy import ndimage as nd
from road_frame import G, so, RT, LA0, LO0
S = sys.argv[1] + '/'; K = 111320 * math.cos(math.radians(LA0)); REACH = 1560; T0 = time.time()
csv.field_size_limit(10 ** 9)
def game(c): return np.c_[(c[:, 0] - LO0) * K, -(c[:, 1] - LA0) * 110574]
near = shapely.LineString(RT).simplify(5).buffer(REACH); shapely.prepare(near)
def read(rows):   # polygons in game metres, only the ones near the road
    g = np.array(rows, object); xy = shapely.get_coordinates(g); g = shapely.set_coordinates(g, game(xy)); c = shapely.centroid(g); return g, shapely.contains(near, c)
R = [r for r in csv.reader(open(S + 'google.csv')) if r[0] != 'latitude']; gg, ok = read(shapely.from_wkt([r[4] for r in R])); conf = np.array([float(r[3]) for r in R]); gg, conf = gg[ok], conf[ok]
M = [json.loads(l)['geometry'] for l in gzip.open(S + 'ms.gz', 'rt')]; mm, ok = read([shapely.polygons(q['coordinates'][0]) for q in M if q['type'] == 'Polygon']); mm = mm[ok]
print('google', len(gg), 'microsoft', len(mm), round(time.time() - T0))
tree = shapely.STRtree(gg); hit = np.unique(tree.query(mm, 'intersects')[0]); new = np.delete(np.arange(len(mm)), hit); print('only in microsoft', len(new))
al = np.r_[gg, mm[new]]; cf = np.r_[conf, np.full(len(new), .7)]; src = np.r_[np.zeros(len(gg)), np.ones(len(new))]
area = shapely.area(al); al, cf, src = al[area > 25], cf[area > 25], src[area > 25]
# height: the higher part of the 4 m cells on the building
H = np.load(S + 'height.npy').astype('f4'); c = shapely.get_coordinates(shapely.centroid(al)); u, v = map(np.array, transform('EPSG:4326', 'EPSG:32636', LO0 + c[:, 0] / K, LA0 - c[:, 1] / 110574))
top = nd.maximum_filter(H[1], 3); j = np.clip(((u - 300700) / 4).astype(int), 0, H.shape[2] - 1); i = np.clip(((3330010 - v) / 4).astype(int), 0, H.shape[1] - 1); hh = top[i, j]; pres = nd.maximum_filter(H[2], 3)[i, j]
# land, one byte every 10 m in the game's own frame
x0, z0 = RT.min(0) - REACH; x1, z1 = RT.max(0) + REACH; W_, H_ = int((x1 - x0) / 10), int((z1 - z0) / 10)
dst = from_origin(LO0 + x0 / K, LA0 - z0 / 110574, 10 / K, 10 / 110574)
def ras(f, how):
    with rasterio.open(S + f) as d: o = np.zeros((H_, W_), 'f4'); reproject(d.read(1).astype('f4'), o, src_transform=d.transform, src_crs=d.crs, dst_transform=dst, dst_crs='EPSG:4326', resampling=how); return o
wc = ras('wc.tif', Resampling.nearest); r, n, s = [ras(f + '.tif', Resampling.bilinear) for f in ('B04', 'B08', 'B11')]
off = 0; ndvi = (n - r) / np.maximum(n + r - 2 * off, 1); print('reflectance', np.percentile(r, (1, 50, 99)), np.percentile(n, (1, 50, 99)))
b = shapely.bounds(al); box = shapely.minimum_rotated_rectangle(al); q = shapely.get_coordinates(box)
assert len(q) == 5 * len(al); q = q.reshape(-1, 5, 2)[:, :4]
big = np.nonzero(shapely.area(al) > 700)[0]; bg = shapely.simplify(al[big], 1.2); bc, bi = shapely.get_coordinates(shapely.get_exterior_ring(bg), return_index=True)   # real outlines of the big ones
np.savez_compressed(G + 'tools/map/sat.npz', q=q.astype('f4'), area=shapely.area(al).astype('f4'), conf=cf.astype('f2'), src=src.astype('u1'), h=hh.astype('f2'), pres=pres.astype('f2'), wc=wc.astype('u1'), ndvi=np.clip(ndvi * 200, -100, 127).astype('i1'), red=np.clip(r / 40, 0, 255).astype('u1'), org=np.array([x0, z0]), big=big.astype('i4'), bc=bc.astype('f4'), bi=bi.astype('i4'))
sv, o = so(q.mean(1)); print('kept', len(al), 'within 430 m', (np.abs(o) < 430).sum())
for a in range(0, 30000, 3000):
    m = (sv >= a) & (sv < a + 3000); k = m & (np.abs(o) < 430); print(a, 'near', k.sum(), 'far', (m & ~k).sum(), 'height median %.1f p90 %.1f' % tuple(np.percentile(hh[k], (50, 90))), 'ms', int(src[k].sum()), 'area', round(float(np.median(shapely.area(al)[k]))))
print(round(time.time() - T0), 's', os.path.getsize(G + 'tools/map/sat.npz') // 1000, 'KB')
