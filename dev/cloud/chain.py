#!/usr/bin/env python3
# The list of small updates the games read (update-windows.json, update-android.json). Each update holds only what changed since the one before it.
# list FILE BASE N                 prints "n file sha256" of the updates of this whole version up to number N, oldest first
# add FILE BASE N PACK NAME        puts update N at the end of the list; the same number again replaces it, and nothing may come after it
# whole FILE BASE N APK URL NEED    says where the newest whole version is, and from which number on a phone can do without it
import hashlib, json, os, sys
how, path, base, n = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])
d = json.load(open(path)) if os.path.exists(path) else {}
packs = d.get('packs', []) if d.get('base') == base else []
def digest(p):
    h = hashlib.sha256()
    with open(p, 'rb') as f:
        while b := f.read(1 << 22): h.update(b)
    return h.hexdigest()
rest = {k: d[k] for k in ('whole', 'need') if k in d and d.get('base') == base}
if how == 'list':
    for q in packs:
        if q['n'] <= n: print(q['n'], q['file'], q['sha256'])
elif how == 'whole':
    p, url, need = sys.argv[5], sys.argv[6], int(sys.argv[7])
    json.dump({'base': base, 'n': d.get('n', 0) if d.get('base') == base else 0, 'packs': packs, 'need': need, 'whole': {'n': n, 'file': url.rsplit('/', 1)[1], 'url': url, 'size': os.path.getsize(p), 'sha256': digest(p)}}, open(path, 'w'), separators=(',', ':'))
else:
    if any(q['n'] > n for q in packs): sys.exit('a newer update is already out: number %d cannot change any more' % n)
    packs = [q for q in packs if q['n'] < n] + [{'n': n, 'file': sys.argv[6], 'size': os.path.getsize(sys.argv[5]), 'sha256': digest(sys.argv[5])}]
    json.dump({'base': base, 'n': n, 'packs': packs, **rest}, open(path, 'w'), separators=(',', ':'))
