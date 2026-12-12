"""Trace each still-missing NGE template's files against DevKit's library view (MTG + SWG Source). Claude 12-12."""
import sys, json, time
sys.path.insert(0, 'C:/Users/natex/Desktop/SWGEmu/DevKit')
from swgkit import context, audit
G = 'C:/Users/natex/AppData/Local/Temp/claude/s/690165921399/scratchpad/gap/'
roots = list(json.load(open(G + 'roots.json')))
v = context.library(); out = {}; t0 = time.time()
for i, k in enumerate(roots):
    try:
        res = audit.dependencies(v, k); out[k] = {'found': len(res['found']), 'missing': res['missing']}
    except Exception as e:
        out[k] = {'found': 0, 'missing': ['ERROR ' + str(e)[:80]]}
    if i % 200 == 0: print(i, len(roots), round(time.time() - t0), flush=True)
json.dump(out, open(G + 'trace.json', 'w'), indent=1)
print(len(out), 'traced,', sum(1 for x in out.values() if not x['missing']), 'complete')
