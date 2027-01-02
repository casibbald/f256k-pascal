"""The compiler as a program for the K2 (build/pascalc.pgz, self/pascal.pas): it is started, asked for programs, and what it puts on the card is started too.
python tests/test_maker.py [PROGRAMS]"""
import ctypes,glob,os,re,shutil,subprocess,sys,tempfile
from test_sim import Sim,lib
import pas
R=pas.R; AT={k:int(v,16) for k,v in re.findall(r'#define RT_(\w+) (0x\w+)',open(R+'/build/run.h').read())}; L=lib()
HOOKS='P_PUTC P_GETKEY P_KEYHIT P_POLL P_TIME P_DELAY P_CLRSCR P_START P_FOPEN P_FREAD P_FWRITE P_FCLOSE P_FDELETE P_FRENAME P_FOLDERS P_EXIT'.split()
def start(path,keys,card,most=60_000_000_000):
    """what the K2's loader does with the file, and what the program then writes"""
    pgz=open(path,'rb').read(); m=Sim(); m.banks=1; i=1; out=''; keys=list(keys); files={}; assert pgz[:1]==b'Z'; where=AT['FARS']*8192+AT['STREAM']-0x2000
    for k in range(5): m.mem[9+k]=1+k
    while True:
        a,n=int.from_bytes(pgz[i:i+3],'little'),int.from_bytes(pgz[i+3:i+6],'little'); i+=6
        if not n: m.pc=a; break
        if a<0x2000: m.mem[a:a+n]=list(pgz[i:i+n])
        else: m.far[a:a+n]=list(pgz[i:i+n])
        i+=n
    assert i==len(pgz); m.s=0xFF; m.p=0x30
    for k,h in enumerate(HOOKS,1): m.hook[AT[h]]=k
    def name(): a=AT['STRBUF']; return card+'/'+bytes(m.mem[a+1:a+1+m.mem[a]]).decode('latin1').lstrip('/')
    while True:
        h=L.sim_run(ctypes.byref(m),m.cycles+most); assert h>0,('it hangs',hex(m.pc),out[-200:]); h=HOOKS[h-1]; bad=0; a=AT['STRBUF']
        if h=='P_PUTC': out+=chr(m.a)
        elif h=='P_EXIT': return out.replace('\r',''),m.cycles
        elif h=='P_GETKEY':
            if not keys: return out.replace('\r',''),m.cycles
            m.a=ord(keys.pop(0))
        elif h=='P_KEYHIT': m.a=bool(keys); m.x=0
        elif h=='P_FOPEN':
            k=next(k for k in range(8) if k not in files)
            try: files[k]=open(name(),'wb' if m.a else 'rb'); m.far[where]=k
            except OSError: bad=1
        elif h=='P_FREAD': d=files[m.far[where]].read(240); m.mem[a+1:a+1+len(d)]=list(d); m.a=len(d)
        elif h=='P_FWRITE': files[m.far[where]].write(bytes(m.mem[a+1:a+1+m.a]))
        elif h=='P_FCLOSE': files.pop(m.far[where]).close()
        elif h=='P_FDELETE':
            try: os.remove(name())
            except OSError: bad=1
        elif h=='P_FRENAME': b=AT['FARS']*8192+AT['OLDNAME']-0x2000; os.rename(card+'/'+bytes(m.far[b+1:b+1+m.far[b]]).decode('latin1').lstrip('/'),name())
        m.p=m.p&0xFE|bad; m.pc=(m.mem[0x101+m.s]|m.mem[0x102+m.s]<<8)+1; m.s+=2
def main(names):
    bad=0; card=tempfile.mkdtemp(); tool=R+'/build/pascalc.pgz'; n=0
    try:
        os.makedirs(card+'/Applications/Programming/Pascal'); [shutil.copytree(d,card+'/Applications/Programming/Pascal/Units',dirs_exist_ok=True) for d in reversed(pas.machine.UNITS)]; shutil.copytree(R+'/programs',card+'/games'); shutil.copy(R+'/programs/scanner.pas',card)
        for f in names or ['hello','scanner','use_units','growing','unicode','classes']:
            p=f'{R}/programs/{f}'
            if not os.path.exists(p+'.out'): continue
            typed=open(p+'.in').read() if os.path.exists(p+'.in') else ''; want=open(p+'.out').read()
            for how in 'ny':
                n+=1; made=f'{card}/games/{f}.pgz'
                if os.path.exists(made): os.remove(made)
                out,c=start(tool,f'/games/{f}\r{how}\r\r',card)
                if not os.path.exists(made): bad+=1; print(f,how,'was not made:',out[-400:]); continue
                left=glob.glob(card+'/games/far*.bin'); 
                try: got,_=start(made,typed.replace('\n','\r'),card)
                except AssertionError: print(f,how,'uses the K2 itself; only made'); continue
                want=re.sub(r'\n(Run-time|I/O) error \w+\n$','\n',want); ok=want.strip() in got.replace('\r','') or got.split()==want.split(); bad+=not ok or bool(left)
                if names: print(f,how,os.path.getsize(made),'bytes',f'{c/1e6:.0f} million cycles')
                if left: print('left on the card:',left)
                if not ok: print(f,how,'wrote',repr(got[-200:]),'\n  wanted',repr(want[-200:]))
        shutil.copy(R+'/pascalos/steps/step0.pas',card+'/games'); s=open(card+'/games/step0.pas').read(); open(card+'/games/high.pas','w').write(s.replace('$2000,$3FFF','$E000,$FF00'))      # without the run-time: the same file as machines/f256k2/tools/pack_self.py makes
        for f,e in(('step0','pgz'),('high','bin')):
            n+=1; out,_=start(tool,f'/games/{f}\rn\r\r',card); subprocess.run([sys.executable,R+'/machines/f256k2/tools/pack_self.py',card+'/want.'+e,f'{card}/games/{f}.pas'],check=True,stdout=subprocess.DEVNULL); made=f'{card}/games/{f}.{e}'
            ok=os.path.exists(made) and open(made,'rb').read()==open(card+'/want.'+e,'rb').read(); bad+=not ok
            if not ok: print(f,'without the run-time:',out[-300:])
        open(card+'/games/wrong.pas','w').write('program Wrong;\nbegin\n  writeln(hallo)\nend.\n'); out,_=start(tool,'/games/nothing\r/games/wrong\rn\r\r',card); n+=1
        ok='It is not on the card' in out and 'Line 3: I do not know this word' in out and '  writeln(hallo)\n          ^\n' in out; bad+=not ok
        if not ok: print(out)
    finally: shutil.rmtree(card)
    print(f'the compiler as a program of its own: {n} cases, {bad} wrong'); return bad>0
if __name__=='__main__': sys.exit(main(sys.argv[1:]))
