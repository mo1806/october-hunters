"""Puts the real figures of every car into vehicles/garage.gd. Run again after changing a line: python3 tools/real_specs.py
hp and torque with their revs, top speed km/h, 0-100 s and empty mass are the makers' (or close) figures for the version named in the game.
calm = how planted the car is at speed, 0 floats .. 1 on rails; hz, bar, damp = springs, anti-roll bars, dampers; turn = how quickly it answers the wheel;
esc = how much its electronics help; lim = electronic limiter. cda (air) follows from power and top speed, so more power really gives more speed."""
import re, math, os
F = os.path.join(os.path.dirname(__file__), "../vehicles/garage.gd")
# id: kind, hp, at, nm, at, redline, top, 0-100, kg, mu, brake, calm, hz, bar, damp, turn, esc, lim
T = """
evo9      t 280 6500 392 3000 7400 250  5.7 1410 1.24 11.6 .90 1.95 1.20 1.05 1.15 .50 0
lancermid t 295 6500 407 3500 7000 250  5.4 1560 1.24 11.6 .92 2.00 1.30 1.05 1.12 .80 0
e36       n 321 7400 350 3250 7600 250  5.5 1460 1.18 11.0 .84 1.85 1.10 1.00 1.08 .15 250
w124      n 220 6400 265 4600 6700 228  8.4 1490 1.03  9.6 .78 1.35 0.80 1.00 0.82 .15 0
x5m       t 575 6000 750 2200 6800 250  4.2 2275 1.22 11.4 .88 1.90 1.45 1.10 1.00 1.0 250
gclass    t 422 5250 610 2000 6300 210  5.9 2429 0.98  9.3 .34 1.40 0.80 0.85 0.72 .90 210
corolla22 n 121 6000 154 5200 6600 185 11.0 1310 1.05 10.0 .66 1.60 0.95 1.00 0.98 1.0 0
carens    n 144 6000 189 4250 6500 190 10.9 1510 1.00  9.5 .46 1.45 0.80 0.90 0.88 .60 0
cerato    n 124 6300 156 4200 6700 188 10.8 1236 1.02  9.7 .50 1.60 0.85 0.90 0.95 .55 0
mazda3    n 155 6000 200 4000 6700 208  9.2 1290 1.09 10.3 .74 1.75 1.00 1.00 1.08 .95 0
p3008     t 165 6000 240 1400 6400 206  8.9 1400 1.06 10.0 .66 1.60 1.05 0.95 0.95 1.0 0
sentra    n 131 6000 174 3600 6500 188 10.4 1260 1.00  9.5 .42 1.45 0.75 0.85 0.88 .80 0
tucson    t 177 5500 265 1500 6500 201  9.1 1570 1.05 10.0 .60 1.60 1.00 0.95 0.92 1.0 0
sportage  n 155 6200 192 4000 6600 183 11.0 1500 1.02  9.7 .54 1.60 0.95 0.92 0.90 .90 0
fortuner  n 235 5200 376 3800 5800 180 10.0 1955 0.95  9.0 .32 1.40 0.85 0.82 0.74 .80 0
duster    n 115 5500 156 4000 6200 168 12.2 1290 0.98  9.3 .38 1.50 0.80 0.85 0.85 .50 0
swift     n  95 6000 130 4000 6600 175 11.3 1010 1.03  9.7 .38 1.70 0.85 0.90 1.10 .80 0
aveo      n  86 5600 128 3000 6300 168 12.6 1080 0.96  9.0 .24 1.40 0.65 0.78 0.85 .20 0
logan     n  87 5500 128 3000 6200 173 11.9 1040 0.97  9.1 .30 1.45 0.70 0.82 0.84 .30 0
corolla80 n  75 6000 105 3600 6500 158 13.6  880 0.93  8.6 .18 1.35 0.60 0.72 0.84 .12 0
lada2107b n  75 5600 109 3400 6200 150 16.0 1030 0.90  8.2 .16 1.35 0.60 0.72 0.74 .12 0
vaz2104   n  71 5600 104 3400 6200 143 17.0 1050 0.89  8.1 .12 1.35 0.55 0.70 0.72 .12 0
punto     t 133 5750 200 3000 6400 200  7.9 1000 1.01  9.6 .34 1.70 0.85 0.88 1.08 .12 0
golf4     n 241 6250 320 2800 6900 247  6.6 1477 1.15 10.9 .84 1.85 1.10 1.02 1.04 .90 0
astra     t 180 5500 230 2200 6500 221  8.3 1395 1.12 10.6 .78 1.75 1.10 1.00 1.04 1.0 0
p930      t 260 5500 343 4000 6800 250  5.5 1195 1.12 10.6 .50 1.80 1.00 0.95 1.10 .12 0
w212      n 306 6500 370 3500 6700 250  6.5 1735 1.11 10.5 .88 1.45 0.95 1.02 0.90 1.0 250
lc200     n 381 5600 543 3600 6000 220  7.5 2585 0.97  9.2 .44 1.35 0.90 0.90 0.70 .95 0
trackhawk t 717 6000 875 4700 6300 290  3.7 2433 1.20 11.2 .82 1.80 1.40 1.05 0.94 1.0 0
amggt     t 510 6250 650 1750 7000 310  3.8 1615 1.31 12.3 .98 2.10 1.35 1.10 1.20 1.0 0
sunny16   n 116 6000 146 4000 6500 185 10.9 1110 0.98  9.2 .26 1.40 0.68 0.76 0.86 .15 0
sunny13   n 116 6000 146 4000 6500 185 10.9 1120 1.00  9.4 .34 1.55 0.80 0.84 0.90 .30 0
sunny17   n  99 6000 134 4000 6500 174 12.2 1060 0.95  9.0 .08 1.25 0.52 0.64 0.80 .30 0
lanosh    n  86 5800 130 3400 6300 170 12.5 1050 0.96  9.0 .28 1.45 0.68 0.80 0.86 .12 0
lacetti   n 109 5800 150 4000 6400 187 10.7 1190 1.03  9.7 .54 1.65 0.90 0.95 0.98 .30 0
accent    n 123 6300 155 4200 6700 190 10.5 1140 1.00  9.5 .34 1.50 0.72 0.80 0.94 .70 0
k4        t 193 6000 264 1600 6500 210  7.8 1420 1.10 10.4 .74 1.70 1.05 1.00 1.02 1.0 0
tiggo8    t 194 5500 290 2000 5900 200  8.9 1610 1.04  9.9 .50 1.45 0.90 0.85 0.84 1.0 0
id6       e 306 4650 472 4000 16000 160 6.6 2290 1.10 10.4 .80 1.45 1.15 1.00 0.90 1.0 160
p508gt    t 225 5500 300 1900 6300 246  7.3 1420 1.13 10.7 .84 1.70 1.10 1.02 1.04 1.0 0
p508      t 360 6000 520 1900 6500 250  5.2 1850 1.19 11.3 .90 1.90 1.25 1.08 1.06 1.0 250
octrs     t 245 5250 370 1600 6600 250  6.7 1470 1.15 11.0 .85 1.80 1.10 1.02 1.04 1.0 250
octpro    t 245 5250 370 1600 6600 250  6.6 1455 1.16 11.1 .86 1.80 1.10 1.02 1.04 1.0 250
oct24     t 265 5250 370 1600 6700 250  6.4 1450 1.17 11.2 .88 1.82 1.12 1.04 1.06 1.0 250
formentor t 310 5450 400 2000 6700 250  4.9 1644 1.18 11.2 .88 1.85 1.20 1.05 1.06 1.0 250
leon      t 300 5300 400 2000 6800 250  5.7 1470 1.20 11.4 .92 1.90 1.20 1.06 1.12 1.0 250
w204      n 231 6000 300 2500 6500 246  7.2 1560 1.10 10.5 .83 1.55 1.00 1.02 0.96 1.0 0
f30       t 326 5500 450 1380 7000 250  5.1 1570 1.16 11.1 .89 1.75 1.10 1.04 1.06 1.0 250
f80       t 431 6300 550 1850 7500 250  4.3 1580 1.26 11.9 .95 2.00 1.25 1.08 1.18 1.0 250
elantra   n 130 6300 157 4850 6700 195 10.7 1225 1.01  9.6 .36 1.50 0.72 0.80 0.94 .80 0
jact5     n 120 6000 150 4000 6200 170 13.0 1330 0.98  9.3 .38 1.45 0.80 0.82 0.84 .80 0
elantra10 n 122 6200 154 4200 6500 185 11.0 1245 1.00  9.5 .40 1.50 0.80 0.86 0.90 .35 0
fiesta    n 120 6300 152 5000 6600 193 10.2 1090 1.04  9.8 .52 1.70 0.95 0.95 1.08 .80 0
corolla20 n 121 6000 154 5200 6600 187 10.9 1300 1.07 10.2 .70 1.80 1.10 1.05 1.02 1.0 0
jacs3     n 118 6000 146 4000 6300 175 12.4 1270 0.99  9.4 .42 1.50 0.82 0.85 0.88 .85 0
xlv       n 128 6000 160 4600 6300 168 12.3 1395 0.99  9.4 .44 1.50 0.85 0.85 0.88 .90 0
hiace     n 151 4800 241 3800 5400 155 15.5 2150 0.92  8.8 .20 1.50 0.90 0.80 0.66 .10 0
"""
# measured seconds to 100 over the real ones (dev/sprint): the torque low down is multiplied by this
GO = dict(q.split(":") for q in "elantra10:1.03 fiesta:.98 corolla20:1.01 evo9:.86 gclass:.91 p3008:.87 duster:.89 lada2107b:.90 p930:1.25 sunny16:.94 sunny13:.94 accent:.93 p508:.88 leon:1.06 swift:.93 vaz2104:.91 w212:.94 sunny17:.92 k4:.94 octrs:.97 w204:.97 e36:1.05 tucson:.85 aveo:.96 punto:1.05 tiggo8:.94 octpro:.97 f30:1.10 hiace:.91 w124:.84 sportage:.95 golf4:.93 trackhawk:1.2 id6:.82 jacs3:.92 f80:1.1 x5m:.91 mazda3:.92 fortuner:.79 corolla80:.92 astra:.92 amggt:1.15 p508gt:.92 formentor:1.10 elantra:.95 xlv:1.01".split())
# What the car costs in Egypt, thousands of pounds, end of 2026. The garage order and the coin prices follow this (ui/wallet.gd).
# Seen in adverts or price lists found by search: sunny17, logan, corolla22, p508gt, p3008, id6, tiggo8, leon, formentor (plain versions), lc200, gclass, f80 (newer M3s).
# The others are estimates placed between those: change a number here and run this file again.
EGP = dict(q.split(":") for q in """vaz2104:100 lada2107b:110 corolla80:140 punto:190 lanosh:230 sunny16:290 sunny13:430 elantra10:440 fiesta:470 aveo:310 lacetti:340 logan:370 carens:450 duster:480
cerato:490 accent:510 swift:540 jacs3:560 astra:580 jact5:600 sunny17:620 w124:680 golf4:720 elantra:750 sentra:780 xlv:800 sportage:830 mazda3:880 w204:950 tucson:1000 p508gt:1050
corolla22:1120 corolla20:1180 p3008:1200 w212:1250 tiggo8:1300 e36:1400 octrs:1500 k4:1550 octpro:1650 id6:1750 oct24:1950 f30:2000 evo9:2200 leon:2300 lancermid:2400 formentor:2500
p508:2600 fortuner:2700 f80:4200 lc200:4800 trackhawk:5200 gclass:6000 p930:7500 x5m:9000 amggt:9500""".split())
# seconds a gear change takes: old automatics and manuals are slow, double-clutch boxes quick
SHIFT = {.10: "octrs octpro oct24 leon formentor f80 amggt lancermid", .14: "f30 x5m trackhawk p508 p508gt k4 tiggo8 tucson golf4", .20: "corolla20 fiesta corolla22 sentra sunny17 w212 p3008 e36 evo9 astra mazda3 gclass",
	.28: "elantra10 jacs3 elantra accent w204 cerato swift xlv lc200 fortuner sportage carens p930", .38: "aveo logan lacetti lanosh sunny16 sunny13 duster jact5 punto w124", .50: "lada2107b vaz2104 corolla80 hiace"}
SHIFT = {i: t for t, l in SHIFT.items() for i in l.split()}
# limited cars: about what they reach once the limiter is gone (estimates), so that tuning does not make them fly
FREE = {"e36": 275, "x5m": 290, "gclass": 225, "w212": 268, "p508": 268, "octrs": 254, "octpro": 254, "oct24": 260, "formentor": 268, "leon": 270, "f30": 280, "f80": 300}
K = "kind hp hp_at nm nm_at redline top zero mass mu brake calm hz bar damp turn esc lim".split()
src = open(F, encoding="utf-8").read()
def put(line, k, v):
    v = '"%s"' % v if isinstance(v, str) else "%g" % v if k in ("lim",) else repr(float(v))
    if re.search(r'"%s": ' % k, line): return re.sub(r'"%s": ("[^"]*"|\[[^\]]*\]|[^,}]+)' % k, '"%s": %s' % (k, v), line, count=1)
    return line.replace(', "sound"', ', "%s": %s, "sound"' % (k, v), 1)
for row in T.strip().splitlines():
    f = row.split(); d = {"kind": f[1]}; d.update({k: float(x) for k, x in zip(K[1:], f[2:])}); i = f[0]
    m = re.search(r'\n\t"%s": \{"(?:roof|seat|title).*' % i, src); line = m.group(0)
    if i == "id6":
        line = put(line, "sound", "none"); line = re.sub(r'"gears": \[[^\]]*\]', '"gears": [1.0]', line)
    if i in EGP: d["egp"] = float(EGP[i])
    if i in SHIFT: d["shift"] = SHIFT[i]
    if i in GO: d["go"] = float(GO[i])
    old = float(re.search(r'"cda": ([\d.]+)', line).group(1)); d["torque"] = d.pop("nm")
    if d["lim"] == 0 or i in FREE:   # what the air must be like for this power to end at this speed
        v = FREE.get(i, d["top"]) / 3.6; cda = 2 * (d["hp"] * 735.5 * .88 * .985 / v - .012 * 9.81 * (d["mass"] + 75)) / (1.2 * v * v); print("%-10s air %.2f was %.2f" % (i, cda, old)); d["cda"] = round(cda, 3)
    if d["lim"] == 0: d.pop("lim")
    for k, v in d.items(): line = put(line, k, v)
    line = re.sub(r', "down": [\d.]+', "", line) if d["calm"] < .8 else line
    src = src.replace(m.group(0), line)
open(F, "w", encoding="utf-8").write(src)
