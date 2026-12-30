"""Shell, run-time and compiler in one program for the K2:   python tools/pack.py SHELL.pgz RUN.bin RUN.h COMPILER.pgz WORDS.bin OUT.pgz

The compiler goes to block 40 on, the end of the run-time (what lies above $2000) to block 11, the words it knows to block 44: see src/run/k2.s.  A piece that begins below
$8000 and goes on above it is cut there, because the K2's loader would lose the rest."""
import re,sys
def pgz(p):
    d=open(p,'rb').read(); i=1
    while i<len(d):
        a,n=int.from_bytes(d[i:i+3],'little'),int.from_bytes(d[i+3:i+6],'little'); yield a,d[i+6:i+6+n]; i+=6+n
def main(a):
    shell,run,head,compiler,words,out=sys.argv[1:]
    start=int(re.search(r'RT_START (0x\w+)',open(head).read())[1],16); r=open(run,'rb').read(); n=0x2000-start; parts=[]; go=0
    for a,b in pgz(shell):
        if b: parts.append((a,b))
        else: go=a
    parts+=[(start,r[:n]),(11*8192,r[n:])]+[(a-0x2000+40*8192,b) for a,b in pgz(compiler) if b]+[(44*8192,open(words,'rb').read())]; o=bytearray(b'Z')
    for a,b in parts:
        for a,b in ([(a,b[:0x8000-a]),(0x8000,b[0x8000-a:])] if a<0x8000<a+len(b) else [(a,b)]): o+=a.to_bytes(3,'little')+len(b).to_bytes(3,'little')+b
    o+=go.to_bytes(3,'little')+bytes(3); open(out,'wb').write(o); print(out+':',len(o),'bytes')

if __name__=='__main__': main(sys.argv[1:])
