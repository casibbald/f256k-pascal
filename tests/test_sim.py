"""Is tests/sim65.c a true 65C02?  Random instructions, beside py65's.   python tests/test_sim.py [ROUNDS]"""
import ctypes,random,sys,os,subprocess
from py65.devices.mpu65c02 import MPU
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'); so=R+'/build/sim65.so'; sys.path.insert(1,R+'/tools'); import machine,memory
SOURCE=next(p for p in(machine.HOME+'/tests/sim65.c',R+'/tests/sim65.c') if os.path.exists(p))
class Sim(ctypes.Structure): _fields_=[('mem',ctypes.c_uint8*65536),('pc',ctypes.c_uint16),('a',ctypes.c_uint8),('x',ctypes.c_uint8),('y',ctypes.c_uint8),('s',ctypes.c_uint8),('p',ctypes.c_uint8),('cycles',ctypes.c_uint64),('hook',ctypes.c_uint8*65536),('bad',ctypes.c_int),('banks',ctypes.c_int),('low',ctypes.c_uint8),('far',ctypes.c_uint8*(256*8192))]+memory.MORE
def lib():
    if not os.path.exists(so) or os.path.getmtime(so)<os.path.getmtime(SOURCE): os.makedirs(R+'/build',exist_ok=True); subprocess.check_call(['cc','-O2','-shared','-fPIC','-o',so,SOURCE])
    L=ctypes.CDLL(so); L.sim_run.argtypes=[ctypes.POINTER(Sim),ctypes.c_uint64]; return L
if __name__=='__main__':
    L=lib(); rnd=random.Random(1); bad=0; n=int(sys.argv[1]) if len(sys.argv)>1 else 20
    ops=[o for o in range(256) if MPU().disassemble[o][0]!='???' and o not in(0,0xF8,0xCB,0xDB,0x40,0x28)]
    for o in ops:
        for k in range(n):  # (at the end of the zero page py65 forgets to go round)
            m=bytearray(rnd.randbytes(65536)); pc=rnd.randrange(0x300,0xC000); m[pc]=o; m[pc+1]=min(m[pc+1],254); c=MPU(memory=bytearray(m)); s=Sim(); s.mem[:]=m
            c.pc=s.pc=pc; c.a=s.a=rnd.randrange(256); c.x=s.x=rnd.randrange(256); c.y=s.y=rnd.randrange(256); c.sp=s.s=rnd.randrange(256); c.p=s.p=rnd.randrange(256)&~8|48
            c.step(); L.sim_step(ctypes.byref(s)); w=bytes(s.mem); same=all(a==b for i,(a,b) in enumerate(zip(c.memory,w)) if a!=b and not 0xDE00<=i<0xDE20)
            u=(c.pc&65535,c.a,c.x,c.y,c.sp,c.p&0xCF); v=(s.pc,s.a,s.x,s.y,s.s,s.p&0xCF)
            if u!=v or not same or s.bad==1: bad+=1; print(hex(o),c.disassemble[o],u,v,same,m[pc:pc+3].hex(),[(hex(i),a,b) for i,(a,b) in enumerate(zip(c.memory,w)) if a!=b][:4]); break
    print(len(ops),'instructions,',bad,'wrong'); sys.exit(bad>0)
