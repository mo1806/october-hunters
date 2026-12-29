#!/usr/bin/env python3
# The list of small updates the games read (update-windows.json, update-android.json). Each update holds only what changed since the one before it.
# list FILE BASE N                 prints "n file sha256" of the updates of this whole version up to number N, oldest first
# add FILE BASE N PACK NAME        puts update N at the end of the list; the same number again replaces it, and nothing may come after it
import hashlib, json, os, sys
how, path, base, n = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])
d = json.load(open(path)) if os.path.exists(path) else {}
packs = d.get('packs', []) if d.get('base') == base else []
if how == 'list':
    for q in packs:
        if q['n'] <= n: print(q['n'], q['file'], q['sha256'])
else:
    if any(q['n'] > n for q in packs): sys.exit('a newer update is already out: number %d cannot change any more' % n)
    h = hashlib.sha256()
    with open(sys.argv[5], 'rb') as f:
        while b := f.read(1 << 22): h.update(b)
    packs = [q for q in packs if q['n'] < n] + [{'n': n, 'file': sys.argv[6], 'size': os.path.getsize(sys.argv[5]), 'sha256': h.hexdigest()}]
    json.dump({'base': base, 'n': n, 'packs': packs}, open(path, 'w'), separators=(',', ':'))
