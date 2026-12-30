"""Asks the real Turbo Pascal 3.00A what a program does:   python tools/turbo.py TURBO_FOLDER PROGRAM.pas [KEYS]

TURBO_FOLDER holds TURBO.COM, which you must own (tools/disks.py takes it from a disk image).  Prints what the program wrote, with what
was typed, or "Error N, line L" when it does not compile, or "Run-time error NN" when it stops.  KEYS is a file with what is typed, line by
line; PROGRAM.in is taken when there is one."""
import glob,os,re,shutil,sys,tempfile
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from cpm import CPM
CLEAN=lambda s: re.sub(r'[\x00-\x09\x0b-\x1f]','',s)
def ask(folder,source,keys='',lines=False,limit=400_000_000):
    """lines: also say in which line a run-time error was"""
    with tempfile.TemporaryDirectory() as disk:
        for n in('TURBO.COM','TURBO.MSG','TURBO.OVR'):
            if os.path.exists(os.path.join(folder,n)): shutil.copy(os.path.join(folder,n),disk)
        for p in glob.glob(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','programs','*.inc')): open(disk+'/'+os.path.basename(p).upper(),'wb').write(open(p,'rb').read().replace(b'\n',b'\r\n')+b'\x1a')
        with open(disk+'/TRY.PAS','w',newline='',encoding='latin1') as f: f.write(source.replace('\r','').replace('\n','\r\n')+'\x1a')
        s=CPM(disk,'TURBO.COM','NWTRY\rR'+keys.replace('\n','\r'),limit=limit).run()
    s=s[s.find('Compiling'):]; m=re.search(r'Error (\d+)',s)
    if 'Running' not in s:
        if not m: raise RuntimeError('Turbo Pascal said: %r'%s[-300:])
        l=re.findall(r'(\d+) lines',s); return f'Error {m[1]}, line {l[-1]}\n' if l else f'Error {m[1]}\n'
    out=s.split('Running\r\n',1)[1]; r=re.search(r'(?:Run-time|I/O) error (\w+), PC=',out); end=out.find('\x1d\x1c\r\n')      # (its menu begins so)
    if r and end>r.start(): l=re.findall(r'(\d+) lines',out); return CLEAN(out[:r.start()].rstrip('\r\n\x07'))+f'\n{r[0][:-5]}\n'+(f'line {l[-1]}\n' if lines and l else '')
    return CLEAN(out[:end] if end>=0 else out)
def keys_of(program):
    p=program[:-4]+'.in'; return open(p).read() if os.path.exists(p) else ''
if __name__=='__main__': print(ask(sys.argv[1],open(sys.argv[2]).read(),open(sys.argv[3]).read() if len(sys.argv)>3 else keys_of(sys.argv[2])),end='')
