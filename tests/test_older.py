"""The calls of the kernel before this one: does ours answer the same?      python tests/test_older.py [-v]

pascalos/steps/asks.pas asks both, on the same card, and keeps what they say.  Needs the emulator (K2EMU), an image of the K2's flash, mkfs.fat and mcopy."""
import os,random,subprocess,sys
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path[:0]=[R+'/tests',R+'/tools']
import test_files
def asked(core,frames,events='',start='/old.pgz',more=()):
    """what lies from $7000 on at the end.  events: keys for the emulator, after the program was started"""
    subprocess.run([sys.executable,R+'/tests/keys.py',R+'/build/k2.keys','RUN='+start],check=True); open(R+'/build/k2.keys','a').write(events)
    o=subprocess.run([os.environ['K2EMU'],core,'--flash',os.environ['K2FLASH'],'--font',os.environ['K2FONT'],'--sd',R+'/build/older.img','--keys',R+'/build/k2.keys','--frames',str(frames),'--ram-frames','28672:4096',*more],capture_output=True).stdout
    return o[-4096:]
def told(m):
    if m[0xFFD]!=0x5A: print('it did not come to its end')
    at=int.from_bytes(m[0xFFE:],'little')-0x7000; i=0; L=[]
    while i<min(at,0xFF0): L.append((chr(m[i]),m[i+2:i+2+m[i+1]])); i+=2+m[i+1]
    return L
def card():
    subprocess.run([sys.executable,R+'/tools/pack_self.py',R+'/build/asks.pgz',R+'/pascalos/steps/asks.pas'],check=True,stdout=subprocess.DEVNULL)
    r=random.Random(4); files={'/a.txt':b'The quick brown fox jumps over the lazy dog, and nobody knows why. '*6,'/empty.txt':b'','/one':None,'/one/two':None,'/one/two/Deep Name.txt':b'x'*700,'/one/long.bin':r.randbytes(6000),'/one/Another long name of a file.pgz':r.randbytes(513)}
    files['/old.pgz']=open(R+'/build/asks.pgz','rb').read()
    test_files.image(R+'/build/older.img',files,40,8)
def ours():
    """PascalOS, which starts /old.pgz"""
    import make_os; t=R+'/pascalos/programs/older_test.pas'
    try:
        open(t,'w').write(open(R+'/pascalos/programs/desk.pas').read().replace("/System/Forge/forge.pgz","/old.pgz")); make_os.main([R+'/build/older.pgz',t])
    finally: os.remove(t)
def asked_ours(core,frames,events=''):
    open(R+'/build/k2.keys','w').write(events)
    return subprocess.run([os.environ['K2EMU'],R+'/build/older.pgz',core,'--font',os.environ['K2FONT'],'--sd',R+'/build/older.img','--keys',R+'/build/k2.keys','--frames',str(frames),'--ram-frames','28672:4096'],capture_output=True).stdout[-4096:]
def lines(L):
    """what both must say.  Numbers of files are each kernel's own affair, and so is what lies behind the three or four bytes of a size"""
    out=[]; known={}
    for k,b in L:
        if k in 'maTld' : continue
        if k=='e' and len(b)==7:
            b=list(b); data=b[0] in(0x2C,0x3E,0x40,0x42); b[1]=b[1] if data else 0; b[2]=b[2] if b[0] in(0x40,0x42) else 0
            b[3]=0 if b[0] in(0x38,0x48) else known.setdefault(b[3],len(known)+1) if 0 else 0
            if b[0] in(0x2A,0x3C,0x32,0x46,0x38,0x48,0x3A,0x44): b[5]=b[6]=0
        if k=='x': b=b[:3] if out[-1][0]!='n' or out[-2][1][0]!=0x3E else b''
        out.append((k,bytes(b)))
    return out
KEYS='Backspace Enter Left F7 F1 Up 3 W A 4 Z 5 R D 6 C T X 7 Y 8 B H 9 I J 0 M O N Minus P Period Semicolon LeftBracket Comma Equal RightBracket Apostrophe Home Tab Slash 1 2 Space Q Escape Down Right'.split()
def typing(at):
    """each key alone, and then with the three that change what it means"""
    out=''
    for hold in('','LeftShift','LeftCtrl','LeftAlt'):
        if hold: out+=f'{at} {hold} down\n'; at+=4
        for k in [k for k in KEYS if not hold or k not in('F1','F7')][::1 if not hold else 3 if hold!='LeftShift' else 2]:     # (shift and F1 is F2 with ours: so it stands on the K2's own keys)
            out+=f'{at} {k} down\n{at+3} {k} up\n'; at+=6
        if hold: out+=f'{at} {hold} up\n'; at+=4
    return out,at
def keys(L): return [b.hex(' ') for k,b in L if k=='k']
def main(a):
    card(); ours(); bad=0
    want=lines(told(asked('--core1x',2100)))
    for core in('--core1x','--core2x'):
        have=lines(told(asked_ours(core,2100)))
        if have!=want:
            bad+=1; i=next((i for i,(x,y) in enumerate(zip(want,have)) if x!=y),min(len(want),len(have))); print('---',core,len(want),len(have),'different from answer',i,'on'); section=''
            for k in range(max(0,i-5),min(i+8,max(len(want),len(have)))): print('   ',[(*w[k:k+1],) and (w[k][0],w[k][1].hex(' ')) for w in(want,have) if k<len(w)])
    ev,end=typing(2400); want_k=keys(told(asked('--core1x',end+30,ev)))
    for core in('--core1x','--core2x'):
        have=keys(told(asked_ours(core,end+30,ev)))
        if have!=want_k: bad+=1; print('--- keys',core,len(want_k),len(have),[(x,y) for x,y in zip(want_k,have) if x!=y][:12])
    print('The old calls:',len(want),'answers and',len(want_k),'keys,',bad,'of 2 cores different'); return bad>0
if __name__=='__main__': sys.exit(main(sys.argv[1:]))
