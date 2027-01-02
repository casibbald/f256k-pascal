"""Pascal as Forge's Editor calls it (build/pascal.k2, program/session.s): compile, run, and what it says when something is wrong.   python machines/f256k2/tests/test_session.py"""
import ctypes,os,re,sys
sys.path.insert(1,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','..')+'/tests')
from test_sim import Sim,lib
import pas
R=pas.R
AT={k:int(v,16) for k,v in re.findall(r'#define RT_(\w+) (0x\w+)',open(R+'/build/run.h').read())}; L=lib()
def load(m,language):
    d=open(R+'/build/pascal.k2','rb').read(); assert d[:4]==b'K2P4'; i=4
    while d[i]!=255:
        l,part,where,n=d[i],d[i+1],int.from_bytes(d[i+2:i+4],'little'),int.from_bytes(d[i+4:i+6],'little'); i+=6
        if l in(0,language): a=part*65536+where; m.far[a:a+n]=list(d[i:i+n])
        i+=n
def folder_file(m):
    a=AT['STRBUF']; n=bytes(m.mem[a+1:a+1+m.mem[a]]).decode(); lib_='/Applications/Programming/Pascal/Units/'; return pas.machine.unit(n[len(lib_):]) if n.startswith(lib_) else FOLDER[0]+'/'+n
FOLDER=[pas.FILES]
def ask(source,keys='',language=1,save=None):
    """what it wrote, and what the Editor is told: what kind of thing, which line, the sentence"""
    m=Sim(); m.banks=1; load(m,language); s=source.encode()+b'\0'; m.far[32*8192:32*8192+len(s)]=list(s); out=''; keys=list(keys); f=None
    intact=bytes(m.far[50*8192:50*8192+0x1400]),bytes(m.far[8*8192:8*8192+4000]+m.far[9*8192:9*8192+3700])
    hooks='P_PUTC P_GETKEY P_KEYHIT P_POLL P_TIME P_DELAY P_CLRSCR P_START P_FOPEN P_FREAD P_FCLOSE P_FWRITE P_FOLDERS'.split()
    for k,h in enumerate(hooks,2): m.hook[AT[h]]=k
    for call in(0xA700,)+((0xA757,) if save is not None else ())+(0xA703,):
        if call==0xA757: m.far[44*8192+0x75A]=1; m.far[44*8192+0x75B]=ord('X')
        for i in range(1,5): m.mem[8+i]=i
        m.mem[13]=44; m.mem[0x10:0xF0]=[i&255 for i in range(0xE0)]; m.mem[0x200:0x2000]=[0x5A]*0x1E00; m.mem[0x1FE]=0xFD; m.mem[0x1FF]=0x9F; m.s=0xFD; m.pc=call; m.p=0x30; m.hook[0x9FFE]=1
        while True:
            h=L.sim_run(ctypes.byref(m),m.cycles+2_000_000_000); assert h>0,('it hangs',hex(m.pc),out[-60:])
            if h==1: break
            h=hooks[h-2]; bad=0
            if h=='P_PUTC': out+=chr(m.a)
            elif h=='P_GETKEY': m.a=ord(keys.pop(0))
            elif h=='P_KEYHIT': m.a=bool(keys); m.x=0
            elif h=='P_FOPEN':
                try: f=None if m.a else open(folder_file(m),'rb')
                except OSError: bad=1
            elif h=='P_FREAD': d=f.read(240); a=AT['STRBUF']; m.mem[a+1:a+1+len(d)]=list(d); m.a=len(d)
            elif h=='P_FWRITE': a=AT['STRBUF']; save+=bytes(m.mem[a+1:a+1+m.a])
            m.p=m.p&0xFE|bad; m.pc=(m.mem[0x101+m.s]|m.mem[0x102+m.s]<<8)+1; m.s+=2
        same=(bytes(m.mem[0x200:0x2000])==b'\x5A'*0x1E00,[i for i in range(0xE0) if m.mem[16+i]!=i],m.s,list(m.mem[9:14])); assert same==(True,[],0xFF,[1,2,3,4,44]),('the caller finds something changed',hex(call),same)
        assert intact==(bytes(m.far[50*8192:50*8192+0x1400]),bytes(m.far[8*8192:8*8192+4000]+m.far[9*8192:9*8192+3700])),'the program wrote over the compiler'
        b=bytes(m.far[44*8192:45*8192]); at=int.from_bytes(b[0x70B:0x70D],'little')-0xA000; what=b[0x706]
        if what: return re.sub(r'\r','',out),what,int.from_bytes(b[0x708:0x70A],'little'),b[at:b.index(0,at)].decode('latin1')
    return re.sub(r'\r','',out),0,0,''
def alone(pgz):
    """the file that "Make it a program" wrote: what the K2's loader does with it, and what it then writes"""
    m=Sim(); m.banks=1; assert pgz[:1]==b'Z'; i=1; out=''
    for k in range(5): m.mem[9+k]=1+k
    while True:
        a,n=int.from_bytes(pgz[i:i+3],'little'),int.from_bytes(pgz[i+3:i+6],'little'); i+=6
        if not n: m.pc=a; break
        if a<0x2000: m.mem[a:a+n]=list(pgz[i:i+n])
        else: m.far[a:a+n]=list(pgz[i:i+n])
        i+=n
    assert i==len(pgz); m.s=0xFF; m.p=0x30
    for h,k in(('P_PUTC',1),('P_EXIT',2),('P_START',3),('P_POLL',3),('P_CLRSCR',3)): m.hook[AT[h]]=k
    while True:
        h=L.sim_run(ctypes.byref(m),m.cycles+2_000_000_000); assert h>0,('it hangs',hex(m.pc),out[-60:])
        if h==1: out+=chr(m.a)
        if h==2: return out.replace('\r','')
        m.pc=(m.mem[0x101+m.s]|m.mem[0x102+m.s]<<8)+1; m.s+=2
CASES=[("begin writeln('hello') end.",'',('hello\n',0,0,'')),
 ("begin\n  writeln('hello)\nend.",'',('',1,2,'The text is not closed')),
 ("var n: integer;\nbegin\n  write(1);\n  write(1 div n)\nend.",'',('1',3,4,'one cannot divide by zero.')),
 ("uses Math.Numbers;\nbegin\n  write(max(3, 4));\n  write(power(10, 99))\nend.",'',('4',3,1,'math/numbers.pas 69: the number has become too large.')),
 ("uses Math.Nmbers;\nbegin end.",'',('',1,1,'This unit is not on the card.')),
 ("uses Crt, StrUtils;\nbegin write(uppercase(readkey)) end.",'k',('K',0,0,''))]
def main():
    bad=0
    for s,k,want in CASES:
        got=ask(s,k)
        if got[:3]!=want[:3] or not got[3].startswith(want[3]): bad+=1; print(repr(s),'\n  wanted',want,'\n  got   ',got)
    got=ask(CASES[2][0],'',2); bad+=not(got[1:3]==(3,4) and got[3] and got[3]!=CASES[2][2][3])
    from test_far import big
    import shutil,tempfile
    for a,wrong in(((5,14,4),0),((7,12,6),0),((5,14,4),1)):
        src,U,want=big(*a); FOLDER[0]=tempfile.mkdtemp(); n=0
        if wrong: U['u4']=U['u4'].replace('  inc(calls); t := 3;','  inc(calls); t := 3 div (n - 5);',1); line=[k for k,l in enumerate(U['u4'].split('\n'),1) if 'div (n' in l][0]
        for name,t in U.items(): open(f'{FOLDER[0]}/{name}.pas','w').write(t)
        pgz=bytearray(); got=ask(src,'',1,pgz); ok=got[1]==3 and got[2]==1 and got[3]==f'u4.pas {line}: one cannot divide by zero.' if wrong else got==(want,0,0,'') and alone(bytes(pgz))==want
        if not ok: bad+=1; print('large',a,wrong,'wanted',want,'got',got,len(pgz))
        shutil.rmtree(FOLDER[0])
    src="type c = class t: ansistring end; var a: ansistring; o: c; i: integer;\nbegin for i := 1 to 40 do a := a + 'abcdefghij'; o := c.create; o.t := copy(a, 11, 300); write(length(o.t), o.t = copy(a, 1, 300)); o.free end."; pgz=bytearray(); got=ask(src,'',1,pgz); two=alone(bytes(pgz))
    if got[:1]!=('300TRUE',) or two!='300TRUE': bad+=1; print('texts of any length',got,two)
    print(f'as the Editor calls it: {len(CASES)+5} programs, {bad} wrong'); return bad>0
if __name__=='__main__': sys.exit(main())
