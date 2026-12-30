# The club's logo as a sticker: red channel = the whole shape, green = the plane and the words. Also prints the outline the game places it by.
import os
from PIL import Image, ImageFilter, ImageDraw
import numpy as np
D = os.path.dirname(os.path.abspath(__file__)); N = 768; K = 6
im = Image.open(D + "/october_hunters.jpg").convert("L").crop((150, 580, 580, 1035))
a = np.asarray(im); ys, xs = np.where(a < 110); im = im.crop((xs.min() - 3, ys.min() - 3, xs.max() + 4, ys.max() + 4))
w, h = im.size; big = im.resize((w * K, h * K), Image.LANCZOS).filter(ImageFilter.GaussianBlur(K * 0.55))
m = Image.fromarray(np.where(np.asarray(big) < 128, 255, 0).astype("uint8")).copy()
left = m.copy(); red = np.zeros((h * K, w * K), bool)
for n in range(60):   # piece by piece: the four big ones are the letters
    p = np.array(left); y, x = np.where(p == 255)
    if len(y) == 0: break
    ImageDraw.floodfill(left, (int(x[0]), int(y[0])), 7); q = np.array(left) == 7; s = q.sum() / K / K; assert s > 0
    print("piece %d px" % s, x[0] // K, y[0] // K)
    if s < 4000: red |= q
    left = Image.fromarray(np.where(q, 0, np.asarray(left)).astype("uint8")).copy()
S = int(max(w, h) * K * 1.03); ox, oy = (S - w * K) // 2, (S - h * K) // 2
def fit(b):
    c = Image.new("L", (S, S)); c.paste(Image.fromarray((b * 255).astype("uint8")), (ox, oy)); return c.resize((N, N), Image.BOX)
whole = fit(np.asarray(m) == 255); r = fit(red)
Image.merge("RGB", (whole, r, Image.new("L", (N, N)))).save(D + "/../../assets/ui/october_logo.webp", lossless=True)
y, x = np.where(np.asarray(whole) > 100); P = sorted(set(zip((x / N - .5).round(3).tolist(), (.5 - y / N).round(3).tolist())))
def half(P):
    o = []
    for p in P:
        while len(o) > 1 and (o[-1][0]-o[-2][0])*(p[1]-o[-2][1])-(o[-1][1]-o[-2][1])*(p[0]-o[-2][0]) <= 0.0004: o.pop()
        o.append(p)
    return o[:-1]
print("HULL", half(P) + half(P[::-1]))
