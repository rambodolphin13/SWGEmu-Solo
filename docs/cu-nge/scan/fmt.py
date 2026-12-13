import sys, json, csv, re, collections, random
from pathlib import Path
import tocread
sys.path.insert(0, 'C:/Users/natex/Desktop/SWGEmu/DevKit')
from swgkit.mounts import Mount, MountSet, MountView, TreIndex
from swgkit import audit, context
SRC = tocread.SRC
files = sorted(SRC.glob('*.tre'), key=lambda p: p.name.lower(), reverse=True)
src = MountView(MountSet('swgsource','library',[Mount(p.name,p,i,source='s') for i,p in enumerate(files)]), TreIndex(Path('swgsource_index.sqlite3')))
cli = context.view('client')
def tag(data):
    if data[:4]!=b'FORM': return data[:4].decode('latin-1','replace')
    t=data[8:12].decode('latin-1')
    v=data[20:24].decode('latin-1') if data[12:16]==b'FORM' else data[12:16].decode('latin-1')
    v=''.join(c if c.isprintable() and ord(c)<128 else '?' for c in v)
    return t+' '+v
# client versions by type (sample)
cv=collections.defaultdict(collections.Counter)
allc=list(cli.all_paths())
random.seed(1)
byext=collections.defaultdict(list)
for p in allc: byext[p.rsplit('.',1)[-1]].append(p)
for ext,ps in byext.items():
    if ext not in ('sat','mgn','skt','sht','lmg','apt','msh','lod','pob','cdf','iff','ans','lat','dds','eft','cmp','flr'): continue
    for p in random.sample(ps,min(150,len(ps))):
        try: cv[ext][tag(cli.read(p))]+=1
        except Exception as e: pass
roots=[r['shared'] for r in csv.DictReader(open('nge_object_gap.csv')) if r['in_client']=='False' and re.search(sys.argv[1], r['shared'])]
nv=collections.defaultdict(collections.Counter); seen=set(); ex={}
for r in roots:
    res=audit.dependencies(src,r)
    for p in res['found']:
        if p in seen or p in allc: continue
        seen.add(p); ext=p.rsplit('.',1)[-1]
        try: t=tag(src.read(p))
        except Exception as e: t='ERR'
        nv[ext][t]+=1; ex.setdefault((ext,t),p)
for ext in sorted(nv):
    for t,n in nv[ext].most_common():
        ok = t in cv.get(ext,{})
        print(f'{ext:5} {t:12} {n:5}  {"client reads" if ok else "NOT SEEN IN CLIENT"}  e.g. {ex[(ext,t)]}')
print('client versions:', {e:dict(c) for e,c in cv.items() if e in ('sat','mgn','skt','sht','lmg','iff','msh','pob')})
