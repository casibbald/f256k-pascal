"""Our Pascal, asked as tools/turbo.py asks the real one, and answering in the same words."""
import atexit,ctypes,glob,os,re,shutil,sys,tempfile
sys.path.insert(1,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','tools')); import machine
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')
class Result(ctypes.Structure): _fields_=[(n,ctypes.c_int) for n in 'error line mistake_line mistake_col run_error run_io run_line size out_n mistake_in far_low far_pic'.split()]+[('cycles',ctypes.c_uint64),('main',ctypes.c_uint16)]
L=ctypes.CDLL(R+'/build/pascal.so'); L.pascal.argtypes=[ctypes.c_char_p,ctypes.c_char_p,ctypes.c_char_p,ctypes.c_int,ctypes.c_uint64,ctypes.POINTER(Result)]
assert L.pascal_load((R+'/build/run.bin').encode())
FILES=tempfile.mkdtemp(); atexit.register(shutil.rmtree,FILES,True); L.pascal_files.argtypes=[ctypes.c_char_p]; L.pascal_files(FILES.encode()); L.pascal_units.argtypes=[ctypes.c_char_p]; L.pascal_units(':'.join(machine.UNITS).encode()); [shutil.copy(p,FILES) for p in glob.glob(R+'/programs/*.inc')+[R+'/programs/'+n+'.pas' for n in ('scanner','log','counter')]]; shutil.copytree(R+'/programs/shapes',FILES+'/shapes')       # what the programs read and write
def in_file(): b=(ctypes.c_ubyte*66).in_dll(L,'include_name'); return bytes(b[1:b[0]+1]).decode()
OUT=ctypes.create_string_buffer(1<<20)
def memory(at,n): b=ctypes.create_string_buffer(n+1); L.pascal_code(b,n); return b.raw[:n]
def far(block): b=ctypes.create_string_buffer(8192); L.pascal_far(b,block); return b.raw
def run(source,keys='',cycles=3_000_000_000):
    """what it wrote, and all else"""
    r=Result(); L.pascal(source.encode('latin1'),keys.encode('latin1'),OUT,1<<20,cycles,ctypes.byref(r)); return OUT.raw[:min(r.out_n,1<<20)].decode('latin1'),r
def ask(source,keys='',lines=False,cycles=3_000_000_000):
    out,r=run(source,keys,cycles)
    if r.error: return f'Error {r.error}, line {r.line}\n'
    clean=lambda s: re.sub(r'[\x00-\x09\x0b-\x1f]','',s)
    if r.run_error==-1: return clean(out)+'\nIt does not end\n'
    if r.run_error==-2: return clean(out)+'\nIt ran wild\n'
    if r.run_error==-3: return clean(out)
    if r.run_error: return clean(out.rstrip('\r\n\x07'))+'\n%s error %02X\n'%('I/O' if r.run_io else 'Run-time',r.run_error)+(f'line {r.run_line}\n' if lines else '')
    return clean(out)
