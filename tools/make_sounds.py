"""Makes every sound of the game from mathematics: no recordings, no licences. Writes assets/sound/*.wav"""
import numpy as np, wave, os
R = 44100; O = os.path.join(os.path.dirname(__file__), '../assets/sound'); os.makedirs(O, exist_ok=True); rg = np.random.default_rng(26)
def save(n, x, loop=False, peak=.85):
    x = np.nan_to_num(x); x = x / max(1e-9, np.abs(x).max()) * peak; d = (x * 32767).astype('<i2').tobytes(); w = wave.open(f'{O}/{n}.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes(d); w.close()
    if loop: loops.append(n)
loops = []
def band(x, lo, hi, s=.25):   # smooth band filter, circular so loops stay seamless
    f = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / R) + 1e-9; g = 1 / (1 + (lo / q) ** (2 / s)) / (1 + (q / hi) ** (2 / s)); return np.fft.irfft(f * g, len(x))
def noise(t): return rg.standard_normal(int(R * t))
def res(x, peaks):            # exhaust and body resonances
    f = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / R); g = np.full(len(q), .12)
    for c, w, a in peaks: g += a / (1 + ((q - c) / w) ** 2)
    return np.fft.irfft(f * g, len(x))
def engine(name, rpm, cyl, peaks, rough, bright, whine=0):
    cyc = rpm / 120; n = int(round(R * 20 / cyc)); t = np.arange(n) / R; x = np.zeros(n); per = n / 20 / cyl; amp = 1 + rough * rg.standard_normal(cyl); jit = rough * .10 * rg.standard_normal(20 * cyl); tail = np.arange(int(per * 3.2)) / per
    for k in range(20 * cyl):
        a = amp[k % cyl] * (1 + .05 * rg.standard_normal()); p = int((k + jit[k]) * per) % n; m = len(tail); pulse = a * (np.exp(-tail * 5.0) * np.sin(2 * np.pi * tail * 1.0) + .45 * np.exp(-tail * 9) * rg.standard_normal(m) * bright)
        idx = (p + np.arange(m)) % n; np.add.at(x, idx, pulse)
    x = res(x, peaks); x = np.tanh(x / np.abs(x).max() * (1.6 + bright)); x += .10 * band(rg.standard_normal(n), 300, 5000) / 3
    if whine:
        f = round(whine * n / R) * R / n; x += .05 * np.sin(2 * np.pi * f * t) + .03 * band(rg.standard_normal(n), 3000, 9000)
    save(name, band(x, 38, 9500), True)
for n, c, p, b in (('four', 4, [(95, 30, 1.2), (210, 70, .8), (520, 160, .5), (1400, 500, .22)], .30), ('six', 6, [(120, 40, 1.1), (300, 90, .9), (700, 200, .55), (2100, 700, .28)], .38), ('turbo', 4, [(80, 26, 1.4), (170, 60, 1.0), (430, 120, .7), (1800, 600, .30)], .50)):
    engine(f'eng_{n}_low', 2200, c, p, .16 if n != 'six' else .08, b); engine(f'eng_{n}_high', 5200, c, [(q * 1.35, w * 1.4, a) for q, w, a in p], .09, b * 1.5, 6100 if n == 'turbo' else 0)
t = np.arange(R * 2) / R
x = band(noise(2), 700, 2600, .2); vib = np.sin(2 * np.pi * 950 * t + 6 * np.sin(2 * np.pi * 7 * t)) + .6 * np.sin(2 * np.pi * 1430 * t + 5 * np.sin(2 * np.pi * 9.5 * t)); save('skid', .6 * vib * (1 + .6 * band(noise(2), 5, 60) / .05 * .05) + x * .7, True)
save('wind', band(noise(4), 90, 900, .6) + .3 * band(noise(4), 1000, 5000, .6), True, .7); save('nitro', band(noise(2), 1500, 9000, .5) + .5 * band(noise(2), 60, 200), True, .7)
def env(n, a, d): t = np.arange(n) / R; return np.minimum(1, t / a) * np.exp(-t / d)
for i, (l, s) in enumerate(((.7, .10), (1.1, .20), (1.8, .34))):
    n = int(R * l); m = np.zeros(n); tt = np.arange(n) / R
    for f in rg.uniform(180, 3800, 26 + i * 14): m += np.sin(2 * np.pi * f * tt + rg.uniform(0, 6)) * np.exp(-tt / rg.uniform(.02, s)) * rg.uniform(.2, 1)
    boom = np.sin(2 * np.pi * (75 - 25 * tt) * tt) * np.exp(-tt / (s * .6)) * (6 + 3 * i); g = np.zeros(n)
    for _ in range(12 * i * i + 2): p = rg.integers(int(.03 * R), n - 3000); g[p:p + 2500] += np.sin(2 * np.pi * rg.uniform(3500, 9000) * tt[:2500]) * np.exp(-tt[:2500] / .012) * rg.uniform(.5, 2)
    save(f'crash{i}', np.tanh((m + boom + band(noise(l)[:n], 200, 6000) * env(n, .001, s) * 14 + g * i) / 9))
def horn(name, fs, l=.55): n = int(R * l); tt = np.arange(n) / R; x = sum(np.tanh(3 * np.sin(2 * np.pi * f * tt)) for f in fs); save(name, band(x * np.minimum(1, np.minimum(tt / .01, (l - tt) / .03)), 250, 5500), peak=.7)
horn('horn', (420, 512)); horn('horn_bus', (185, 233, 311), .9); horn('horn_small', (560, 660), .3)
def blip(name, fs, d, l): n = int(R * l); tt = np.arange(n) / R; save(name, sum(np.sin(2 * np.pi * f * tt) * np.exp(-np.maximum(0, tt - i * d) / (d * 1.6)) * (tt >= i * d) for i, f in enumerate(fs)), peak=.6)
blip('pick', (660, 880, 1320), .06, .5); blip('beep', (440,), .16, .4); blip('go', (880, 1320), .02, .9); blip('near', (980, 1470), .05, .35); blip('click', (1200,), .012, .08); blip('win', (523, 659, 784, 1047), .14, 1.6)
n = int(R * .45); tt = np.arange(n) / R; save('whoosh', band(noise(.45)[:n], 300, 2500, .5) * np.sin(np.pi * tt / .45) ** 2); save('throw', band(noise(.25), 500, 3500, .5) * np.sin(np.pi * np.arange(int(R * .25)) / (R * .25)) ** 2, peak=.6); save('splat', band(noise(.4), 150, 2200, .5) * env(int(R * .4), .004, .06) + .4 * band(noise(.4), 60, 220) * env(int(R * .4), .004, .1)); save('hiss', band(noise(3), 1500, 8000, .5) * env(R * 3, .1, 1.2), peak=.7)
save('city', band(noise(8), 60, 420, .7) + .12 * band(noise(8), 800, 3000, .6), True, .5)
# menu / race beat, original: low drum, clap and a hijaz bass line
B = 60 / 104; L = int(R * B * 16); m = np.zeros(L); sc = [0, 1, 4, 5, 7, 8, 10]
def add(x, at, g): i = int(at * B * R); idx = (i + np.arange(len(x))) % L; np.add.at(m, idx, x * g)
def dum(): tt = np.arange(int(R * .35)) / R; return np.sin(2 * np.pi * (58 * tt + 22 * np.exp(-tt * 30) / -30)) * np.exp(-tt / .11)
def tek(): return band(noise(.12), 900, 5200, .4) * env(int(R * .12), .001, .025) * 5
def pluck(f, l): tt = np.arange(int(R * l)) / R; return sum(np.sin(2 * np.pi * f * k * tt) / k ** 1.3 for k in range(1, 9)) * np.exp(-tt / (l * .4)) * np.minimum(1, tt / .004)
for bar in range(4):
    for b, k in ((0, 'd'), (.5, 't'), (1.5, 't'), (2, 'd'), (3, 't'), (3.5, 't')): add(dum() if k == 'd' else tek(), bar * 4 + b, 1.0 if k == 'd' else .32)
    for e in range(8): add(pluck(55 * 2 ** ((sc[[0, 0, 1, 0, 2, 1, 0, 6][e]] - (12 if [0, 0, 1, 0, 2, 1, 0, 6][e] == 6 else 0)) / 12), .42), bar * 4 + e * .5, .30)
for i, (at, d) in enumerate(((0, 4), (1, 3), (1.5, 2), (2, 1), (4, 2), (5, 1), (6, 0), (8, 5), (9, 4), (9.5, 3), (10, 2), (12, 1), (13, 2), (14, 0))): add(pluck(220 * 2 ** (sc[d] / 12), .7), at, .16)
save('music', np.tanh(m * 1.2), True, .7)
print(len(os.listdir(O)) - 1, 'sounds, loops:', loops)
# a tyre bursting, a wave under the floor, an engine choking and firing back
n = int(R * 1.5); tt = np.arange(n) / R; save('burst', np.tanh((np.sin(2 * np.pi * 70 * tt) * np.exp(-tt / .06) * 2 + band(noise(1.5)[:n], 120, 9000, .6) * env(n, .0008, .05) * 22 + band(noise(1.5)[:n], 60, 900) * np.exp(-tt / .7) * (np.sin(2 * np.pi * 13 * tt) > .2) * 3) / 2))
save('wave', band(noise(1.5)[:n], 250, 7500, .6) * np.minimum(1, tt / .05) * np.exp(-tt / .55) + .5 * band(noise(1.5)[:n], 60, 300) * np.exp(-tt / .3))
x = np.zeros(n)
for a in (.02, .44, .86, 1.25):
    i = int(a * R); l = min(int(.3 * R), n - i); u = np.arange(l) / R; x[i:i + l] += np.tanh(np.sin(2 * np.pi * 85 * u) * np.exp(-u / .05) * 2 + band(noise(.3)[:l], 150, 5000, .5) * np.exp(-u / .03) * 14)
save('choke', x + .25 * np.sign(np.sin(2 * np.pi * 21 * tt)) * band(noise(1.5)[:n], 80, 900) * 3 * np.exp(-tt / 1.2))
# the intro: 20 seconds at 100 beats a minute, cut to ui/intro.gd (4.8, 8.4, 12, 13.2, 14.4 and the name at 15.6)
N = R * 20; m = np.zeros(N + R * 4); beat = .6; T = np.arange(N) / R
def put(x, at, g): i = int(at * R); m[i:i + len(x)] += x[:len(m) - i] * g
pad = sum(np.sin(2 * np.pi * f * T + 1.5 * np.sin(2 * np.pi * .11 * T + k)) * (1 + .4 * np.sin(2 * np.pi * (.13 + .03 * k) * T)) for k, f in enumerate((55, 82.4, 110, 116.5, 164.8)))
m[:N] += .10 * pad * np.minimum(1, T / 2.5) * np.where(T < 15.6, 1, .8) * np.minimum(1, np.maximum(0, 20 - T) / 2.2)
for i, (at, d) in enumerate(((.6, 4), (1.8, 3), (2.4, 2), (3.0, 1), (3.6, 2), (4.2, 0))): put(pluck(220 * 2 ** (sc[d] / 12), 1.6), at, .16)
b = 8
while b * beat < 15.0:
    a = b * beat; k = b - 8; put(dum(), a, 1.0); put(tek(), a + beat / 2, .34); put(tek(), a + beat * .75, .2)
    if k % 2: put(tek(), a, .5)
    for e in range(2): q = (0, 0, 1, 0, 2, 1, 0, 6)[(k * 2 + e) % 8]; put(pluck(55 * 2 ** ((sc[q] - (12 if q == 6 else 0)) / 12), .34), a + e * beat / 2, .40)
    if k >= 6: put(pluck(220 * 2 ** (sc[(0, 2, 3, 4, 5, 4, 3, 1)[k % 8]] / 12), .5), a, .16)
    if k >= 12: [put(tek(), a + beat * z / 4, .22) for z in range(4)]
    b += 1
def boom(l): u = np.arange(int(R * l)) / R; return np.sin(2 * np.pi * (34 * u + 30 * (1 - np.exp(-u * 14)) / 14)) * np.exp(-u / (l * .3)) + .5 * band(noise(l)[:len(u)], 90, 6000, .6) * np.exp(-u / .16) * 3
for a in (4.8, 8.4, 12.0): put(boom(1.4), a, .9)
u = np.arange(int(R * 1.3)) / R; put(band(noise(1.3)[:len(u)], 500, 7000, .5) * (u / 1.3) ** 3 * 5, 14.3, .5)
put(boom(3.5), 15.6, 1.7)
for d in (0, 2, 4): put(pluck(110 * 2 ** (sc[d] / 12), 3.8), 15.62, .30); put(pluck(220 * 2 ** (sc[d] / 12), 3.8), 15.64, .16)
save('intro', np.tanh(m[:N] * 1.1), False, .75)
n = int(R * .9); tt = np.arange(n) / R; save('shield', sum(np.sin(2 * np.pi * f * tt + 2 * np.sin(2 * np.pi * 5 * tt)) * np.exp(-tt / .28) / (i + 1) for i, f in enumerate((520, 780, 1170, 1755))) + .5 * band(noise(.9)[:n], 2000, 9000) * np.exp(-tt / .1), peak=.6)
n = R * 4; tt = np.arange(n) / R; f = 700 + 420 * np.sin(2 * np.pi * tt / 4 - np.pi / 2); ph = 2 * np.pi * np.cumsum(f) / R; ph *= round(ph[-1] / (2 * np.pi)) * 2 * np.pi / ph[-1]; save('siren', band(np.tanh(2.2 * np.sin(ph)), 350, 4200), True, .5)
# a sliding van door with its slam; four more horns
n = int(R * .75); tt = np.arange(n) / R; save('door', band(noise(.75)[:n], 200, 2600, .5) * np.minimum(1, tt / .05) * (tt < .5) * (.6 + .4 * np.sin(2 * np.pi * 38 * tt)) * 1.2 + np.where(tt > .5, np.sin(2 * np.pi * 95 * tt) * np.exp(-np.maximum(0, tt - .5) / .05) * 2 + band(noise(.75)[:n], 300, 5000, .5) * np.exp(-np.maximum(0, tt - .5) / .025) * 6, 0), peak=.6)
horn('horn_deep', (311, 370), .6); horn('horn_old', (350, 357), .4); horn('horn_sport', (440, 554, 659), .5)
n = int(R * 1.5); tt = np.arange(n) / R; x = np.zeros(n)
for i, f in enumerate((523, 659, 784, 1047, 784, 1047)): a = int(i * .2 * R); u = np.arange(int(R * .19)) / R; x[a:a + len(u)] += sum(np.tanh(3 * np.sin(2 * np.pi * g * u)) for g in (f / 2, f / 2 * 1.26)) * np.minimum(1, np.minimum(u / .008, (.19 - u) / .02))
save('horn_tune', band(x, 250, 5500), peak=.7)
n = R * 5; tt = np.arange(n) / R; x = band(noise(5)[:n], 700, 9000, .7) * 1.0 + band(noise(5)[:n], 120, 700, .4) * .5
for i in rg.integers(0, n - 900, 900): x[i:i + 300] += np.sin(2 * np.pi * rg.uniform(1500, 4500) * np.arange(300) / R) * np.exp(-np.arange(300) / 50) * rg.uniform(.2, 1.4) * x.std()
save('rain', x, True, .5)
t = np.arange(R * 2) / R   # last, so that the random numbers of all the others stay as they were
def motor(name, fs):   # electric drive: a few clean orders that beat softly, a little gear hiss, no pulses
    x = sum(k * np.sin(2 * np.pi * f * t + .6 * np.sin(2 * np.pi * 3 * t + i)) for i, (f, k) in enumerate(fs)); save(name, x * (1 + .06 * np.sin(2 * np.pi * 5 * t)) + .10 * band(noise(2), 500, 4000), True, .7)
motor('eng_ev_low', ((180, 1.0), (360, .55), (540, .3), (900, .12))); motor('eng_ev_high', ((640, 1.0), (960, .5), (1920, .22)))
open(f'{O}/loops.txt', 'w').write('\n'.join(loops))
