"""CU/NGE gap re-check 2026-12-15 (Claude; owner: "refresh the missing-content report"): every NGE template missing
on 12-12 against today's live client chain (the 9 solo_* layers). Writes nge-object-gap-1215.csv and prints a summary
by category and, for what is still missing, by folder and asset status."""
import csv, collections, sys
from pathlib import Path
sys.path.insert(0, r'C:/Users/natex/Desktop/SWGEmu/DevKit')
from swgkit import context
DOC = Path(r'C:/Users/natex/Desktop/SWGEmu/SWGEmu-Solo/docs/cu-nge')
rows = [r for r in csv.DictReader(open(DOC / 'nge-object-gap-1212.csv', encoding='utf-8')) if r['in_client'] != 'True']
client = context.client()
out = []
for r in rows:
    w = client.where(r['shared'])
    out.append(dict(r, status_1215='live' if w else 'missing', live_in=(w.winner.file if w else '')))
with open(DOC / 'nge-object-gap-1215.csv', 'w', newline='', encoding='utf-8') as f:
    wr = csv.DictWriter(f, fieldnames=list(out[0].keys())); wr.writeheader(); wr.writerows(out)
print('missing on 12-12:', len(out), '| live now:', sum(r['status_1215'] == 'live' for r in out),
      '| still missing:', sum(r['status_1215'] == 'missing' for r in out))
print('\ncategory: live now / still missing (assets complete in SWG Source)')
for k in sorted({r['category'] for r in out}):
    l = sum(r['category'] == k and r['status_1215'] == 'live' for r in out)
    m = [r for r in out if r['category'] == k and r['status_1215'] == 'missing']
    print(f'  {k:14} {l:5} / {len(m):5} ({sum(r["assets_1212"] == "complete" for r in m)})')
miss = [r for r in out if r['status_1215'] == 'missing']
print('\nasset status of what is still missing:', collections.Counter(r['assets_1212'] or '(not traced)' for r in miss).most_common())
fold = collections.Counter('/'.join(r['shared'].split('/')[:4]) for r in miss)
print('\nstill missing, top folders:')
for k, v in fold.most_common(45):
    c = sum(1 for r in miss if r['shared'].startswith(k + '/') and r['assets_1212'] == 'complete')
    print(f'  {v:5} ({c:5} complete)  {k}')
