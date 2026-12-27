"""Downloads the CC0 Poly Haven files the game uses into assets/. Skips files already there."""
import json, os, sys, urllib.request, hashlib, concurrent.futures as c
R = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'assets')
H = {'User-Agent': 'generic-asset-client/1.0'}
TEX = {'asphalt_pit_lane': '4k', 'aerial_asphalt_01': '2k', 'dense_sand': '4k', 'concrete_wall_008': '4k', 'concrete_wall_009': '2k', 'concrete_pavement': '2k'}
MOD = {'concrete_road_barrier': '2k', 'tree_small_02': '1k', 'jacaranda_tree': '1k', 'wild_rooibos_bush': '1k', 'shrub_04': '1k', 'sand_rocks_small_01': '1k'}
HDR = {'qwantani_late_afternoon_puresky': '4k'}
def get(u): return urllib.request.urlopen(urllib.request.Request(u, headers=H), timeout=80).read()
def save(job):
    u, p, md5 = job
    if os.path.exists(p): return 0
    b = get(u)
    if md5 and hashlib.md5(b).hexdigest() != md5: return f'BAD {p}'
    os.makedirs(os.path.dirname(p), exist_ok=True); open(p, 'wb').write(b); return len(b)
def safe(base, rel):
    p = os.path.normpath(os.path.join(base, rel)); assert p.startswith(base + os.sep), rel; return p
jobs = []
for i, r in TEX.items():
    f = json.loads(get(f'https://api.polyhaven.com/files/{i}'))
    for m, s in (('Diffuse', 'diff'), ('nor_gl', 'nor'), ('arm', 'arm'), ('Displacement', 'disp')):
        if m in f: x = f[m][r]['jpg']; jobs.append((x['url'], f'{R}/tex/{i}_{s}.jpg', x['md5']))
for i, r in MOD.items():
    x = json.loads(get(f'https://api.polyhaven.com/files/{i}'))['gltf'][r]['gltf']; b = f'{R}/models/{i}'
    jobs.append((x['url'], f'{b}/{i}.gltf', x['md5'])); jobs += [(v['url'], safe(b, k), v['md5']) for k, v in x['include'].items()]
for i, r in HDR.items():
    x = json.loads(get(f'https://api.polyhaven.com/files/{i}'))['hdri'][r]['hdr']; jobs.append((x['url'], f'{R}/sky/{i}.hdr', x['md5']))
with c.ThreadPoolExecutor(8) as ex: res = list(ex.map(save, jobs))
print(len(jobs), 'files', round(sum(x for x in res if isinstance(x, int)) / 1e6), 'MB', [x for x in res if not isinstance(x, int)])
