"""Asks the real Turbo Pascal 3.00A what a program does:   python tools/turbo.py TURBO_FOLDER PROGRAM.pas

TURBO_FOLDER holds TURBO.COM, which you must own (tools/disks.py takes it from a disk image).  Prints what the program wrote, or
"Error N, line L" when it does not compile, or "Run-time error NN" when it stops."""
import os,re,shutil,sys,tempfile
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from cpm import CPM
def ask(folder,source):
    with tempfile.TemporaryDirectory() as disk:
        for n in('TURBO.COM','TURBO.MSG','TURBO.OVR'):
            if os.path.exists(os.path.join(folder,n)): shutil.copy(os.path.join(folder,n),disk)
        with open(disk+'/TRY.PAS','w',newline='') as f: f.write(source.replace('\r','').replace('\n','\r\n')+'\x1a')
        s=CPM(disk,'TURBO.COM','NWTRY\rR').run()
    s=s[s.find('Compiling'):]; m=re.search(r'Error (\d+)',s)
    if 'Running' not in s:
        if not m: raise RuntimeError('Turbo Pascal said: %r'%s[-300:])
        lines=re.findall(r'(\d+) lines',s); return f'Error {m[1]}, line {lines[-1]}\n' if lines else f'Error {m[1]}\n'
    out=s.split('Running\r\n',1)[1]; r=re.search(r'(?:Run-time|I/O) error (\w+)',out)
    if r: return re.sub(r'[\x00-\x09\x0b-\x1f]','',out[:r.start()].rstrip('\r\n\x07'))+f'\n{r[0]}\n'
    return re.sub(r'[\x00-\x09\x0b-\x1f]','',out.split('\r\n>')[0])
if __name__=='__main__': print(ask(sys.argv[1],open(sys.argv[2]).read()),end='')
