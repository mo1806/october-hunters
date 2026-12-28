"""Icons, start picture and loading picture from the game's key art (assets/icon/art.png). Run: python tools/make_icon.py"""
import os
from PIL import Image, ImageFilter, ImageEnhance, ImageDraw
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'icon'); art = Image.open(D + '/art.png').convert('RGB'); N = art.width; L = Image.Resampling.LANCZOS
def soft(im, r, dark): return ImageEnhance.Brightness(im.filter(ImageFilter.GaussianBlur(r))).enhance(dark)
x0, y0, x1 = int(N * .09), int(N * .14), int(N * .945); close = art.crop((x0, y0, x1, y0 + x1 - x0))   # tighter: name and car
close.resize((512, 512), L).save(D + '/icon.png'); close.resize((192, 192), L).save(D + '/icon_192.png')
back = soft(art.resize((432, 432), L), 22, .7); k = 262; m = Image.new('L', (k, k), 0); ImageDraw.Draw(m).rectangle((12, 12, k - 13, k - 13), fill=255); m = m.filter(ImageFilter.GaussianBlur(6))
back.paste(close.resize((k, k), L), ((432 - k) // 2,) * 2, m); back.save(D + '/icon_back.png'); Image.new('RGBA', (432, 432), (0, 0, 0, 0)).save(D + '/icon_front.png')   # Android trims the outer sixth
W, H = 1920, 1080; big = art.resize((H, H), L); e = (W - H) // 2; wide = Image.new('RGB', (W, H)); s = 70   # the sides: the picture's own edge drawn out, softer and darker outwards
for x, box in ((0, (0, 0, s, H)), (e + H, (H - s, 0, H, H))): wide.paste(big.crop(box).transpose(Image.Transpose.FLIP_LEFT_RIGHT).resize((e, H), L), (x, 0))
wide.paste(big, (e, 0)); wide = wide.filter(ImageFilter.GaussianBlur(24)); g = Image.new('L', (W, 1)); g.putdata([int(255 * min(1, .35 + .65 * min(x, W - 1 - x) / e)) for x in range(W)]); wide = Image.composite(wide, Image.new('RGB', (W, H), (8, 9, 13)), g.resize((W, H)))
m = Image.new('L', (H, H), 0); ImageDraw.Draw(m).rectangle((40, -200, H - 41, H + 200), fill=255); m = m.filter(ImageFilter.GaussianBlur(20))
wide.paste(big, (e, 0), m); wide.save(D + '/loading.png'); wide.resize((1280, 720), L).save(D + '/splash.png')
