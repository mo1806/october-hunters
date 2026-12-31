"""The inside of the window frames of every car, from the flat maps of dev/outline.gd: both sides with a rounded opening for
every window, the roof lining between them, rubber around the glass. Writes user://outline/trim.json for dev/trim_pack.gd."""
import json, sys, os
import numpy as np
from PIL import Image, ImageDraw
O = os.path.expanduser("~/Library/Application Support/Godot/app_userdata/October Hunters/outline/"); PX = .005; W, H = 800, 280
CARS = json.load(open(O + "cars.json"))
# side glass in one piece in the model: where the real car has its pillars, [front edge, back edge] at the bottom and at the top, metres behind the hip point
SPLIT = {"cerato": [[.26, .35, .18, .27], [.98, 1.02, .90, .94]]}
NO_BACK = {'x5m'}
WING = {'lacetti'}   # its wing stands in front of the back window and cuts it in two
lin = lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
def load(i, k): a = np.asarray(Image.open(O + f"{i}_{k}.png").convert("RGB")).astype(float) / 255; return a[..., 0] > .5, lin(a[..., 1]), a.max(2) > .1
def parts(m):
    lab = np.zeros(m.shape, int); n = 0; out = []
    for y0, x0 in zip(*np.nonzero(m)):
        if lab[y0, x0]: continue
        n += 1; st = [(y0, x0)]; lab[y0, x0] = n; c = []
        while st:
            y, x = st.pop(); c.append((y, x))
            for a, b in ((y+1, x), (y-1, x), (y, x+1), (y, x-1)):
                if 0 <= a < m.shape[0] and 0 <= b < m.shape[1] and m[a, b] and not lab[a, b]: lab[a, b] = n; st.append((a, b))
        out.append(np.array(c))
    return out
def hull(p):
    p = sorted(set(map(tuple, p))); cr = lambda o, a, b: (a[0]-o[0])*(b[1]-o[1])-(a[1]-o[1])*(b[0]-o[0])
    def half(q):
        r = []
        for a in q:
            while len(r) > 1 and cr(r[-2], r[-1], a) <= 1e-9: r.pop()
            r.append(a)
        return r[:-1]
    return np.array(half(p) + half(p[::-1]))          # counter clockwise
def thin(h, tol=.004):   # fewer corners, same shape
    h = list(map(np.array, h)); i = 0
    while len(h) > 4 and i < len(h):
        a, b, c = h[i-1], h[i], h[(i+1) % len(h)]; d = c - a; e = abs(d[0]*(b-a)[1]-d[1]*(b-a)[0]) / (np.hypot(*d) + 1e-9)
        if e < tol: h.pop(i); i = 0
        else: i += 1
    return np.array(h)
def clip(h, n, d):       # keeps n.p <= d
    o = []
    for i in range(len(h)):
        a, b = h[i], h[(i+1) % len(h)]; fa, fb = a @ n - d, b @ n - d
        if fa <= 0: o.append(a)
        if fa * fb < 0: o.append(a + (b - a) * fa / (fa - fb))
    return np.array(o)
def inset(h, r):
    o = h.copy()
    for i in range(len(h)):
        a, b = h[i], h[(i+1) % len(h)]; d = b - a; L = np.hypot(*d)
        if L < 1e-6: continue
        n = np.array([d[1], -d[0]]) / L; o = clip(o, n, a @ n - r)
        if len(o) < 3: return None
    return o
def dist(P, h):          # outside a convex shape: distance; inside: negative
    best = np.full(P.shape[:-1], 1e9); ins = np.full(P.shape[:-1], -1e9)
    for i in range(len(h)):
        a, b = h[i], h[(i+1) % len(h)]; d = b - a; L = np.hypot(*d)
        if L < 1e-7: continue
        t = np.clip(((P - a) @ d) / L**2, 0, 1); best = np.minimum(best, np.linalg.norm(P - a - t[..., None] * d, axis=-1)); n = np.array([d[1], -d[0]]) / L; ins = np.maximum(ins, (P - a) @ n)
    return np.where(ins < 0, ins, best)
def screen(i, k, S):     # windscreen or back window: for heights y the half width and z of its edge, and the top edge
    g, d, seen = load(i, k)
    if k == 'back' and i in NO_BACK:   # the model has no glass there: the hole is the window, its depth is that of the frame
        m = (g | ~seen) & (np.arange(H)[:, None] > 60); m[:, : W//2 - 130] = m[:, W//2 + 130:] = False; g = max(parts(m), key=len); q = np.zeros((H, W), bool); q[g[:, 0], g[:, 1]] = True; g = q; ys, xs_ = np.nonzero(g); b = seen & ~g; fy, fx = np.nonzero(b & (np.abs(np.arange(W)[None] - W/2) < 150) & (np.arange(H)[:, None] > 88) & (np.arange(H)[:, None] < 152)); k_ = np.linalg.lstsq(np.stack([np.ones_like(fy), fy, (fx - W/2.) ** 2], -1), d[fy, fx], rcond=None)[0]; d = d.copy(); d[ys, xs_] = k_[0] + k_[1] * ys + k_[2] * (xs_ - W/2.) ** 2
    ps = parts(g & (np.arange(H)[:, None] < (150 if k == 'front' else 175)))
    if k == 'back' and i in WING: ps = [np.concatenate([q for q in ps if len(q) > 300 and np.abs(q[:, 1] - W/2).max() < 135])]
    c = max(ps, key=lambda c: len(c) * (np.ptp(c[:, 0]) > 30)); X = (c[:, 1] - W/2 + .5) * PX * (-1 if k == "front" else 1); Y = S[1] + .6 - (c[:, 0] - H/2 + .5) * PX
    z = (S[2] - 4 + 2.4 + 2.0 * d[c[:, 0], c[:, 1]]) if k == "front" else (S[2] + 5 - 1.5 - 4 * d[c[:, 0], c[:, 1]])
    X = abs(X); ok = np.abs(z - np.median(z)) < .8; X, Y, z = X[ok], Y[ok], z[ok]; A = lambda x, y: np.stack([np.ones_like(x), x**2, x**4, y, y*y, y*x*x], -1); co = np.linalg.lstsq(A(X, Y), z, rcond=None)[0]
    h = hull(np.concatenate([np.stack([X, Y], -1), np.stack([-X, Y], -1)])); lo, hi = h[:, 1].min(), h[:, 1].max()
    def half(y):
        xs = [0]
        for a, b in zip(h, np.roll(h, -1, 0)):
            if (a[1]-y) * (b[1]-y) <= 0 and abs(a[1]-b[1]) > 1e-6: xs.append(a[0] + (b[0]-a[0]) * (y-a[1]) / (b[1]-a[1]))
        return max(xs)
    # the upper corner: where the outline turns from side to top
    ys = np.linspace(lo, hi - .002, 60); hw = np.array([half(y) for y in ys]); j = np.argmax(hw / hw.max() * .55 + (ys - lo) / (hi - lo)); top = lambda x: max([a[1] + (b[1]-a[1]) * (x-a[0]) / (b[0]-a[0]) for a, b in zip(h, np.roll(h, -1, 0)) if (a[0]-x)*(b[0]-x) <= 0 and abs(a[0]-b[0]) > 1e-6] or [hi])
    return dict(lo=lo, hi=hi, cy=ys[j], cx=hw[j], half=half, z=lambda x, y: float(A(np.array([abs(x)]), np.array([y]))[0] @ co), top=top, h=h)
def one(i):
    c = CARS[i]; S = c["S"]; g, d, any_ = load(i, "side"); Z = lambda px: S[2] + .4 - (px - W/2 + .5) * -PX; f = screen(i, "front", S); r = screen(i, "back", S)
    side = g & (d < .47); wins = []; px = []
    for q in parts(side):
        if len(q) * PX * PX < .012: continue
        y = S[1] + .6 - (q[:, 0] - H/2 + .5) * PX; z = Z(q[:, 1])
        if y.mean() < S[1] + .42 or y.min() < S[1] + .12 or z.mean() > S[2] + 2.4: continue
        if z.mean() > S[2] + 1.2 and y.max() < f['cy'] - .12: continue   # tail lamps
        if z.mean() < f['z'](f['half'](min(max(y.mean(), f['lo'] + .03), f['cy'])), y.mean()) + .10 or z.mean() > r['z'](r['half'](min(max(y.mean(), r['lo'] + .03), r['cy'])), y.mean()) - .04 or np.ptp(y) < .10: continue   # lamps, edges of the other glass
        wins.append(np.stack([z, y], -1)); px.append(q)
    if i in SPLIT:
        big = thin(hull(max(wins, key=len))); wins = []; lo, hi = big[:, 1].min(), big[:, 1].max(); rest = big
        for a in SPLIT[i]:   # cut along slanted lines
            for s, (zb, zt) in ((1, (a[0], a[2])), (-1, (a[1], a[3]))):
                p, q = np.array([S[2] + zb, lo]), np.array([S[2] + zt, hi]); t = q - p; n = np.array([t[1], -t[0]]) / np.hypot(*t) * s; w = clip(rest, n, p @ n)
                if s == 1: wins.append(w)
                else: rest = w
        wins.append(rest)
    else: wins = [thin(hull(w)) for w in wins]
    wins = sorted([w for w in wins if len(w) > 2], key=lambda w: w[:, 0].mean()); q = np.concatenate(px); y = S[1] + .6 - (q[:, 0] - H/2 + .5) * PX; z = Z(q[:, 1]); x = 2.0 - (c["side_near"] + (2.0 - c["side_near"]) * d[q[:, 0], q[:, 1]])
    B = lambda z, y: np.stack([np.ones_like(z), y, y*y, z, z*z], -1); y0, z0 = y.mean(), z.mean(); co = np.linalg.lstsq(B(z - z0, y - y0), x, rcond=None)[0]; res = np.abs(B(z - z0, y - y0) @ co - x); co = np.linalg.lstsq(B(z - z0, y - y0)[res < .03], x[res < .03], rcond=None)[0]; xs = lambda z, y: B(z - z0, y - y0) @ co
    # the frame of the side: from the edge of the windscreen to the edge of the back window
    bot = min(w[:, 1].min() for w in wins) - .16; NC, NR = 150, 26; zf = lambda y: f["z"](f["half"](min(max(y, f["lo"] + .03), f["cy"])), min(max(y, f["lo"] + .03), f["cy"])); zr = lambda y: r["z"](r["half"](min(max(y, r["lo"] + .03), r["cy"])), min(max(y, r["lo"] + .03), r["cy"]))
    tops = [(zf(f["cy"]), f["cy"])] + [(a[0], a[1] + .030) for w in wins for a in w] + [(zr(r["cy"]), r["cy"])]; up = hull(np.array(tops)); lo_i = up[:, 0].argmin(); hi_i = up[:, 0].argmax(); ring = np.roll(up, -hi_i, 0); ring = ring[: (np.where((ring == up[lo_i]).all(1))[0][0]) + 1][::-1]; ytop = lambda z: np.interp(z, ring[:, 0], ring[:, 1])
    V = np.zeros((NC + 1, NR + 1, 3)); s = np.linspace(0, 1, NC + 1); t = np.linspace(0, 1, NR + 1); t = t ** .9
    for a in range(NC + 1):
        zz = zf(f["cy"]) + (zr(r["cy"]) - zf(f["cy"])) * s[a]; yt = ytop(zz)
        for b in range(NR + 1):
            yy = bot + (yt - bot) * t[b]; yx = max(yy, bot + .08); za, zb = zf(yy), zr(yy); z_ = za + (zb - za) * s[a]; x_ = float(xs(np.array([z_]), np.array([yx]))[0]) - .032
            ka = 1 - np.clip((z_ - za) / .13, 0, 1); kb = 1 - np.clip((zb - z_) / .16, 0, 1); ka = ka*ka*(3-2*ka); kb = kb*kb*(3-2*kb); yc = min(max(yy, f["lo"] + .03), f["cy"]); yd = min(max(yy, r["lo"] + .03), r["cy"])
            x_ += (min(x_, f["half"](yc) + .004) - x_) * ka; x_ += (min(x_, r["half"](yd) + .004) - x_) * kb; V[a, b] = (x_, yy, z_)
    for a in range(NC + 1):   # the lining has a third of the points: meet it exactly
        k = a % 3
        if k: V[a, NR] = V[a - k, NR] + (V[a - k + 3, NR] - V[a - k, NR]) * k / 3
    P = V[..., [2, 1]]; F = np.full(P.shape[:2], 1.); holes = []
    for w in wins:
        rr = .034 if i != 'jacs3' or np.ptp(w[:, 0]) > .45 else .012; h = None   # its little corner window: narrow frame
        while h is None and rr > .004: h = inset(w, .010 + rr); rr -= .006
        if h is None: continue
        rr += .006; F = np.minimum(F, dist(P, h) - rr); holes.append(h)
    vs, ix, rim = [], [], []; key = {}
    def add(k, p):
        if k not in key: key[k] = len(vs); vs.append(p)
        return key[k]
    def tri(T):
        ins = [F[a] > 0 for a in T]
        if not any(ins): return
        o = []; cut = []
        for a, b in zip(T, T[1:] + T[:1]):
            if F[a] > 0: o.append(add(a, V[a]))
            if (F[a] > 0) != (F[b] > 0):
                u, v = sorted((a, b)); k = F[u] / (F[u] - F[v]); m = add((u, v), V[u] + (V[v] - V[u]) * k); o.append(m); cut.append(m)
        for j in range(1, len(o) - 1): ix.extend((o[0], o[j], o[j+1]))
        if len(cut) == 2: rim.append(cut if F[T[0]] > 0 or True else cut[::-1])
    for a in range(NC):
        for b in range(NR): p, q_, u, v = (a, b), (a+1, b), (a+1, b+1), (a, b+1); tri([p, q_, u]); tri([p, u, v])
    # the lining hangs between the upper edges of the two sides
    g3, d3, any3 = load(i, "top"); roof = lambda z: S[1] + 2.0 - (.5 + 1.2 * np.median(d3[H//2 + 0 - 0, :][0:1])) if False else None
    col = d3[:, W//2 - 6: W//2 + 6]; good = any3[:, W//2 - 6: W//2 + 6]; zs = S[2] + .4 + (np.arange(H) - H/2 + .5) * PX * 2.5; ry = np.array([S[1] + 2.0 - .5 - 1.2 * np.median(col[k][good[k]]) if good[k].any() else np.nan for k in range(H)])
    lv = []; NU = 16; NL = NC // 3
    for a in range(NL + 1):
        e = V[a * 3, NR]; s_ = a / NL
        for k in range(NU + 1):
            u = -1 + 2 * k / NU; x_ = u * e[0]; ka = np.clip(1 - s_ / .22, 0, 1) ** 2; kb = np.clip(1 - (1 - s_) / .22, 0, 1) ** 2; zc = e[2] + ka * (f["z"](x_, f["top"](x_)) - f["z"](e[0], f["cy"])) + kb * (r["z"](x_, r["top"](x_)) - r["z"](e[0], r["cy"]))
            zc += (ka - kb) * .03 if i == "carens" else 0
            h_ = np.nanmin(np.interp([zc - .04, zc, zc + .04], zs[~np.isnan(ry)], ry[~np.isnan(ry)])) - .028; h_ = max(h_, e[1] + .004); ends = max(ka, kb); edge = f["top"](x_) if ka > kb else r["top"](x_); mid = h_ + (max(e[1], edge) - .001 - h_) * ends ** .5 if ends > 0 else h_
            lv.append((x_, e[1] + (mid - e[1]) * (1 - abs(u) ** 2.6), zc))
    lx = [q for a in range(NL) for k in range(NU) for q in (a*(NU+1)+k, a*(NU+1)+k+1, (a+1)*(NU+1)+k, a*(NU+1)+k+1, (a+1)*(NU+1)+k+1, (a+1)*(NU+1)+k)]
    # black print around windscreen and back window
    band = []
    for q, off in ((f, .012 if i != 'carens' else .026), (r, -.012 if i != 'carens' else -.026)):
        h = thin(q["h"], .003); n = inset(h, .028); m = [h[k] + (h[(k+1) % len(h)] - h[k]) * j / 6 for k in range(len(h)) for j in range(6)]
        for p in m:
            if q is f and p[1] < f['lo'] + .045: continue   # the dashboard ends there
            e = [n[k] + np.clip((p - n[k]) @ (n[(k+1) % len(n)] - n[k]) / (np.sum((n[(k+1) % len(n)] - n[k])**2) + 1e-9), 0, 1) * (n[(k+1) % len(n)] - n[k]) for k in range(len(n))]; e = min(e, key=lambda b: np.hypot(*(b - p))); o = p + (p - e) * .5
            band.append([[float(o[0]), float(o[1]), q["z"](o[0], o[1]) + off], [float(e[0]), float(e[1]), q["z"](e[0], e[1]) + off]])
        band.append(None)
    pane = []
    if i in NO_BACK: h = thin(r['h'], .003); mid = h.mean(0); pts = [[float(a), float(b), r['z'](a, b)] for q in (1., .5) for a, b in mid + (h - mid) * q] + [[float(mid[0]), float(mid[1]), r['z'](*mid)]]; m_ = len(h); pane = [pts, [w for a in range(m_) for w in (a, (a+1) % m_, m_ + a, (a+1) % m_, m_ + (a+1) % m_, m_ + a, m_ + a, m_ + (a+1) % m_, 2 * m_)]]
    ya, yb = f['lo'] + .03, f['cy']; sa = (zf(yb) - zf(ya)) / (yb - ya); ym = (ya + yb) / 2; bow = max(0., zf(ym) - f['z'](0, ym)); yc_, yd_ = r['lo'] + .03, r['cy']; sb = (zr(yd_) - zr(yc_)) / (yd_ - yc_)
    y1, y2 = bot + .12, f['cy'] - .02; zm = np.array([S[2] + .2]); x1, x2 = float(xs(zm, np.array([y1]))[0]), float(xs(zm, np.array([y2]))[0]); w_ = (x2 - x1) / (y2 - y1)
    hol = [zf(ya) - sa * ya, sa, bow, 1 / max(f['half'](ym), .3) ** 2, zr(yc_) - sb * yc_ + .0, sb, x1 - w_ * y1, w_, bot + .02, x1 - .040]
    base = [[float(x), f['lo'] + .012, f['z'](x, f['lo'] + .012)] for x in np.linspace(-1.06, 1.06, 17) * f['half'](f['lo'] + .03)]
    im = Image.fromarray((np.stack([g * 255, np.zeros_like(d), any_ * 90], -1)).astype("uint8")); dr = ImageDraw.Draw(im); tp = lambda p: ((p[0] - S[2] - .4) / PX + W/2, (S[1] + .6 - p[1]) / PX + H/2)
    for h in holes: dr.polygon([tp(p) for p in h], outline=(0, 255, 0))
    for row in (0, NR): dr.line([tp(p) for p in P[:, row]], fill=(255, 255, 0))
    for co_ in (0, NC): dr.line([tp(p) for p in P[co_]], fill=(255, 255, 0))
    dr.text((8, 8), i, fill="white"); im.save(O + i + "_check.png")
    return dict(hol=[float(a) for a in hol], base=base, pane=pane, skin=i in ('swift', 'corolla80', 'cerato'), v=np.round(np.array(vs), 4).tolist(), i=[int(a) for a in ix], rim=[[int(a), int(b)] for a, b in rim], lv=np.round(np.array(lv), 4).tolist(), li=lx, band=band, windows=len(holes), edge=[f["half"](f["cy"]), f["cy"], zf(f["cy"]), f["hi"], f["z"](0, f["hi"])], out=float(.012 if i == 'carens' else .032))
if __name__ == "__main__":
    from concurrent.futures import ProcessPoolExecutor
    ids = sys.argv[1:] or list(CARS)
    with ProcessPoolExecutor(6) as ex: R = dict(zip(ids, ex.map(one, ids)))
    json.dump(R, open(O + "trim.json", "w")); print({k: (v["windows"], len(v["v"]), len(v["i"]) // 3) for k, v in R.items()})
