import sys, collections
sys.path.insert(0,'C:/Users/natex/Desktop/SWGEmu/DevKit')
from swgkit import context
from swgkit.formats import parse_iff
def shape(data):
    r=parse_iff(data)
    v=r.children[0]
    while v.form_type=='DTLA': v=v.children[0]
    kids=[]
    for c in v.children:
        if c.tag=='FORM':
            kids.append('F:'+c.form_type)
        else: kids.append(c.tag+'(%d)'%len(c.data) if c.tag in ('INFO','PIVT') else c.tag)
    return v.form_type, kids
def summarize(view, paths, n=4000):
    c=collections.Counter(); ex={}
    for p in paths[:n]:
        try: ver,k=shape(view.read(p))
        except Exception as e: c['ERR '+str(e)[:40]]+=1; continue
        key=ver+' '+' '.join(x if not x.startswith('INFO') else 'INFO*' for x in k)
        c[key]+=1; ex.setdefault(key,p)
        for x in k:
            if x.startswith('INFO'): c[ver+' infosize '+x]+=1
    for k,v in c.most_common(30): print(f'{v:5} {k}   {ex.get(k,"")}')
cli=context.client(); lib=context.library()
print('== client'); summarize(cli, [p for p in cli.all_paths() if p.endswith('.lod')])
print('== library 0008'); 
lp=[p for p,r in lib.all_paths().items() if p.endswith('.lod') and r.winner.file.startswith('swgsource/')]
summarize(lib, lp, 3000)
