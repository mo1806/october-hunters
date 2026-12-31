#!/usr/bin/env python3
# Cuts one small update into several, for a line that breaks and for the limit of one file: the games fetch every part they lack, in order, and lay none of them over the
# game before the last is here (ui/updates.gd). The number of the game (data/build.json) and all programs are in the last part. split_pack.py FILE OUT1 OUT2 [...]
import hashlib, struct, sys
src, outs = sys.argv[1], sys.argv[2:]; f = open(src, 'rb'); assert f.read(4) == b'GDPC'
ver = struct.unpack('<4I', f.read(16)); flags, base = struct.unpack('<IQ', f.read(12)); at = struct.unpack('<Q', f.read(8))[0] if ver[0] >= 3 else 0; spare = f.read(64)
assert not flags & 1, 'an encrypted list'; head = f.tell()
if at: f.seek(at)
all_ = []
for _ in range(struct.unpack('<I', f.read(4))[0]):
    n = f.read(struct.unpack('<I', f.read(4))[0]); o, z = struct.unpack('<QQ', f.read(16)); md5 = f.read(16); k = struct.unpack('<I', f.read(4))[0]; all_.append((n, o + (base if flags & 2 else 0), z, md5, k))
late = [e for e in all_ if e[0].rstrip(b'\0').endswith((b'.json', b'.gd', b'.gdc', b'.remap', b'.import', b'.cfg', b'.binary', b'.gdshader', b'.gdshaderinc', b'.tscn', b'.bin')) or e[4] & 2]
big = sorted((e for e in all_ if e not in late), key=lambda e: -e[2]); parts = [[] for _ in outs]; parts[-1] = list(late); size = [sum(e[2] for e in p) for p in parts]
for e in big: i = size.index(min(size)); parts[i].append(e); size[i] += e[2]
A = 32; pad = lambda x: (A - x % A) % A
for p, o in zip(parts, outs):
    g = open(o, 'wb'); start = head + pad(head); g.write(b'GDPC' + struct.pack('<4I', *ver) + struct.pack('<IQ', flags, start if flags & 2 else 0) + (struct.pack('<Q', 0) if ver[0] >= 3 else b'') + spare); assert ver[0] >= 3, 'an old kind of pack'
    g.write(b'\0' * pad(head)); d = b''
    for n, off, z, md5, k in p:
        here = g.tell(); f.seek(off); left = z; h = hashlib.md5()
        while left: b = f.read(min(left, 1 << 22)); assert b; g.write(b); h.update(b); left -= len(b)
        assert k & 2 or h.digest() == md5 or md5 == b'\0' * 16, n; d += struct.pack('<I', len(n)) + n + struct.pack('<QQ', here - (start if flags & 2 else 0), z) + md5 + struct.pack('<I', k); g.write(b'\0' * pad(g.tell()))
    end = g.tell(); g.write(struct.pack('<I', len(p)) + d); g.seek(32); g.write(struct.pack('<Q', end)); g.close(); print('%s: %d files, %.1f MB' % (o, len(p), end / 1e6))
assert sum(map(len, parts)) == len(all_)
