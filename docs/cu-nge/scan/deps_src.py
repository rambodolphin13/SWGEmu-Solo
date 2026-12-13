import sys, json, csv, re, time
from pathlib import Path
sys.path.insert(0, 'C:/Users/natex/Desktop/SWGEmu/DevKit')
import tocread
from swgkit.mounts import Mount, MountSet, MountView, TreIndex
from swgkit import audit
SRC = Path('C:/Users/natex/Documents/New project/asset-reference/SWGSource-Client-v3.0/extracted/SWGSource Client v3.0')
files = sorted(SRC.glob('*.tre'), key=lambda p: p.name.lower(), reverse=True)
v = MountView(MountSet('swgsource', 'library', [Mount(p.name, p, i, source='swgsource') for i, p in enumerate(files)]),
              TreIndex(Path('swgsource_index.sqlite3')))
prev = json.load(open(sys.argv[1])) if len(sys.argv) < 3 else {}
roots = list(prev) if len(sys.argv) < 3 else [r['shared'] for r in csv.DictReader(open(sys.argv[2])) if r['in_client']=='False' and re.search(sys.argv[3], r['shared'])]
out = {}
t0=time.time()
for i, k in enumerate(roots):
    res = audit.dependencies(v, k)
    out[k] = {'found': len(res['found']), 'missing': res['missing']}
    if i % 100 == 0: print(i, len(roots), round(time.time()-t0), file=sys.stderr)
json.dump(out, open(sys.argv[-1] if len(sys.argv) > 4 else 'deps_src_out.json', 'w'), indent=1)
ok = sum(1 for x in out.values() if not x['missing'])
print(f'{len(out)} traced against SWG Source, {ok} complete')
for k, x in out.items():
    if x['missing']: print('MISS', k.split('/')[-1], x['missing'][:3])
