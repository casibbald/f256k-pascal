"""Does each part of the compiler that takes turns use only itself and what is always there?   python tools/check_parts.py COMPILER.map COMPILER.asm

The parts lie at the same place, so a call from one straight into another would go astray, and the K2 would not say so.  Only the VISITs in
machines/f256k2/program/compiler.c, which are always there, may name what lies in a part: do_x leads to x, and x to x_."""
import re,sys
def main(map_,asm):
    where={}; size={}; same={'more':'func'}      # (in one block)
    for l in open(map_):
        m=re.match(r'(?:\w\w|--):([0-9a-f]+) - ([0-9a-f]+) : ([^,]+), (\w+):(\w+)',l)
        if m:
            s=m[5].rsplit('_',1)[0] if m[5].endswith(('_code','_data')) else ''; where.setdefault(m[3],set()).add(same.get(s,s)); size[s]=size.get(s,0)+int(m[2],16)-int(m[1],16)
    here=None; bad=0; seen=0
    for l in open(asm):
        m=re.match(r'([\w@.$]+):(?: ;|$)',l)
        if m and l[0]!='.' and m[1] in where: here=m[1]; continue
        m=re.match(r'(?:\w\w:)?[0-9a-f]{4} : .*; \(([\w@$]+)[.\s]',l)
        if not m or here is None or m[1] not in where: continue
        a,b=where[here],where[m[1]]; seen+=1
        if b!={''} and a!=b and not here.startswith(('do_','main')) and here+'_' not in where: bad+=1; print(f'{here} ({a}) uses {m[1]} ({b})')
    print('the parts of the compiler:',', '.join(f'{k or "always there"} {v}' for k,v in size.items()),f'bytes; {seen} uses looked at, {bad} wrong'); return bad>0 or seen<500
if __name__=='__main__': sys.exit(main(*sys.argv[1:]))
