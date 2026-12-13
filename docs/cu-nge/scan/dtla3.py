import sys, collections
sys.path.insert(0,'C:/Users/natex/Desktop/SWGEmu/DevKit')
from swgkit import context
from swgkit.formats import parse_iff
cli=context.client(); lib=context.library()
ca=cli.all_paths(); la=lib.all_paths()
both=[]
for p in ca:
    if not p.endswith('.lod'): continue
    for m in [la[p].winner]+la[p].shadows if p in la else []:
        if m.file.startswith('swgsource/'):
            d=lib.read(p,m)
            if b'0008' in d[:24]: both.append((p,cli.read(p),d))
            break
print('pairs',len(both))
def flat(c,pre=''):
    for k in c.children:
        n=pre+'/'+k.tag+(' '+k.form_type if k.form_type else '')
        if k.form_type: yield n,None; yield from flat(k,n)
        else: yield n,k.data
same=0; diffs=collections.Counter(); ex={}
for p,a,b in both:
    if a[:12]!=b[:12] and False: pass
    b2=b.replace(b'FORM',b'FORM')  # noop
    fa=[(n.replace('0007','V'),d) for n,d in flat(parse_iff(a))]
    fb=[(n.replace('0008','V'),d) for n,d in flat(parse_iff(b))]
    if fa==fb: same+=1; continue
    na=[n for n,_ in fa]; nb=[n for n,_ in fb]
    if na!=nb: diffs['structure']+=1; ex.setdefault('structure',p); continue
    for (n,da),(_,db) in zip(fa,fb):
        if da!=db: diffs[n]+=1; ex.setdefault(n,(p,da[:40],db[:40]))
print('identical apart from version:', same)
for k,v in diffs.most_common(): print(v,k,ex[k])
import difflib
k=0
for p,a,b in both:
    fa=[n.replace('0007','V') for n,_ in flat(parse_iff(a))]; fb=[n.replace('0008','V') for n,_ in flat(parse_iff(b))]
    if fa!=fb:
        d=[l for l in difflib.unified_diff(fa,fb,lineterm='',n=0) if l[:1] in '+-' and not l.startswith(('+++','---'))]
        print(p, d[:6]); k+=1
        if k>8: break
