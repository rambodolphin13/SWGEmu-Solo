import struct, sys
from pathlib import Path
sys.path.insert(0, 'C:/Users/natex/Desktop/SWGEmu/DevKit')
from swgkit import tre as T
SRC = Path('C:/Users/natex/Documents/New project/asset-reference/SWGSource-Client-v3.0/extracted/SWGSource Client v3.0')
def parse_toc(p):
    b = Path(p).read_bytes()
    comp, nfiles, toc_size, name_size, name_unc, ntre, tre_block = struct.unpack_from('<BxxxIIIIII', b, 8)
    pos = 36
    tres = b[pos:pos+tre_block].split(b'\0')[:ntre]; pos += tre_block
    toc = b[pos:pos+toc_size]; pos += toc_size
    names = b[pos:pos+name_unc]
    out = []
    noff = 0
    for i in range(nfiles):
        c, _, ti, crc, nlen, off, ln, cln = struct.unpack_from('<BBHIIiii', toc, i*24)
        name = names[noff:noff + nlen].decode('latin-1'); noff += nlen + 1
        out.append((tres[ti].decode(), name, c, crc, off, ln, cln))
    return out
BY_TRE = {}
for t in sorted(SRC.glob('sku*_client.toc')):
    for tre, name, c, crc, off, ln, cln in parse_toc(t):
        BY_TRE.setdefault(tre.lower(), {})[name] = T.TreEntry(name, crc, ln, off, c, cln)
_orig = T.TreArchive._read_toc
def _read_toc(self):
    _orig(self)
    if not self.entries and self.path.name.lower() in BY_TRE:
        self.by_path = dict(BY_TRE[self.path.name.lower()]); self.entries = list(self.by_path.values()); self.problems = []
T.TreArchive._read_toc = _read_toc
if __name__ == '__main__':
    e = parse_toc(SRC/'sku0_client.toc')[:3]; print(e)
    print('crc ok?', all(T.swg_crc(n)==crc for _,n,_,crc,*_ in parse_toc(SRC/'sku0_client.toc')[:1000]))
    from collections import Counter; print(Counter(x[2] for x in parse_toc(SRC/'sku0_client.toc')))
    a = T.TreArchive(SRC/'patch_19_client_00.tre'); print(len(a.entries))
    k=[e for e in a.entries if e.path.endswith('.skt')][0]; d=a.read(k); print(k.path, len(d), d[:12])
