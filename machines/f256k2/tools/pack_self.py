"""The compiler in its own language as a program for the K2:   python machines/f256k2/tools/pack_self.py OUT.pgz      or any other one:   ... OUT.pgz PROGRAM.pas

It is compiled by the one on this computer, tight.  Beside its code and the run-time, two tables go to where self/outside.pas and self/pascal.pas look for them:
the words that it knows, and the sentences that say what is wrong.
A program with {$BARE} has no run-time beside it: OUT.pgz, or OUT.bin for its plain bytes from $CODE on."""
import ctypes,os,shutil,sys,tempfile
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','..')); sys.path[:0]=[R+'/tests',R+'/tools',os.path.dirname(os.path.abspath(__file__))]
import pas
from pack import pieces
WORDS,SENTENCES=52,8; TAKEN={8,9,10,32,33,34,35,36,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60,61}    # blocks that it needs for something else
def sentences():
    o=b''
    for l in open(R+'/src/compiler/messages.txt',encoding='utf8'):
        l=l.rstrip('\n')
        if l=='--': break
        if l and l[0]!='#': n,t=l.split(' ',1); o+=bytes([int(n)])+t.encode('ascii')+b'\0'
    o+=b'\0'; assert len(o)<=8192; return o
def alone(out,code):
    w=lambda n: ctypes.c_uint16.in_dll(L,n).value; L=sys.modules['pas'].L; at=w('bare_base'); three=lambda v: v.to_bytes(3,'little')
    if out.endswith('.bin'): o=code
    else:
        if at>=0xC000: sys.exit(f'The K2 cannot start a program at ${at:04X} by itself, its own kernel is there: make a .bin')
        vectors=b''.join(x.to_bytes(2,'little') for x in(ctypes.c_uint16*3).in_dll(L,'bare_vector')); o=b'Z'+three(at)+three(len(code))+code
        if ctypes.c_uint8.in_dll(L,'bare_vectors').value: o+=three(0xFFFA)+three(6)+vectors
        o+=three(at)+three(0)
    open(out,'wb').write(o); print(f'{out}: {len(o)} bytes; the program {len(code)}, from ${at:04X} on')
def main(out,source=R+'/self/pascal.pas'):
    mine=source==R+'/self/pascal.pas'; folder=os.path.dirname(source)
    d=tempfile.mkdtemp()
    try:
        shutil.copytree(folder,d,dirs_exist_ok=True)
        L=pas.L; g=lambda n:ctypes.c_uint8.in_dll(L,n); L.pascal_files(d.encode()); g('far_more').value=39*mine; g('tight_wanted').value=1
        t,r=pas.run(open(source).read(),'',1); g('tight_wanted').value=0; top=g('far_more').value; g('far_more').value=0
    finally: shutil.rmtree(d)
    if r.error: sys.exit(f'mistake {r.error}, line {r.mistake_line} {pas.in_file() if r.mistake_in else ""} {r.mistake_in}')
    if ctypes.c_uint8.in_dll(L,'bare').value: return alone(out,pas.memory(0x2000,r.size))
    blocks=[b for b in range(16,64) if b<16+r.far_pic or r.far_low<=b<38 or 40<=b<=top and b not in(46,51,54,55,58)]; assert not(mine and TAKEN&set(blocks)),('two want the same block',sorted(TAKEN&set(blocks)))
    w=lambda n: ctypes.c_uint16.in_dll(L,n).value; code=pas.memory(0x2000,r.size); parts=pieces(R+'/build/run.bin',R+'/build/run.h'); low=bytearray(parts[0][1])
    low[0:8]=b''.join(x.to_bytes(2,'little') for x in(r.main,0x2000+r.size,w('data_top'),0xa000)); low[13]=r.far_low; low[14]=r.far_pic; parts[0]=(0x280,bytes(low))
    parts+=[(11*8192,code)]+[(b*8192,pas.far(b).rstrip(b'\0')) for b in blocks]+([(WORDS*8192,open(R+'/build/tables.bin','rb').read()),(SENTENCES*8192,sentences())] if mine else []); o=bytearray(b'Z')
    for a,b in parts: o+=a.to_bytes(3,'little')+len(b).to_bytes(3,'little')+b
    import re; boot=int(re.search(r'RT_BOOT (0x\w+)',open(R+'/build/run.h').read())[1],16)
    o+=boot.to_bytes(3,'little')+bytes(3); open(out,'wb').write(o); print(out+':',len(o),'bytes;',r.size,'always there, blocks',*blocks)
if __name__=='__main__': open(sys.argv[2],'wb').write(sentences()) if sys.argv[1]=='--sentences' else main(*[os.path.abspath(a) for a in sys.argv[1:]])
