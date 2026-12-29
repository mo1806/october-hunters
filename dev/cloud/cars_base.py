#!/usr/bin/env python3
# Small phone updates: phone_cars.gd writes every car a little differently each time, so all the old cars came again with every update (234 MB). All of this on the build machine:
# write LIST            remembers the cars as they came (goes to the release "files" when the build is out)
# take LIST PACK...     before phone_cars: puts cars aside that are the same as in LIST, the last build that is out (names in cars_same.txt)
# back - PACK...        after it: their phone copies, byte for byte, out of the newest pack that has them (the whole game first, then its updates)
import glob, hashlib, os, struct, sys
T = os.environ.get('RUNNER_TEMP', '/tmp') + '/cars_same.txt'
md5 = lambda p: hashlib.md5(open(p, 'rb').read()).hexdigest()
def ls(p):
    f = open(p, 'rb'); assert f.read(4) == b'GDPC'; v = struct.unpack('<4I', f.read(16))[0]; fl, base = struct.unpack('<IQ', f.read(12)); d = struct.unpack('<Q', f.read(8))[0] if v >= 3 else 0
    f.read(64)
    if d: f.seek(d)
    o = {}
    for _ in range(struct.unpack('<I', f.read(4))[0]):
        s = f.read(struct.unpack('<I', f.read(4))[0]).rstrip(b'\0').decode().replace('res://', ''); off, sz = struct.unpack('<QQ', f.read(16)); m = f.read(16).hex(); f.read(4); o[s] = (off + (base if fl & 2 else 0), sz, m)
    return o
how, L, packs = sys.argv[1], sys.argv[2], sys.argv[3:]
where = {}
for p in packs:
    for k, v in ls(p).items(): where[k] = (p,) + v
if how == 'write': open(L, 'w').write(''.join('%s %s\n' % (md5(p), p) for p in sorted(glob.glob('assets/cars/*.scn') + glob.glob('assets/light/*.scn'))))
elif how == 'take':
    same = [p for h, p in (l.split() for l in open(L)) if p in where and os.path.exists(p) and md5(p) == h]
    for p in same: os.remove(p)
    open(T, 'w').write('\n'.join(same)); print('cars as in the last build:', len(same))
else:
    for p in open(T).read().split():
        f, off, sz, m = where[p]
        with open(f, 'rb') as g: g.seek(off); d = g.read(sz)
        assert hashlib.md5(d).hexdigest() == m, p; open(p, 'wb').write(d)
