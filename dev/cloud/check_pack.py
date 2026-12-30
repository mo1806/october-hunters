#!/usr/bin/env python3
# Is what was built whole? The engine goes on after an error, so a pack can come out without its cars or its programs. Ends with an error, and nothing is published.
# check_pack.py whole FILE    a .pck or .apk of the whole game: every car, picture of the road pieces and program of this checkout
# check_pack.py update FILE   a small update: at least its own number and, for every program in it, something inside
# check_pack.py programs LOG  reads every program of the game with the engine (its words go to LOG): one that cannot be read stops the build
import glob, os, struct, subprocess, sys, zipfile
def pck(p):
    f = open(p, 'rb'); assert f.read(4) == b'GDPC', 'not a pack: ' + p; v = struct.unpack('<4I', f.read(16))[0]; f.read(12); d = struct.unpack('<Q', f.read(8))[0] if v >= 3 else 0
    f.read(64)
    if d: f.seek(d)
    o = {}
    for _ in range(struct.unpack('<I', f.read(4))[0]):
        s = f.read(struct.unpack('<I', f.read(4))[0]).rstrip(b'\0').decode().replace('res://', ''); _, z = struct.unpack('<QQ', f.read(16)); f.read(16); gone = struct.unpack('<I', f.read(4))[0] & 2   # 2 = an update takes this file away
        if not gone: o[s] = z
    return o
def inside(p):
    if not p.endswith('.apk'): return pck(p)
    return {i.filename[7:]: i.file_size for i in zipfile.ZipFile(p).infolist() if i.filename.startswith('assets/')}
how, f = sys.argv[1:3]
if how == 'programs':
    t = subprocess.run([os.environ.get('GODOT', 'godot'), '--headless', '--path', '.', '--check-only', '--script', 'res://ui/main.gd'], stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=600).stdout.decode('utf-8', 'replace')
    open(f, 'w').write(t); wrong = [l for l in t.split('\n') if 'SCRIPT ERROR' in l or 'Failed to load' in l]; print('programs: %d wrong' % len(wrong)); print('\n'.join(wrong[:20])); sys.exit(bool(wrong))
o = inside(f); bad = []
code = [p for p in o if p.endswith(('.gd', '.gdc'))]
bad += ['empty: ' + p for p in code if o[p] == 0]
if 'data/build.json' not in o: bad.append('missing: data/build.json')
if how == 'whole':
    has = lambda p: p in o or p + '.remap' in o or p[:-3] + '.gdc' in o
    want = sorted(glob.glob('assets/cars/*.scn')) + sorted(glob.glob('data/w/*.json')) + [p for d in ('ui', 'game', 'net', 'vehicles', 'world', 'visual') for p in sorted(glob.glob(d + '/*.gd'))]
    bad += ['missing: ' + p for p in want if not has(p)]
    if len(glob.glob('assets/cars/*.scn')) < 60: bad.append('this checkout has only %d cars' % len(glob.glob('assets/cars/*.scn')))
print('%s: %d files, %d programs, %d wrong' % (f, len(o), len(code), len(bad))); print('\n'.join(bad[:20])); sys.exit(bool(bad))
