# The turquoise and yellow drawing on the monorail's sides, drawn here from scratch: looped polygons and small letter-like curls.
import math, random, sys
from PIL import Image, ImageDraw
S = 2; W, H = 1024 * S, 384 * S; im = Image.new("RGBA", (W, H), (0, 150, 150, 0)); d = ImageDraw.Draw(im); random.seed(6)
T, Y, G = (0, 140, 140, 255), (245, 200, 10, 255), (0, 110, 90, 255)
def loop(p, c, w):
    p = [(x * S, y * S) for x, y in p]; d.line(p + p[:2], fill=c, width=w * S, joint="curve")
loop([(60, 95), (150, 60), (200, 110), (150, 180), (165, 300), (110, 350), (60, 290), (90, 190)], T, 20)
loop([(200, 90), (270, 30), (350, 85), (350, 230), (275, 290), (215, 240)], Y, 20)
loop([(330, 150), (405, 35), (430, 150), (390, 215), (440, 290), (385, 350), (330, 290), (370, 215)], G, 17)
x = 460
while x < 960:
    k = 1 - (x - 460) / 760; y = random.uniform(130, 270); r = random.uniform(16, 34) * k; n = random.choice([4, 5, 6]); a = random.random() * 6
    p = [(x + math.cos(a + i * math.tau / n) * r, y + math.sin(a + i * math.tau / n) * r * 1.25) for i in range(n)]
    if random.random() < .55: loop(p, T, int(8 * k) + 2)
    else: d.line([(q[0] * S, q[1] * S) for q in p[:-1]], fill=T, width=(int(8 * k) + 2) * S, joint="curve")
    x += r * 1.25
im.resize((1024, 384), Image.LANCZOS).save(sys.argv[1])
