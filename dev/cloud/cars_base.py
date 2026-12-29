#!/usr/bin/env python3
# Small phone updates: phone_cars.gd writes every car a little differently each time, so all the old cars came again with every update (234 MB).
# write         on this computer, with a whole build: remembers the cars as they are in it (cars_base.txt)
# take PACK     on the build machine, before phone_cars: puts old, unchanged cars aside (list in cars_same.txt)
# back PACK     after it: the phone copies out of the last whole game, byte for byte
import glob, hashlib, os, struct, sys
L = 'dev/cloud/cars_base.txt'; T = os.environ.get('RUNNER_TEMP', '/tmp') + '/cars_same.txt'
md5 = lambda p: hashlib.md5(open(p, 'rb').read()).hexdigest()
def ls(p):
    f = open(p, 'rb'); assert f.read(4) == b'GDPC'; v = struct.unpack('<4I', f.read(16))[0]; fl, base = struct.unpack('<IQ', f.read(12)); d = struct.unpack('<Q', f.read(8))[0] if v >= 3 else 0
    f.read(64)
    if d: f.seek(d)
    o = {}
    for _ in range(struct.unpack('<I', f.read(4))[0]):
        s = f.read(struct.unpack('<I', f.read(4))[0]).rstrip(b'\0').decode().replace('res://', ''); off, sz = struct.unpack('<QQ', f.read(16)); m = f.read(16).hex(); f.read(4); o[s] = (off + (base if fl & 2 else 0), sz, m)
    return o
if sys.argv[1] == 'write': open(L, 'w').write(''.join('%s %s\n' % (md5(p), p) for p in sorted(glob.glob('assets/cars/*.scn'))))
elif sys.argv[1] == 'take':
    b = ls(sys.argv[2]); same = [p for h, p in (l.split() for l in open(L)) if p in b and os.path.exists(p) and md5(p) == h]
    for p in same: os.remove(p)
    open(T, 'w').write('\n'.join(same)); print('cars as in the last whole game:', len(same))
else:
    b = ls(sys.argv[2]); f = open(sys.argv[2], 'rb')
    for p in open(T).read().split():
        f.seek(b[p][0]); d = f.read(b[p][1]); assert hashlib.md5(d).hexdigest() == b[p][2], p; open(p, 'wb').write(d)
