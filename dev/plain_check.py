#!/usr/bin/env python3
# The paint program of phones must stay what 0.5 had (commit 7db5d71): compares the two after the #ifs are taken out. Prints what differs.
import subprocess, re, sys
def flat(read, f, d):
    out=[]; on=[True]
    for l in read(f).split('\n'):
        s=l.strip()
        if s.startswith('#if CURRENT_RENDERER'): on.append(on[-1]); continue
        if s.startswith('#if defined(LEAN) && !defined(PLAIN)'): on.append(on[-1] and 'LEAN' in d and 'PLAIN' not in d); continue
        if s.startswith('#ifdef') or s.startswith('#ifndef'): k=s.split()[1] in d; on.append(on[-1] and (k if s.startswith('#ifdef') else not k)); continue
        if s=='#else': x=on.pop(); on.append(on[-1] and not x); continue
        if s=='#endif': on.pop(); continue
        if not on[-1]: continue
        if s.startswith('#define'): d.add(s.split()[1]); continue
        if s.startswith('#include'): out+=flat(read,'shaders/'+s.split('"')[1],d); continue
        s=re.sub(r'//.*','',l).strip()
        if s: out+=[x.strip() for x in s.split(';') if x.strip()]
    return out
now=lambda f: open(f).read(); old=lambda f: subprocess.check_output(['git','show','7db5d71:'+f],text=True)
bad=0
for f in ['shaders/car.gdshader','shaders/car_in.gdshader','shaders/car_glass.gdshader','shaders/car_wheel.gdshader','shaders/car_one.gdshader']:
    a=flat(old,f,set()); b=flat(now,f,set())
    import difflib
    for l in difflib.unified_diff(a,b,lineterm='',n=0): print(l[:200]); bad+=1
print('PLAIN bad=%d'%bad); sys.exit(bad>0)
