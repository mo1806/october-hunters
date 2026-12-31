# Kia Carens: the smooth outer surfaces its windows lie in, read from the scan. Args: folder written by tools/carens_glass.tscn (out). Writes data/carens_glass.json, which the same tool (in) builds the parts from
import sys, json, numpy as np
D = sys.argv[1] + '/'; r = lambda s, k, t, c: np.fromfile(D + f'{s}{k}.bin', t).reshape(-1, c)
S = [(r(s, 'v', '<f4', 3).astype(float), r(s, 'n', '<f4', 3).astype(float), r(s, 'i', '<i4', 3)) for s in range(3)]
def edge():   # the open edges of the paint
    v, n, i = S[1]; u, inv = np.unique(np.round(v / 2e-4).astype(np.int64), axis=0, return_inverse=True); t = inv.ravel()[i]; E = np.sort(np.vstack([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), 1); E = E[E[:, 0] != E[:, 1]]; q, c = np.unique(E, axis=0, return_counts=True); q = q[c == 1]; return (u[q[:, 0]] + u[q[:, 1]]) * 1e-4
B = edge(); C = np.vstack([v[i].mean(1) for v, n, i in (S[0], S[2])]); N = np.vstack([n[i].mean(1) for v, n, i in (S[0], S[2])])
def terms(da, db): return [(i, j) for i in range(da + 1) for j in range(db + 1) if i / da + j / db <= 1.35]
def fit(a, b, h, w, T, lo, hi):   # the points under the surface count less and less: it goes through the outermost layer
    M = np.stack([a ** i * b ** j for i, j in T], 1); k = np.ones(len(a), bool)
    for _ in range(40):
        W = np.sqrt(w * k); c = np.linalg.lstsq(M * W[:, None], h * W, rcond=None)[0]; e = h - M @ c; k = (e > -lo) & (e < hi)
    return c, e, k
out = {}
for name, sg in (('right', 1), ('left', -1)):
    x = C[:, 0] * sg; m = (x > .5) & (C[:, 1] > 1.06) & (C[:, 1] < 1.61) & (N[:, 0] * sg > .6) & (C[:, 2] > -.86) & (C[:, 2] < 1.72); z = C[m, 2]; pil = ((z > .05) & (z < .2)) | (z > .99) | (z < -.62)
    e = (B[:, 0] * sg > .5) & (B[:, 1] > 1.055) & (B[:, 1] < 1.612) & (B[:, 2] > -.85) & (B[:, 2] < 1.72) & ~((B[:, 2] < -.42) & (B[:, 2] > -.76) & (B[:, 1] < 1.3))
    y0 = C[m, 1]; low = (((z > -.42) & (z < .03)) | ((z > .22) & (z < .97))) & (y0 > 1.12) & (y0 < 1.52)   # the door windows lie 14 mm deeper: they tell the shape between the pillars
    y = np.r_[y0[pil], B[e, 1], y0[low]]; zz = np.r_[z[pil], B[e, 2], z[low]]; h = np.r_[x[m][pil], B[e, 0] * sg, x[m][low] + .014]; w = np.r_[np.ones(pil.sum()), np.full(e.sum(), 6.), np.full(low.sum(), .5)]; T = terms(3, 4); c, q, k = fit(y - 1.35, zz - .4, h, w, T, .007, .010)
    out[name] = {'t': T, 'c': c.tolist()}; print(name, k.mean(), 'rms mm', 1000 * np.sqrt((q[k] ** 2).mean()), 'paint edge mm', np.round(1000 * np.percentile(q[pil.sum():pil.sum() + e.sum()], [2, 25, 50, 75, 98]), 1))
for name, m, e in (('wind', (C[:, 2] < -.15) & (abs(C[:, 0]) < .8) & (N[:, 2] < -.2) & (C[:, 1] > 1.15), (B[:, 2] < -.15) & (B[:, 2] > -1.12) & (abs(B[:, 0]) < .79) & (B[:, 1] > 1.2) & (B[:, 1] < 1.612)),
                   ('rear', (C[:, 2] > 1.6) & (abs(C[:, 0]) < .70) & (N[:, 2] > .2) & (C[:, 1] > 1.19) & (C[:, 1] < 1.61), (B[:, 2] > 1.6) & (abs(B[:, 0]) < .70) & (B[:, 1] > 1.19) & (B[:, 1] < 1.61))):
    x = np.r_[C[m, 0], B[e, 0]]; y = np.r_[C[m, 1], B[e, 1]]; h = np.r_[C[m, 2], B[e, 2]]; T = terms(4, 3) if name == 'wind' else terms(3, 3); w = np.r_[np.ones(m.sum()), np.full(e.sum(), .5)]; k = np.ones(len(x), bool); M = np.stack([(x / .7) ** (2 * i) * (y - 1.4) ** j for i, j in T], 1)
    for cut in [.1, .06, .04, .03, .02, .015, .012, .010] + [.008] * 12: W = np.sqrt(w * k); c = np.linalg.lstsq(M * W[:, None], h * W, rcond=None)[0]; q = h - M @ c; k = abs(q) < cut
    out[name] = {'t': T, 'c': c.tolist()}; print(name, k.mean(), 1000 * np.sqrt((q[k] ** 2).mean()), 'paint edge mm', np.round(1000 * np.percentile(q[m.sum():], [2, 25, 50, 75, 98]), 1))
json.dump(out, open('data/carens_glass.json', 'w'))
