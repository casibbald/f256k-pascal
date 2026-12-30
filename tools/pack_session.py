"""Pascal for Forge's editor, in one file:   python tools/pack_session.py RUN.bin RUN.h COMPILER.pgz WORDS.bin SESSION.s MESSAGES.txt MESSAGES_BG.txt OUT

The file: "K2P1", then pieces: the language that needs it (0: all, 1: English, 2: Bulgarian), where it goes (counted from block 40), how long it is, itself; 255 at the end.
Numbers are two bytes, the low one first.  src/k2/session.s says what is where."""
import os,re,subprocess,sys,tempfile
from pack import pgz
run,head,compiler,words,session,english,bulgarian,out=sys.argv[1:]
names=re.findall(r'#define RT_(\w+) (0x\w+)',open(head).read()); at={k:int(v,16) for k,v in names}
r=open(run,'rb').read(); n=0x2000-at['START']; tail=r[n:]; assert at['END']<=0x2600
used=set(re.findall(r'[A-Z_0-9]{2,}',open(session).read()))
with tempfile.TemporaryDirectory() as d:
    with open(d+'/names.s','w') as f: f.write(''.join('%s = $%s\n'%(k,v[2:]) for k,v in names if k in used))
    subprocess.run([sys.executable,os.path.join(os.path.dirname(os.path.abspath(__file__)),'asm65.py'),'-o',d+'/s.bin','-H',d+'/s.h',d+'/names.s',session],check=True,stdout=subprocess.DEVNULL)
    code=bytearray(open(d+'/s.bin','rb').read())
BLOCK=8192; SESSION=4*BLOCK; START=0xAE00-0xA000
def font(t): return bytes(ord(c)-0x410+192 if 0x410<=ord(c)<=0x44F else ord(c) if 32<=ord(c)<127 else sys.exit('the font has no '+c) for c in t)
def sentences(p):
    o=b''; lists=[0]
    for l in open(p,encoding='utf-8'):
        l=l.rstrip('\n')
        if l=='--': lists.append(len(o))
        elif l and l[0]!='#': k,t=l.split(' ',1); t=re.sub(' +',' ',t); assert len(t)<=72,t; o+=bytes([int(k)])+font(t)+b'\0'
    return o,lists
o=b'K2P1'
def piece(language,where,b):
    global o
    o+=bytes([language])+where.to_bytes(2,'little')+len(b).to_bytes(2,'little')+b
w=open(words,'rb').read(); assert len(w)<=0x800 and len(tail)<=0x600
for a,b in pgz(compiler):
    if b: piece(0,a-0x2000,b)
piece(0,SESSION,w); piece(0,SESSION+0x800,tail); piece(0,SESSION+BLOCK+at['START'],r[:n]); most=0
for i,p in enumerate((english,bulgarian),1):
    b,lists=sentences(p); first=0xAE00+len(code); c=bytearray(code)
    for k,x in enumerate(lists): c[14+2*k:16+2*k]=(first+x).to_bytes(2,'little')
    piece(i,SESSION+START,bytes(c)+b); most=max(most,first+len(b)); assert most<=0xC000,hex(most)
o+=b'\xff'; open(out,'wb').write(o); print(out+':',len(o),'bytes; the sentences go up to $%04X'%most)
