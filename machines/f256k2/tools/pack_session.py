"""Pascal for Forge's editor, in one file:   python machines/f256k2/tools/pack_session.py RUN.bin RUN.h COMPILER.pgz WORDS.bin SESSION.s MESSAGES.txt MESSAGES_BG.txt OUT

The file: "K2P4", then pieces: the language that needs it (0: all, 1: English, 2: Bulgarian), which part of the memory (blocks of 64 KB: 5 is block 40 to 47), where in it,
how long it is, itself; 255 at the end.  Numbers are two bytes, the low one first.  program/session.s says what is where."""
import os,re,subprocess,sys,tempfile
from pack import WORDS,compiler_at,pieces
run,head,compiler,words,session,english,bulgarian,out=sys.argv[1:]
names=re.findall(r'#define RT_(\w+) (0x\w+)',open(head).read()); at={k:int(v,16) for k,v in names}
low,*others=pieces(run,head)
used=set(re.findall(r'[A-Z_0-9]{2,}',open(session).read()))
with tempfile.TemporaryDirectory() as d:
    with open(d+'/names.s','w') as f: f.write(''.join('%s = $%s\n'%(k,v[2:]) for k,v in names if k in used))
    subprocess.run([sys.executable,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','..','tools','asm65.py'),'-o',d+'/s.bin','-H',d+'/s.h',d+'/names.s',session],check=True,stdout=subprocess.DEVNULL)
    code=bytearray(open(d+'/s.bin','rb').read())
BLOCK=8192; SESSION=44*BLOCK; START=0xA700-0xA000
def font(t): return bytes(ord(c)-0x410+192 if 0x410<=ord(c)<=0x44F else ord(c) if 32<=ord(c)<127 else sys.exit('the font has no '+c) for c in t)
def sentences(p):
    o=b''; lists=[0]
    for l in open(p,encoding='utf-8'):
        l=l.rstrip('\n')
        if l=='--': lists.append(len(o))
        elif l and l[0]!='#': k,t=l.split(' ',1); t=re.sub(' +',' ',t); assert len(t)<=72,t; o+=bytes([int(k)])+font(t)+b'\0'
    return o,lists
o=b'K2P4'
def piece(language,where,b):
    global o
    assert where>>16==where+len(b)-1>>16; o+=bytes([language,where>>16])+(where&0xFFFF).to_bytes(2,'little')+len(b).to_bytes(2,'little')+b
w=open(words,'rb').read(); assert len(w)<=0x900
for a,b in compiler_at(compiler): piece(0,a,b)
piece(0,WORDS*BLOCK,w); [piece(0,*x) for x in others]; piece(0,SESSION+BLOCK+at['START'],low[1]); most=0
for i,p in enumerate((english,bulgarian),1):
    b,lists=sentences(p); first=0xA700+len(code); c=bytearray(code); k=lists[1]        # those for a program that runs stand before all, at $A000
    for n,x in enumerate(lists): c[14+2*n:16+2*n]=(first+x if x<k else 0xA000+x-k).to_bytes(2,'little')
    piece(i,SESSION+START,bytes(c)+b[:k]); piece(i,SESSION,b[k:]); assert len(b)-k<=START; most=max(most,first+k); assert most<=0xC000,hex(most)
o+=b'\xff'; open(out,'wb').write(o); print(out+':',len(o),'bytes; the sentences go up to $%04X'%most)
