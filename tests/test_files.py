"""The card under PascalOS: images with files by chance, and programs/files.pas says what it sees there.  Is it what was put there?   python tests/test_files.py [HOW_MANY]
Needs the emulator (K2EMU), mkfs.fat and mcopy (dosfstools, mtools); without them it says so and tries nothing."""
import os,random,re,struct,subprocess,sys,tempfile,shutil
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'); sys.path[:0]=[R+'/tools',R+'/tests']
def summed(b):
    s=0
    for x in b: s=s*3+x&65535
    return s
def image(out,files,megabytes,cluster=None):
    """a whole card with one partition of FAT32;  files: path -> bytes, or None for a folder"""
    part=out+'.part'; open(part,'wb').truncate(megabytes<<20)
    subprocess.run(['mkfs.fat','-F','32','-n','K2TEST']+(['-s',str(cluster)] if cluster else [])+[part],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL); env=dict(os.environ,MTOOLS_SKIP_CHECK='1')
    with tempfile.NamedTemporaryFile() as f:             # so that what follows lies in pieces
        f.write(b'x'*3000); f.flush()
        for i in range(24): subprocess.run(['mcopy','-i',part,f.name,f'::junk{i}'],check=True,env=env)
        subprocess.run(['mdel','-i',part]+[f'::junk{i}' for i in range(0,24,2)],check=True,env=env)
    for p,b in files.items():
        if b is None: subprocess.run(['mmd','-i',part,'::'+p],check=True,env=env)
        else:
            with tempfile.NamedTemporaryFile() as f: f.write(b); f.flush(); subprocess.run(['mcopy','-i',part,f.name,'::'+p],check=True,env=env)
    m=bytearray(2048*512); m[446:462]=struct.pack('<B3sB3sII',0,b'\xfe\xff\xff',12,b'\xfe\xff\xff',2048,megabytes*2048); m[510:512]=b'\x55\xaa'
    with open(out,'wb') as o: o.write(m); shutil.copyfileobj(open(part,'rb'),o)
    os.remove(part)
def told(pgz,card,frames,core):
    """what was written to 1: kernel/screen.pas keeps it in blocks 56 to 63, when it was made with -d TOLD"""
    o=subprocess.run([os.environ['K2EMU'],pgz,core,'--font',os.environ['K2FONT'],'--sd',card,'--frames',str(frames),'--ram-frames',f'{56*8192}:{65536}'],capture_output=True).stdout
    return o[-65536:].split(b'\0')[0].decode('latin1')
LETTERS='abcdefghijklmnopqrstuvwxyzABCXYZ0123456789 _-.,+=()'
def by_chance(k):
    r=random.Random(k); files={'/a.txt':b'this is a text\n','/one':None,'/one/two':None,'/one/deep.txt':bytes(r.randrange(256) for _ in range(r.randrange(20,3000)))}; folders=['','/one','/one/two']
    for i in range(r.randrange(4,16)):
        n=r.choice([f'F{i}.DAT',f'f{i}',''.join(r.choice(LETTERS) for _ in range(r.randrange(1,70))).strip(' .')+f'{i}',f'A long name with Small and LARGE letters {i}.text'])
        d=r.choice(folders)
        if r.random()<.25: folders.append(f'{d}/{n}'); files[f'{d}/{n}']=None
        else: files[f'{d}/{n}']=r.randbytes(r.choice([0,1,511,512,513,r.randrange(5000),r.randrange(40000)]))
    return files
def main(n):
    if 'K2EMU' not in os.environ: print('No emulator (K2EMU): not tried.'); return 0
    if not shutil.which('mkfs.fat') or not shutil.which('mcopy'): print('No mkfs.fat or mcopy (dosfstools, mtools): files on a card not tried.'); return 0
    from make_program import program
    import make_os; d=tempfile.mkdtemp(); bad=seen=0; pgz=d+'/f.pgz'; f=R+'/pascalos/programs/files.pas'; make_os.main(['-d','TOLD',pgz,f]); me=program(f)
    try:
        for k in range(n):
            files=by_chance(k); files['/bin']=None; files['/bin/files']=me; image(d+'/card.img',files,[34,64,200][k%3],[1,2,4,8][k//3%4] if k%3 else 1); core=['--core2x','--core1x'][k%5==4]
            out=told(pgz,d+'/card.img',4000,core); L=out.split('\n'); got={}; tail=[l for l in L if l[:2]=='= ']
            for l in L:
                m=re.fullmatch(r'(/.*) (?:(folder)|(\d+) (\d+) (\d+))',l)
                if m: got[m[1]]=None if m[2] else (int(m[3])*65536+int(m[4]),int(m[5]))
            want={p:None if b is None else (len(b),summed(b)) for p,b in files.items()}; want.update({f'/junk{i}':(3000,summed(b'x'*3000)) for i in range(1,24,2)}); seen+=len(want); deep=files['/one/deep.txt']; a=files['/a.txt']
            tails=['= nothing there 2','= no folder 2','= in /one',f'= up and down {summed(deep)}',f'= from 5 on {summed(deep[5:])}',f'= three before the end {len(deep)-3}',f'= and there {summed(deep[-3:])}',f'= in turns {summed(deep[:3]+a[:3]+deep[3:6])}','= got these words in /one','= started from the card, and ended with 42','= a text is no program 8','= so many at a time 8']
            if got!=want or tail[:-1]!=tails or 'done' not in tail[-1]: bad+=1; print('---',k,core,[(p,got.get(p,'?'),want.get(p,'?')) for p in sorted(set(got)|set(want)) if got.get(p,'?')!=want.get(p,'?')][:6],[x for x in tail if x not in tails],[x for x in tails if x not in tail])
    finally: shutil.rmtree(d)
    print(f'PascalOS and the card: {n} cards, {seen} files and folders, {bad} wrong'); return bad>0
if __name__=='__main__': sys.exit(main(int(sys.argv[1]) if len(sys.argv)>1 else 12))
