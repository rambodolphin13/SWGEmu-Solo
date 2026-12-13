"""CU/NGE gap re-check 2026-12-13: every NGE template missing on 12-12 against today's client chain and the
pending TREs. Writes the per-template CSV next to the 12-12 one."""
import csv, collections, sys, json
from pathlib import Path
sys.path.insert(0, r'C:/Users/natex/Desktop/SWGEmu/DevKit')
from swgkit import context
from swgkit.tre import TreArchive
DOC = Path(r'C:/Users/natex/Desktop/SWGEmu/SWGEmu-Solo/docs/cu-nge')
KIT = Path(r'C:/Users/natex/Desktop/SWGEmu/DevKit')
rows = list(csv.DictReader(open(DOC / 'nge-object-gap-1212.csv', encoding='utf-8')))
client = context.client()
lib = context.library()
pending = {m: TreArchive(KIT / 'mods' / m / f'{m}.tre') for m in
           ('nge_stage', 'nge_tusken_relics', 'nge_collections1', 'nge_collections2', 'nge_collections3',
            'nge_collections4', 'solo_commands')}
out = []
for r in rows:
    if r['in_client'] == 'True':
        continue
    p = r['shared']
    if client.where(p):
        st = 'live_since_1212'
    else:
        pm = next((m for m, a in pending.items() if p in a.by_path), None)
        st = f'pending:{pm}' if pm else 'missing'
    lw = lib.where(p) if st == 'missing' else None
    out.append(dict(r, status_1213=st, in_library=bool(lw), library_src=(lw.winner.file if lw else '')))
with open(DOC / 'nge-object-gap-1213.csv', 'w', newline='', encoding='utf-8') as f:
    w = csv.DictWriter(f, fieldnames=list(out[0].keys()))
    w.writeheader(); w.writerows(out)
c = collections.Counter((r['category'], r['status_1213'].split(':')[0]) for r in out)
cats = sorted({r['category'] for r in out})
print('category live pending missing missing_complete_assets missing_in_library')
for k in cats:
    miss = [r for r in out if r['category'] == k and r['status_1213'] == 'missing']
    print(k, c[(k, 'live_since_1212')], c[(k, 'pending')], c[(k, 'missing')],
          sum(r['assets_1212'] == 'complete' for r in miss), sum(r['in_library'] for r in miss))
pc = collections.Counter(r['status_1213'] for r in out if r['status_1213'].startswith('pending'))
print(pc)
# group missing by folder
g = collections.Counter()
gc = collections.Counter()
for r in out:
    if r['status_1213'] != 'missing':
        continue
    parts = r['shared'].split('/')
    key = (r['category'], '/'.join(parts[1:4]) if len(parts) > 4 else '/'.join(parts[1:-1]))
    g[key] += 1
    gc[key] += r['assets_1212'] == 'complete'

for (cat, folder), n in g.most_common(70):
    print(f'{cat:16} {folder:55} {n:5} complete={gc[(cat, folder)]}')
