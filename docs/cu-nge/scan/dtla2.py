import sys, collections
sys.path.insert(0,'C:/Users/natex/Desktop/SWGEmu/DevKit')
from swgkit import context
from swgkit.formats import parse_iff
def nodes(c, pre=''):
    for k in c.children:
        name = k.tag+(' '+k.form_type if k.form_type else '')
        p = pre+'/'+name
        yield p, (None if k.form_type else len(k.data))
        yield from nodes(k, p)
def collect(view, paths, ver):
    c=collections.Counter(); sizes=collections.defaultdict(collections.Counter); n=0; ex={}
    for p in paths:
        try: r=parse_iff(view.read(p))
        except Exception: continue
        s=set()
        for path,sz in nodes(r):
            if f'FORM {ver}' not in path.split('/')[2:3][0] if len(path.split('/'))>2 else True: pass
            path=path.replace('FORM '+ver,'FORM V')
            s.add(path)
            if sz is not None and not path.endswith('CHLD') and 'HPNT' not in path: sizes[path][sz]+=1
        if f'/FORM DTLA/FORM {ver}' not in ''.join(s).replace('FORM V','FORM '+ver): continue
        n+=1
        for x in s: c[x]+=1; ex.setdefault(x,p)
    return n,c,sizes,ex
cli=context.client(); lib=context.library()
cp=[p for p in cli.all_paths() if p.endswith('.lod')]
lp=[p for p,r in lib.all_paths().items() if p.endswith('.lod') and r.winner.file.startswith('swgsource/')]
n7,c7,s7,e7=collect(cli,cp,'0007'); n8,c8,s8,e8=collect(lib,lp,'0008')
print(n7,n8)
allp=sorted(set(c7)|set(c8))
for p in allp:
    a=c7[p]/max(n7,1); b=c8[p]/max(n8,1)
    if abs(a-b)>0.02 or (c7[p]==0)!=(c8[p]==0):
        print(f'{a:6.2f} {b:6.2f} {p}   e.g. {e8.get(p) or e7.get(p)}')
for p in sorted(set(s7)|set(s8)):
    if set(s7[p])!=set(s8[p]) and len(s7[p])<6 and len(s8[p])<6: print('SIZES', p, dict(s7[p]), dict(s8[p]))
