#!/usr/bin/env python3
"""check.py files...: parses scripts, turns `var x := untyped` into `var x = ...` where Godot cannot infer it, prints what is left."""
import re, subprocess, sys, os
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); F = sys.argv[1:]
from concurrent.futures import ThreadPoolExecutor
def run(f): return subprocess.run([R + '/dev/godot_nvk.sh', '--headless', '--check-only', '--script', 'res://' + f], capture_output=True, text=True); 
def errs(o): return re.findall(r'SCRIPT ERROR: (.*)\n\s+at: GDScript::reload \(res://(.*?):(\d+)\)', o)
for k in range(25):
    with ThreadPoolExecutor(4) as ex: E = {e for r in ex.map(run, F) for e in errs(r.stdout + r.stderr)}
    fix = 0
    for m, f, l in E:
        v = re.search(r'type of "(\w+)"', m)
        if not v: continue
        L = open(f'{R}/{f}').read().split('\n'); i = int(l) - 1; n = re.sub(r'\bvar %s :=' % v[1], 'var %s =' % v[1], L[i])
        if n != L[i]: L[i] = n; open(f'{R}/{f}', 'w').write('\n'.join(L)); fix += 1
    if not fix: break
E = [e for e in E if 'depended' not in e[0]]
for m, f, l in sorted(E): print(f'{f}:{l} {m}\n    ', open(f'{R}/{f}').read().split('\n')[int(l) - 1].strip()[:200])
if not E: print('OK', len(F), 'files')
