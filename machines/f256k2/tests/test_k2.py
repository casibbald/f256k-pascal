"""The compiler as the K2 has it (build/compiler.pgz, 65C02 code made by oscar64), on the simulated processor with the K2's blocks of memory:
does it make the same bytes, and find the same mistakes, as the same C on this computer?   python machines/f256k2/tests/test_k2.py [PROGRAMS BY CHANCE]"""
import ctypes,glob,os,sys,random
sys.path.insert(1,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','..')+'/tests')
from test_sim import Sim,lib
import pas,generate,free_chance
from rt import Run
R=pas.R
from pack import compiler_at,pieces
class K2:
    def __init__(s):
        import re
        s.L=lib(); s.at={k:int(v,16) for k,v in re.findall(r'#define RT_(\w+) (0x\w+)',open(R+'/build/run.h').read())}; s.parts=list(compiler_at(R+'/build/compiler.pgz')); s.run=pieces(R+'/build/run.bin',R+'/build/run.h'); s.words=open(R+'/build/words.bin','rb').read(); s.m=Sim(); s.deep=0; s.low=0; s.folder=R+'/programs'
    def par(s,n,k=2): a=s.at['K_PAR']+n; return int.from_bytes(bytes(s.m.mem[a:a+k]),'little')
    def compile(s,source,stop=0):
        """as the shell does it: what k_par says afterwards, and the code"""
        m=s.m; m.banks=1; ctypes.memset(m.far,0xEE,256*8192)
        for a,b in s.parts: m.far[a:a+len(b)]=list(b)
        m.far[59*8192:59*8192+len(s.words)]=list(s.words); (a,b),*far=s.run; m.mem[a:a+len(b)]=list(b)
        for a,b in far: m.far[a:a+len(b)]=list(b)
        src=source.encode('latin1')+b'\0'; m.far[32*8192:32*8192+len(src)]=list(src)
        for i in range(1,6): m.mem[8+i]=i
        m.mem[0x1FE]=0xFF; m.mem[0x1FF]=0x01; m.s=0xFD; m.pc=s.at['K_COMPILE']; m.p=0x30; m.hook[0x200]=1; m.cycles=0; a=s.at['K_PAR']; m.mem[a+8:a+10]=[stop&255,stop>>8]; m.bad=0; m.low=255; m.mem[0xC000:0xDE00]=[0xAA]*0x1E00
        for k,n in enumerate(('P_FOPEN','P_FREAD','P_FCLOSE'),2): m.hook[s.at[n]]=k
        while True:                     # an included file: the kernel's part is played here
            h=s.L.sim_run(ctypes.byref(m),4_000_000_000); a=s.at['STRBUF']; bad=0
            if h==2:
                p=bytes(m.mem[a+1:a+1+m.mem[a]]).decode(); lib='/Applications/Programming/Pascal/Units/'; p=pas.machine.unit(p[len(lib):]) if p.startswith(lib) else s.folder+'/'+p; bad=not os.path.exists(p); f=None if bad else open(p,'rb')
            elif h==3: d=f.read(240); m.mem[a+1:a+1+len(d)]=list(d); m.a=len(d)
            elif h!=4: break
            m.p=m.p&0xFE|bad; m.pc=(m.mem[0x101+m.s]|m.mem[0x102+m.s]<<8)+1; m.s+=2
        assert h==1,(h,hex(m.pc)); assert bytes(m.mem[9:14])==bytes([1,2,3,4,5]),bytes(m.mem[9:14])
        assert bytes(m.mem[0xC000:0xDE00])==b"\xAA"*0x1E00, "it wrote to the chips"
        a=s.at['STRBUF']; s.name=bytes(m.mem[a+1:a+1+m.mem[a]]).decode('latin1'); end=s.par(18); s.cycles=m.cycles
        code=bytes(m.far[11*8192:11*8192+max(0,end-0x2000)]); return s.par(10,1),s.par(11),s.par(13,1),s.par(14),s.par(16),end,s.par(20),code,s.par(22)
def main(chance=60):
    k=K2(); bad=0; n=0; most=0; cyc=0; lines=0; rnd=random.Random(5)
    P=[(os.path.basename(p),open(p).read()) for p in sorted(glob.glob(R+'/programs/*.pas'))]
    from turbo_mistakes import spoil
    P+=[('by chance %d'%i,generate.program(i)) for i in range(chance)]+[('newer %d'%i,free_chance.Make(i).program().replace('{I}','')) for i in range(chance)]+[('spoilt %d'%i,spoil(rnd,rnd.choice(P)[1])) for i in range(chance*4)]
    for name,s in P:
        n+=1; out,r=pas.run(s,'',1000); a=k.compile(s); err,line,col,found,main_,end,data,code,inside=a; most=max(most,k.cycles)
        if r.error or err: same=(err,line,col,found,inside)==(r.error,r.mistake_line,r.mistake_col,r.line,r.mistake_in)
        else:
            same=main_==r.main and end-0x2000==r.size and code==bytes(pas.memory(0x2000,r.size)); cyc+=k.cycles; lines+=s.count('\n')
        if not same: bad+=1; print(name,'K2',a[:7],'here',(r.error,r.mistake_line,r.mistake_col,r.line,r.main,0x2000+r.size)); open('/tmp/k2bad.pas','w').write(s)
        if bad>5: break
    print(f'the compiler on the K2: {n} programs, {bad} different; {cyc//max(1,lines)} cycles a line, {6290000*lines//max(1,cyc)} lines a second'); return bad>0
if __name__=='__main__': sys.exit(main(*map(int,sys.argv[1:])))
