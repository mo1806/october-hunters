"""Shared by the land and place bakers: the finished race lane and how to measure along it."""
import json, math, os, glob, numpy as np, shapely
G = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/'; LA0, LO0 = 30.02, 31.00
def xz(p): return ((p['lon'] - LO0) * 111320 * math.cos(math.radians(LA0)), -(p['lat'] - LA0) * 110574)
ROAD = json.load(open(G + 'data/road.json')); RT = np.array(ROAD['rt']); UP = np.array(ROAD['up']); RS = np.r_[0, np.cumsum(np.hypot(*np.diff(RT, axis=0).T))]; EDGE = ROAD['edge']; ORG = ROAD['org']; N = len(ORG); FIRST = ROAD['first']; TOTAL = RS[-1]
T = np.gradient(RT, axis=0); T /= np.hypot(*T.T)[:, None]; RN = np.c_[T[:, 1], -T[:, 0]]; SEG = shapely.STRtree(shapely.linestrings(np.stack([RT[:-1], RT[1:]], 1)))
def so(p):   # metres along, metres to the left
    p = np.atleast_2d(np.asarray(p, float))[:, :2]; pi, si = SEG.query_nearest(shapely.points(p), all_matches=False); k = np.empty(len(p), int); k[pi] = si
    d = RT[k + 1] - RT[k]; L = np.hypot(*d.T); v = p - RT[k]; t = np.clip((v * d).sum(1) / L ** 2, 0, 1); side = np.sign(v[:, 0] * d[:, 1] - v[:, 1] * d[:, 0]); return RS[k] + t * L, np.hypot(*(v - d * t[:, None]).T) * side
def frame(sv, off):
    sv = np.atleast_1d(np.asarray(sv, float)); q = np.c_[np.interp(sv, RS, RT[:, 0]), np.interp(sv, RS, RT[:, 1])]; n = np.c_[np.interp(sv, RS, RN[:, 0]), np.interp(sv, RS, RN[:, 1])]; n /= np.hypot(*n.T)[:, None]; return q + n * np.asarray(off, float).reshape(-1, 1), n
def osm():
    E = {}
    for f in sorted(glob.glob(G + 'tools/map/osm?.json')):
        for e in json.load(open(f))['elements']: E[(e['type'], e['id'])] = e
    return E
