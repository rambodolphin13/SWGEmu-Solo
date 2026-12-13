"""Item-level CU/NGE gap scan.
NGE list = object templates named in the final NGE client .toc files (Dec 2011).
Compared with: our client's loaded TREs, the MTG library TREs, and server Lua templates."""
import sys, struct, re, os, json, csv, collections
from pathlib import Path
ROOT = Path('C:/Users/natex/Desktop/SWGEmu')
sys.path.insert(0, str(ROOT / 'DevKit'))
from swgkit.tre import TreArchive
from swgkit.mounts import client_mounts

def toc_names(p):
    b = Path(p).read_bytes()
    assert b[:8] == b' COT1000', b[:8]
    comp, nfiles, toc_size, name_size, name_unc, ntre, tre_block = struct.unpack_from('<BxxxIIIIII', b, 8)
    assert comp == 0
    start = 8 + 4 * 7 + tre_block + toc_size
    names = b[start:start + name_unc]
    return {n.decode('latin-1') for n in names.split(b'\0') if n}

nge = set()
for f in (ROOT / 'Reference Library/client-data/NGE Client 0.0.203.189 Dec 15th 2011').glob('sku*_client.toc'):
    nge |= toc_names(f)
print('nge files', len(nge), file=sys.stderr)

ms = client_mounts(ROOT / 'StarWarsGalaxies')
client = set(); loaded = []
for m in ms.present():
    loaded.append(m.path.name)
    client |= set(TreArchive(m.path).by_path)
mtg = set()
for p in sorted((ROOT / 'SWGSPProject/tre').glob('mtg_*.tre')):
    mtg |= set(TreArchive(p).by_path)
print('client tres', loaded, file=sys.stderr)

# server lua templates
srv = {}
for base in [ROOT / 'SWGEmu-Solo/MMOCoreORB/bin/scripts/object', ROOT / 'SWGEmu-Solo/MMOCoreORB/bin/scripts/custom_scripts/object']:
    if not base.exists():
        continue
    for lua in base.rglob('*.lua'):
        rel = lua.relative_to(base).as_posix()
        parts = rel.split('/')
        if parts[0] in ('post14_houses',):
            parts = parts[1:]
        srv['object/' + '/'.join(parts)[:-4]] = str(lua)
print('server lua', len(srv), file=sys.stderr)

# where are server iff paths referenced (loot, schematics, vendors, deeds)?
refs = collections.Counter()
iffre = re.compile(r'object/[a-z0-9_/]+\.iff')
for lua in (ROOT / 'SWGEmu-Solo/MMOCoreORB/bin/scripts').rglob('*.lua'):
    try:
        t = lua.read_text('latin-1')
    except Exception:
        continue
    for m in set(iffre.findall(t)):
        refs[m] += 1

CATS = [
    ('house', r'^object/building/player/'),
    ('house_deed', r'^object/tangible/deed/(player_house_deed|guild_deed|city_deed)/'),
    ('vehicle', r'^object/(mobile/vehicle|intangible/vehicle)/'),
    ('vehicle_deed', r'^object/tangible/deed/vehicle_deed/'),
    ('pet_droid_deed', r'^object/tangible/deed/(pet_deed|droid_deed)/'),
    ('other_deed', r'^object/tangible/deed/'),
    ('furniture_decor', r'^object/tangible/(furniture|painting|loot/(loot_schematic|creature_loot|misc)|item)/'),
    ('wearable', r'^object/tangible/wearables/(?!armor)'),
    ('armor', r'^object/tangible/wearables/armor/'),
    ('weapon', r'^object/weapon/'),
    ('ship', r'^object/(ship|intangible/ship)/'),
    ('ship_component', r'^object/tangible/ship/'),
    ('tcg', r'^object/tangible/tcg/'),
    ('schematic', r'^object/draft_schematic/'),
    ('creature_npc', r'^object/mobile/'),
    ('other_tangible', r'^object/tangible/'),
]
def cat(p):
    for c, r in CATS:
        if re.match(r, p):
            return c
    return 'other'

rows = []
for p in sorted(nge):
    if not (p.startswith('object/') and p.endswith('.iff')):
        continue
    name = p.rsplit('/', 1)[1]
    if not name.startswith('shared_'):
        continue
    if 'base/' in p or name.startswith('shared_base'):
        continue
    server_iff = p.replace('/shared_', '/', 1) if '/shared_' in p else p
    # only replace the last occurrence
    d, n = p.rsplit('/', 1)
    server_iff = d + '/' + n[len('shared_'):]
    key = server_iff[:-4]
    rows.append(dict(category=cat(p), shared=p, in_client=p in client, in_mtg=p in mtg,
                     server_lua=key in srv, refs=refs.get(server_iff, 0)))

out = Path(sys.argv[1])
with open(out / 'nge_object_gap.csv', 'w', newline='') as fh:
    w = csv.DictWriter(fh, fieldnames=list(rows[0]))
    w.writeheader(); w.writerows(rows)

summ = collections.defaultdict(collections.Counter)
for r in rows:
    s = summ[r['category']]
    s['nge'] += 1
    if r['in_client']: s['in_client'] += 1
    else:
        s['missing_client'] += 1
        if r['in_mtg']: s['missing_client_in_mtg'] += 1
    if r['server_lua']: s['server_lua'] += 1
    if r['in_client'] and not r['server_lua']: s['client_only_no_server'] += 1
    if r['server_lua'] and r['refs'] == 0: s['server_unreferenced'] += 1
print(json.dumps(summ, indent=1))
