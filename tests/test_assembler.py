"""The assembler in Pascal (self/assembler.pas) beside tools/asm65.py, and self/places.pas beside tools/c2pas.py.   python tests/test_assembler.py"""
import glob,os,shutil,sys,tempfile
import pas
R=pas.R; FILES='core k2 files text objects real far farfiles consts gfx long heap'.split()
def run(name):
    o,r=pas.run(open(f'{R}/self/{name}.pas').read(),'',100_000_000_000); return o,(r.error or r.run_error and (r.run_error,r.run_line)),r.cycles
def main():
    bad=0; d=tempfile.mkdtemp(); old=pas.FILES; pas.L.pascal_files(d.encode()); read=lambda p: open(p,'rb').read().replace(b'\r',b'')
    try:
        for f in FILES: shutil.copy(f'{R}/src/run/{f}.s',d)
        open(d+'/run.lst','w').write(''.join(f+'.s\n' for f in FILES)); o,e,c=run('assembler')
        ok=not e and open(d+'/run.bin','rb').read()==open(R+'/build/run.bin','rb').read() and read(d+'/run.h')==read(R+'/build/run.h'); bad+=not ok
        if not ok: print('the assembler:',o[-300:],e)
        units=[os.path.basename(f) for f in sorted(glob.glob(R+'/self/*.pas'))]; n=0                 # all places are wrong, and have to come right again
        for f in units: t=open(f'{R}/self/{f}').read().split('\n'); w=[l[:l.index('$')]+'$7;' if l[:5]=='  RT_' and ' = $' in l else l for l in t]; n+=sum(a!=b for a,b in zip(t,w)); open(f'{d}/{f}','w').write('\n'.join(w))
        open(d+'/units.lst','w').write('\n'.join(units)+'\n'); o,e,_=run('places')
        for f in units:
            if read(f'{d}/{f}')!=read(f'{R}/self/{f}'): bad+=1; print(f,'is not as it was')
        if e or f'{n} places' not in o: bad+=1; print('places:',o[-200:],e,n)
    finally: shutil.rmtree(d); pas.L.pascal_files(old.encode() if isinstance(old,str) else old)
    print(f'the assembler in Pascal: {c/1e9:.1f} thousand million cycles, {len(units)} units, {bad} wrong'); return bad>0
if __name__=='__main__': sys.exit(main())
