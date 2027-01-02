"""The pieces of the run-time for programs that have none ({$BARE}):   python tools/make_bare.py OUT.bin OUT.h

Cuts the routines that the list in src/compiler/alone.c names out of src/run/65c02/core.s and text.s;  those in src/run/65c02/bare.s go before.  A piece is a routine, with all
that a branch leads to from there.  Then it is assembled three times, at other places, and what differs is what the compiler has to fill in.
  one byte: how many names; one: how many pieces;  for each name: its piece, and where in it (2 bytes);  for each piece: where it begins here (2 bytes)
  a piece: its length (2 bytes), how many addresses, for each: where in the piece (2 bytes), what piece (255: one of SPECIAL), and where in that (2 bytes);  the code"""
import os,re,sys
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0,R+'/tools')
import machine
from asm65 import Asm
SPECIAL='S_MAIN S_DATA S_TOP S_STACK S_BEHIND S_FAILED S_USER S_END'.split(); ALWAYS=['begin','nothing']
GOES=re.compile(r'(rts|rti|bra\s|jmp\s)',re.I); IF=re.compile(r'\b(?:b(?:pl|mi|vc|vs|cc|cs|ne|eq))\s+([a-z]\w*)\s*$'); WORD=re.compile(r'(?<![\w$@.])[A-Za-z_]\w*')
def chunks(file):
    """label -> its chunk; a chunk: the lines up to where nobody comes through any more and a new name follows"""
    out={}; values=[]; now=None; through=False
    for l in open(file):
        l=l.split(';')[0].rstrip() if "';'" not in l else l.rstrip()
        if not l.strip() or '.export' in l or '.org' in l: continue
        m=re.match(r'([A-Za-z_]\w*)\s*=',l)
        if m: values+=[l]*(not re.search(r'=\s*[a-z]',l)); continue
        m=re.match(r'([A-Za-z_]\w*):',l)
        if m:
            if not through: now=[]
            out[m[1]]=now
        if now is None: continue
        now.append(l); op=re.sub(r'^\s*@?\w*:','',l.split('\\')[-1]).strip(); through=not GOES.match(op) and not op.startswith(('.byte','.word','.res'))
        if not op or op in('.byte $24','.byte $2C'): through=True              # (those two skip what follows)
    return out,values
def main(out,head):
    names=[n.lower() for n in re.findall(r'RT_(\w+)',re.search(r'helpers\[\] = \{(.*?)\};',open(R+'/src/compiler/alone.c').read(),re.S)[1])]
    have={}; values=[]
    for f in('core','text','bare'): c,v=chunks(machine.run_file(f)); have.update(c); values+=v
    whole=lambda n: have[n]; words=lambda c: sorted({w for l in c for w in WORD.findall(re.sub(r"'.'|\"[^\"]*\"",'',l))})
    todo=ALWAYS+names; todo=list(dict.fromkeys(todo)); pieces=[]; at=lambda n: next((i for i,p in enumerate(pieces) if any(c is have[n] for c in p)),None)
    while todo:
        n=todo.pop(0)
        if n not in have: sys.exit(n+': there is no such routine')
        if at(n) is not None: continue
        p=[have[n]]; again=True
        while again:
            again=False
            for c in list(p):
                for l in c:
                    m=IF.search(l)
                    if m and m[1] in have and not any(have[m[1]] is q for q in p): p.append(have[m[1]]); again=True
        olds=[q for q in pieces if any(c is d for c in q for d in p)]
        for q in olds: p+=[c for c in q if not any(c is d for d in p)]; pieces.remove(q)
        pieces.append(p); todo+=[w for c in p for w in words(c) if w in have and w not in todo]
    order=lambda p: 0 if any(c is have['begin'] for c in p) else 1 if any(c is have['nothing'] for c in p) else 2
    pieces.sort(key=order); seen=set(); text=[]
    used=set().union(*(words(c) for p in pieces for c in p))
    for p in pieces:
        mine={n for n in have if any(have[n] is c for c in p)}; text.append('PIECE%d:'%len([t for t in text if t.startswith('PIECE')]))
        for c in p:
            for l in c:
                m=re.search(r'\bbra\s+([a-z]\w*)\s*$',l)
                text.append(l if not m or m[1] in mine else l[:m.start()]+'jmp '+m[1])
    text.append('PIECE%d:'%len(pieces))
    def made(at,special):
        t=['        .org %d'%at]+['%s = %d'%(n,special+2*i) for i,n in enumerate(SPECIAL)]+values+text; import tempfile
        with tempfile.NamedTemporaryFile('w',suffix='.s') as f: f.write('\n'.join(t)+'\n'); f.flush(); a=Asm(); return a.run([f.name]),a.sym
    a,sym=made(0x3000,0x8000); b,_=made(0x3101,0x8000); c,_=made(0x3000,0x8101); starts=[sym['PIECE%d'%i] for i in range(len(pieces)+1)]
    place=lambda v: next((i,v-starts[i]) for i in range(len(pieces)) if starts[i]<=v<starts[i+1])
    body=[]; i=0; fill=[[] for _ in pieces]; a=bytearray(a); word=lambda x,i: x[i]|x[i+1]<<8
    while i<len(a):
        if a[i]!=b[i] or a[i]!=c[i]:
            s=a[i]!=c[i]; d=(word(c if s else b,i)-word(a,i))&65535
            if d!=0x101: sys.exit('something at %04X that is no address'%(0x3000+i))
            p,o=place(0x3000+i); v=word(a,i); fill[p].append((o,255,(v-0x8000)//2) if s else (o,*place(v))); a[i]=a[i+1]=0; i+=2
        else: i+=1
    w=lambda v: v.to_bytes(2,'little'); first=2+3*len(names)+2*len(pieces); o=bytes([len(names),len(pieces)])
    for n in names: p,q=place(sym[n]); o+=bytes([p])+w(q)
    for i in range(len(pieces)):
        k=a[starts[i]-0x3000:starts[i+1]-0x3000]; f=b''.join(w(x)+bytes([y])+w(z) for x,y,z in fill[i]); body.append(w(len(k))+bytes([len(fill[i])])+f+k)
    for k in body: o+=w(first); first+=len(k)
    o+=b''.join(body); open(out,'wb').write(o); open(head,'w').write('/* made by tools/make_bare.py */\n'+''.join(','.join(map(str,o[i:i+24]))+',\n' for i in range(0,len(o),24)))
    print(f'{out}: {len(names)} names in {len(pieces)} pieces, {len(a)} bytes of code, {len(o)} in all; the longest {max(starts[i+1]-starts[i] for i in range(len(pieces)))}')
    return pieces,starts,sym,fill
if __name__=='__main__': main(*sys.argv[1:])
