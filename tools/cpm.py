"""A small CP/M 2.2 on a simulated Z80: runs a .COM with a folder as its disk.  The keys are given beforehand and handed over when the
program waits for one; it is never told that some are waiting, or Turbo Pascal would take them for "stop".

    CPM(folder, "TURBO.COM", "NWHELLO\\rR").run()      what it wrote to the screen, control characters and all"""
import z80,os
class CPM:
    def __init__(s,folder,com,keys='',limit=400_000_000):
        s.f=folder; s.keys=bytearray(keys.encode('latin1')); s.out=bytearray(); s.dma=0x80; s.limit=limit; s.m=m=z80.Z80Machine(); s.srch=[]; s.idle=0
        for a in range(0,256): m.memory[a]=0
        d=open(os.path.join(folder,com),'rb').read(); m.set_memory_block(0x100,d)
        m.set_memory_block(0,bytes([0xC3,3,0xFE,0,0,0xC3,0,0xF0]))      # warm start at FE03, BDOS at F000
        m.memory[0xF000]=0xC9
        for i in range(17): m.set_memory_block(0xFE00+3*i,bytes([0xC3,0x40+i,0xFE])); m.memory[0xFE40+i]=0xC9
        for a in[0xF000]+[0xFE40+i for i in range(17)]: m.set_breakpoint(a)
        m.sp=0xEFFE; m.set_memory_block(0xEFFE,bytes([0,0])); m.pc=0x100; s.done=False; s.set_fcb(0x5C,''); s.set_fcb(0x6C,'')
    def set_fcb(s,a,n): s.m.set_memory_block(a,b'\0'+b' '*11+bytes(4))
    def key(s): 
        if not s.keys: s.done=True; return 0x1A
        return s.keys.pop(0)
    def fcb(s,a):
        b=bytes(s.m.memory[a+1:a+12]); n=bytes(c&127 for c in b).decode('latin1'); return n[:8].strip()+'.'+n[8:].strip()
    def bdos(s):
        m=s.m; c=m.c; de=m.de; M=m.memory; r=0
        if c==0: s.done=True
        elif c==1: r=s.key(); s.out.append(r)
        elif c==2: s.out.append(m.e)
        elif c==6:
            if m.e==0xFF: r=s.key()
            else: s.out.append(m.e)
        elif c==9:
            while M[de]!=36: s.out.append(M[de]); de+=1
        elif c==11: r=0
        elif c==12: r=0x22
        elif c in(13,14,32): r=0
        elif c==25: r=0
        elif c==24: r=1
        elif c==26: s.dma=de
        elif c in(15,22):
            p=os.path.join(s.f,s.fcb(de)); 
            if c==22: open(p,'wb').close()
            if os.path.exists(p): n=(os.path.getsize(p)+127)//128; M[de+12]=0; M[de+14]=0; M[de+15]=min(n,128); M[de+32]=0
            else: r=0xFF
        elif c==16: r=0 if os.path.exists(os.path.join(s.f,s.fcb(de))) else 0xFF
        elif c==17 or c==18:
            if c==17:
                pat=bytes(x&127 for x in M[de+1:de+12]); s.srch=[]
                for n in sorted(os.listdir(s.f)):
                    a,_,b=n.partition('.'); q=(a.ljust(8)[:8]+b.ljust(3)[:3]).encode()
                    if all(x==63 or x==y for x,y in zip(pat,q)): s.srch.append(q)
            if s.srch: m.set_memory_block(s.dma,b'\0'+s.srch.pop(0)+bytes(20))
            else: r=0xFF
        elif c==19: 
            p=os.path.join(s.f,s.fcb(de)); r=0xFF
            if os.path.exists(p): os.remove(p); r=0
        elif c==23: os.rename(os.path.join(s.f,s.fcb(de)),os.path.join(s.f,s.fcb(de+16)))
        elif c in(20,21,33,34,40):
            p=os.path.join(s.f,s.fcb(de)); seq=c in(20,21); rec=(M[de+12]*128+M[de+14]*4096+M[de+32]) if seq else M[de+33]|M[de+34]<<8
            if c in(20,33):
                with open(p,'rb') as f: f.seek(rec*128); d=f.read(128)
                if d: m.set_memory_block(s.dma,d.ljust(128,b'\x1a'))
                else: r=1
            else:
                with open(p,'r+b') as f: f.seek(rec*128); f.write(bytes(M[s.dma:s.dma+128]))
            if seq and not r: rec+=1; M[de+32]=rec%128; M[de+12]=rec//128%32; M[de+14]=rec//4096
            elif not seq: M[de+32]=rec%128; M[de+12]=rec//128%32; M[de+14]=rec//4096
        elif c==35:
            p=os.path.join(s.f,s.fcb(de)); n=(os.path.getsize(p)+127)//128 if os.path.exists(p) else 0; M[de+33]=n&255; M[de+34]=n>>8&255; M[de+35]=0
        elif c==36: n=M[de+12]*128+M[de+14]*4096+M[de+32]; M[de+33]=n&255; M[de+34]=n>>8; M[de+35]=0
        elif c==31: m.hl=0xFF00; return
        else: s.out+=b'<BDOS %d>'%c
        m.a=r; m.hl=r
    def bios(s,i):
        m=s.m
        if i<2: s.done=True
        elif i==2: m.a=0
        elif i==3: m.a=s.key()
        elif i==4: s.out.append(m.c)
    def run(s):
        m=s.m; t=0
        while not s.done and t<s.limit:
            m.ticks_to_stop=1_000_000; e=m.run(); t+=1_000_000
            if e&m._BREAKPOINT_HIT:
                p=m.pc
                if p==0xF000: s.bdos()
                elif 0xFE40<=p<0xFE51: s.bios(p-0xFE40)
                m.pc=m.memory[m.sp]|m.memory[m.sp+1]<<8; m.sp=(m.sp+2)&0xFFFF; t-=999_000
        return s.out.decode('latin1')
