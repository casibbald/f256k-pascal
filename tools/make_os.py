"""PascalOS and the programs it starts with, as one file for the K2:   python tools/make_os.py [-d NAME]... OUT.pgz PROGRAM.pas... [: PROGRAM.pas...]

The kernel's door waits in a block of its own; kernel/loader.pas copies it into block 7. The rest of the kernel goes straight to its blocks.  Behind it lie the programs, as they were compiled: idle, init, and the given
ones, which init starts.  Same programs are there once for each time.  What kernel/kernel.pas calls "image" says where they lie.  Those behind : are not started, they only lie there for execute.
-d NAME: as if {$DEFINE NAME} stood before the kernel."""
import ctypes,os,re,shutil,sys,tempfile
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path[:0]=[R+'/tests',R+'/tools']
import pas
PLACES={k:int(v) for k,v in re.findall(r'(\w+) = (\d+);',open(R+'/pascalos/kernel/shared.pas').read())}          # the blocks that kernel/shared.pas names
KERNEL=PLACES['door_waits']*8192
def made(path,defines=()):
    """(where it begins, its bytes)"""
    L=pas.L; d=tempfile.mkdtemp(); f=os.path.dirname(os.path.abspath(path)); shutil.copytree(f,d,dirs_exist_ok=True); shutil.copy(R+'/pascalos/programs/os.pas',d); L.pascal_files(d.encode())
    try: t,r=pas.run(''.join('{$DEFINE %s}'%n for n in defines)+open(path).read())
    finally: shutil.rmtree(d)
    if r.error: sys.exit(f'{path}: mistake {r.error}, line {r.mistake_line}'+(f', line {r.mistake_in} of {pas.in_file()}' if r.mistake_in else ''))
    if not ctypes.c_uint8.in_dll(L,'bare').value: sys.exit(path+': it needs {$BARE}')
    return ctypes.c_uint16.in_dll(L,'bare_base').value,pas.memory(0x2000,r.size)
def highest(path): return max(int(x,16) for x in re.findall(r'\{\$(?:CODE|DATA|STACK) \$\w+,\$(\w+)\}',open(path).read()))
def main(a):
    defines=[]
    while a[0]=='-d': defines.append(a[1]); a=a[2:]
    out,*programs=a; three=lambda v: v.to_bytes(3,'little'); block=PLACES['images_at']; told=[]; table=b''; parts=[]
    at,k=made(R+'/pascalos/kernel/door.pas',defines); assert at==0xE000; parts.append((KERNEL,k)); told=[f'door {len(k)}']
    at,k=made(R+'/pascalos/kernel/kernel.pas',defines); assert at==0x2000; parts.append((PLACES['code_at']*8192,k)); told.append(f'kernel {len(k)}')
    for part in('older','starter'): at,k=made(R+f'/pascalos/kernel/{part}.pas',defines); assert at==0x8000; parts.append((PLACES[part+'_at']*8192,k)); told.append(f'{part} {len(k)}')
    k=programs.index(':') if ':' in programs else len(programs); starts=k+2; programs=programs[:k]+programs[k+1:]
    from asm65 import Asm; parts.append((PLACES['library_at']*8192,bytes(Asm().run([R+'/pascalos/devices/fat32.s'])))); told.append(f'fat32 {len(parts[-1][1])}')
    programs=[R+'/pascalos/programs/idle.pas',R+'/pascalos/programs/init.pas']+programs; assert len(programs)<=16
    for p in programs:
        at,c=made(p); assert at==0x2000,p; n=-(-len(c)//8192); name=os.path.basename(p)[:-4]; ends=highest(p)
        parts.append((block*8192,c)); table+=name[:8].ljust(8).encode()+bytes([block,n,(ends>>13)+1,0]); told.append(f'{name} {len(c)}'); block+=n
    assert block<=64; parts.append((KERNEL+0x1A10,bytes([len(programs),block,starts,0])+table)); start,c=made(R+'/pascalos/kernel/loader.pas'); parts.append((start,c))
    open(out,'wb').write(b'Z'+b''.join(three(x)+three(len(b))+b for x,b in parts)+three(start)+three(0)); print(out+':',', '.join(told),'bytes')
if __name__=='__main__': main(sys.argv[1:])
