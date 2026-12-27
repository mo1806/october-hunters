"""Run the GPU test once per driver setting and judge the picture itself."""
import os, re, struct, subprocess, sys, time
G = os.path.expanduser('~/Games/tools/godot/Godot.app/Contents/MacOS/Godot')
P = os.path.expanduser('~/Games/OctoberHunters')
U = os.path.expanduser('~/Library/Application Support/Godot/app_userdata/October Hunters')
S = '/private/tmp/claude-501/s/204728460007/scratchpad/fx'
def px(png, tag):
    b = f'{S}/{tag}.bmp'
    subprocess.run(['sips', '-s', 'format', 'bmp', '-z', '54', '96', png, '--out', b], capture_output=True)
    d = open(b, 'rb').read(); off = struct.unpack('<I', d[10:14])[0]
    w, h = struct.unpack('<ii', d[18:26]); bpp = struct.unpack('<H', d[28:30])[0] // 8
    st = (w * bpp + 3) // 4 * 4
    def at(x, y):
        r = (abs(h) - 1 - y) if h > 0 else y
        o = off + r * st + x * bpp; return d[o + 2], d[o + 1], d[o]
    return at(48, 6), at(44, 48)
fx = sys.argv[1].split(',')
for spec in sys.argv[2:]:
    env = dict(os.environ); tag = re.sub(r'\W+', '_', spec) or 'default'
    env.update(kv.split('=') for kv in spec.split(',') if '=' in kv)
    t0 = time.time()
    p = subprocess.Popen([G, '--path', P, '--rendering-driver', 'vulkan', 'res://dev/gpu_test.tscn', '--'] + fx,
                         stdout=subprocess.PIPE, stderr=subprocess.STDOUT, env=env)
    try: out = p.communicate(timeout=14)[0]; st = 'ok'
    except subprocess.TimeoutExpired: p.kill(); out = p.communicate()[0]; st = 'HUNG'
    out = out.decode('utf8', 'replace'); open(f'{S}/{tag}.log', 'w').write(out)
    png = f"{U}/gpu_{'_'.join(fx)}.png"; r = 'no new picture'
    if os.path.exists(png) and os.path.getmtime(png) > t0:
        sky, road = px(png, tag); r = f'sky {sky} road {road}'
        subprocess.run(['sips', '-Z', '1000', png, '--out', f'{S}/{tag}.png'], capture_output=True)
    print(f"{spec or 'default':48} {st:5} fails {out.count('VkResult error'):3} sampler {out.count('not a sampler'):3} {r}", flush=True)
