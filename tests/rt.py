"""Calls single routines of the run-time (build/run.bin) on the simulated 65C02."""
import ctypes,os,re,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from test_sim import Sim,lib,R
class Run:
    def __init__(s):
        s.L=lib(); s.m=Sim(); s.at={k:int(v,16) for k,v in re.findall(r'#define RT_(\w+) (0x\w+)',open(R+'/build/run.h').read())}
        s.start=s.at['START']; sys.path.insert(0,R+'/tools'); from pack import pieces; s.m.banks=1; s.m.mem[8:14]=[0,11,12,13,14,15]; s.load(pieces(R+'/build/run.bin',R+'/build/run.h')); s.end=0xBF00; s.m.hook[s.end]=1; s.m.hook[s.at['P_EXIT']]=2; s.m.hook[s.at['P_PUTC']]=3; s.sp=0x4000
        s.word(0x52,0xB000); s.word(s.at['RT_CODEEND'] if 'RT_CODEEND' in s.at else s.at['CODEEND'],0x3000)
    def load(s,p):
        (a,b),*far=p; s.m.mem[a:a+len(b)]=list(b)
        for a,b in far: s.m.far[a:a+len(b)]=list(b)
    def put(s,a,b):
        if 0x2000<=a<0xC000: a+=11*8192-0x2000; s.m.far[a:a+len(b)]=list(b)
        else: s.m.mem[a:a+len(b)]=list(b)
    def get(s,a,n): f=11*8192-0x2000+a; return bytes(s.m.far[f:f+n] if 0x2000<=a<0xC000 else s.m.mem[a:a+n])
    def word(s,a,v): s.put(a,[v&255,v>>8&255])
    def call(s,name,ax=0,**zp):
        """AX back; or the number of the error, negative"""
        m=s.m; m.s=0xF0; m.mem[0x1F1]=(s.end-1)&255; m.mem[0x1F2]=(s.end-1)>>8; m.a=ax&255; m.x=ax>>8&255; m.pc=s.at[name]; m.p=0x30; c=m.cycles; s.out=bytearray()
        for k,v in zp.items(): s.word(s.at[k],v)
        while True:
            h=s.L.sim_run(ctypes.byref(m),60000000)
            if h==3: s.out.append(m.a); m.pc=m.mem[0x101+m.s]+m.mem[0x102+m.s]*256+1; m.s+=2; continue
            break
        s.cycles=m.cycles-c
        if h==2: return -m.mem[s.at['ERROR_CODE']]
        assert h==1,(name,h,hex(m.pc)); return m.a|m.x<<8
    def push(s,b): s.word(0x10,s.sp); s.put(s.sp,b); s.word(0x10,s.sp+len(b))
