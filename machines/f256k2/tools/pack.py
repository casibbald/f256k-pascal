"""Shell, run-time and compiler in one program for the K2:   python machines/f256k2/tools/pack.py SHELL.pgz RUN.bin RUN.h COMPILER.pgz WORDS.bin OUT.pgz

The compiler goes to blocks 40 to 42, its parts that take turns to 43 and 52 on, src/run/65c02/far.s to block 55, the words it knows to block 59: see run/k2.s.  A piece that begins below
$8000 and goes on above it is cut there, because the K2's loader would lose the rest."""
import re,sys
WORDS=59; PARTS=(43,52,53,54,51,61,60,59,8,50,9)      # as in program/share.h
def pgz(p):
    d=open(p,'rb').read(); i=1
    while i<len(d):
        a,n=int.from_bytes(d[i:i+3],'little'),int.from_bytes(d[i+3:i+6],'little'); yield a,d[i+6:i+6+n]; i+=6+n
def compiler_at(p):
    """its pieces, and where in all of the K2's memory: tools of oscar64 put part n at n * 65536 (scripts/deps.sh)"""
    for a,b in pgz(p):
        if not b: continue
        to=a-0x2000+40*8192 if a<0x10000 else PARTS[(a>>16)-1]*8192+(a&0xFFFF)-0x8000
        if to==54*8192 and len(b)>0x1820: yield to,b[:0x1000]; yield to+0x1820,b[0x1820:]          # between them is run/gfx.s
        else: yield to,b
def pieces(run,head):
    """the run-time: what is always there; far.s in its block; gfx.s in the upper half of its own; long.s in the last quarter of its; heap.s"""
    at={k:int(v,16) for k,v in re.findall(r'#define RT_(\w+) (0x\w+)',open(head).read())}; assert at['START']==0x280; r=open(run,'rb').read(); a=at['LOW_END']-0x280; o=[(0x280,r[:a])]
    for block,at_,end in (('FARS',0x2000,'FAR_END'),('G_BLOCK',0x3000,'GFX_END'),('L_BLOCK',0x3700,'LONG_END'),('H_BLOCK',0x2000,'HEAP_END')): n=at[end]-at_; o.append((at[block]*8192+at_-0x2000,r[a:a+n])); a+=n
    assert a==len(r); return o
def main(a):
    shell,run,head,compiler,words,out=sys.argv[1:]
    parts=[]; go=0
    for a,b in pgz(shell):
        if b: parts.append((a,b))
        else: go=a
    parts+=pieces(run,head)+list(compiler_at(compiler))+[(WORDS*8192,open(words,'rb').read())]; o=bytearray(b'Z')
    for a,b in parts:
        for a,b in ([(a,b[:0x8000-a]),(0x8000,b[0x8000-a:])] if a<0x8000<a+len(b) else [(a,b)]): o+=a.to_bytes(3,'little')+len(b).to_bytes(3,'little')+b
    o+=go.to_bytes(3,'little')+bytes(3); open(out,'wb').write(o); print(out+':',len(o),'bytes')

if __name__=='__main__': main(sys.argv[1:])
