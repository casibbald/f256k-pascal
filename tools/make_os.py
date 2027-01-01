"""PascalOS and the programs it starts with, as one file for the K2:   python tools/make_os.py [-d NAME]... OUT.pgz PROGRAM.pas...      a + before one: into the upper memory

The kernel waits in block 40; kernel/loader.pas copies it into block 7, which it never leaves.  Each program gets four blocks from 8 on: its zero page and stack, its code, its variables, and one more.  What
kernel/kernel.pas calls "given" says how many there are and where.  -d NAME: as if {$DEFINE NAME} stood before the kernel."""
import ctypes,os,shutil,sys,tempfile
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path[:0]=[R+'/tests',R+'/tools']
import pas
KERNEL=40*8192          # kernel/loader.pas
def made(path,defines=()):
    """(where it begins, its bytes)"""
    L=pas.L; d=tempfile.mkdtemp(); f=os.path.dirname(os.path.abspath(path)); shutil.copytree(f,d,dirs_exist_ok=True); L.pascal_files(d.encode())
    try: t,r=pas.run(''.join('{$DEFINE %s}'%n for n in defines)+open(path).read())
    finally: shutil.rmtree(d)
    if r.error: sys.exit(f'{path}: mistake {r.error}, line {r.mistake_line}'+(f', line {r.mistake_in} of {pas.in_file()}' if r.mistake_in else ''))
    if not ctypes.c_uint8.in_dll(L,'bare').value: sys.exit(path+': it needs {$BARE}')
    return ctypes.c_uint16.in_dll(L,'bare_base').value,pas.memory(0x2000,r.size)
def main(a):
    defines=[]
    while a[0]=='-d': defines.append(a[1]); a=a[2:]
    out,*programs=a; three=lambda v: v.to_bytes(3,'little'); parts=[]; given=bytes([len(programs)])
    at,k=made(R+'/pascalos/kernel/kernel.pas',defines); assert at==0xE000; parts.append((KERNEL+at-0xE000,k)); told=[f'kernel {len(k)}']
    for i,p in enumerate(programs):
        up=p[0]=='+'; p=p[up:]; block=8+4*i; at,c=made(p); assert at==0x2000 and len(c)<=8192,p; parts.append(((block+1)*8192,c)); given+=bytes([block|up<<7]); told.append(f'{os.path.basename(p)[:-4]} {len(c)}')
    parts.append((KERNEL+0x1F10,given.ljust(16,b'\0'))); start,c=made(R+'/pascalos/kernel/loader.pas'); parts.append((start,c))
    open(out,'wb').write(b'Z'+b''.join(three(x)+three(len(b))+b for x,b in parts)+three(start)+three(0)); print(out+':',', '.join(told),'bytes')
if __name__=='__main__': main(sys.argv[1:])
