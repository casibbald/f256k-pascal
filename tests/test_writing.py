"""PascalOS writes to the card: programs/doings.pas does what a list by chance says, and then another system looks at the card.   python tests/test_writing.py [HOW_MANY [FIRST]]

Is there on it what must be there, and nothing else?  And does fsck.fat find anything wrong?  Needs the emulator (K2EMU), dosfstools and mtools; without them it says so and tries nothing."""
import concurrent.futures,os,random,re,shutil,subprocess,sys,tempfile
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path[:0]=[R+'/tools',R+'/tests']
import test_files
from test_older import lies
def made(n,c):
    out=bytearray()
    for _ in range(n): out.append(c); c=c*5+17&255
    return bytes(out)
UNTIL='K2EMU' in os.environ and '--until ' in subprocess.run([os.environ['K2EMU'],'--help'],capture_output=True,text=True).stdout      # (one that can stop when it is done)
class Card:
    """what must happen.  Names: small and large letters are the same, and the first spelling stays"""
    def __init__(s,files): s.files=dict(files); s.open={}; s.here=''
    def spelled(s,p):
        for q in s.files:
            if q.lower()==p.lower(): return q
    def whole(s,p): return p if p[0]=='/' else s.here+'/'+p
    def parent(s,p):
        """the folder as it is spelled, or None"""
        d=p.rsplit('/',1)[0]
        if d=='': return ''
        q=s.spelled(d); return q if q and s.files[q] is None else None
    def busy(s,p): return any(f and f[0].lower()==p.lower() for f in s.open.values())
    def do(s,line):
        """(went well, sum or None);  None: the card may be full, and the K2 knows better"""
        k,rest=line[0],line[2:]
        if k in 'oar':
            n,p=rest.split(' ',1); n=int(n); p=s.whole(p); s.open[n]=None; q=s.spelled(p)
            if k=='r':
                if q is None: return False,None
                if s.files[q] is None: s.open[n]=(q,'folder'); return True,None
                s.open[n]=[q,'r',s.files[q],0]; return True,None                 # also what somebody has written who is still at it
            if s.busy(p): return False,None
            if k=='a':
                if q is None or s.files[q] is None: return False,None
            else:
                d=s.parent(p)
                if d is None or(q and s.files[q] is None): return False,None
                if q: del s.files[q]
                q=d+'/'+p.rsplit('/',1)[1]; s.files[q]=b''
            s.open[n]=[q,'w',s.files[q]]; return True,None
        if k=='w':
            n,m,c=map(int,rest.split()); f=s.open.get(n)
            if not f or f[1]!='w': return m==0,None
            s.files[f[0]]+=made(m,c); return True,None
        if k=='g':
            n,m=map(int,rest.split()); f=s.open.get(n)
            if not f or f[1]!='r': return m==0,0 if m==0 else None
            b=f[2][f[3]:f[3]+m]; f[3]+=len(b); return True,test_files.summed(b)
        if k=='c': s.open[int(rest)]=None; return True,None
        if k=='n':
            a,b=map(s.whole,rest.split('|')); q=s.spelled(a)
            if s.busy(a) or s.busy(b) or q is None or s.spelled(b) or s.parent(b) is None: return False,None
            new=s.parent(b)+'/'+b.rsplit('/',1)[1]
            if s.files[q] is None:
                if a.rsplit('/',1)[0].lower()!=b.rsplit('/',1)[0].lower() or any(f and f[0].startswith(q+'/') for f in s.open.values()): return False,None
                s.files={new+p[len(q):] if p==q or p.startswith(q+'/') else p:v for p,v in s.files.items()}
            else: s.files[new]=s.files.pop(q)
            return True,None
        p=s.whole(rest); q=s.spelled(p)
        if k=='d':
            if q is None or s.files[q] is None or s.busy(p): return False,None
            del s.files[q]; return True,None
        if k=='m':
            if q or s.parent(p) is None: return False,None
            s.files[s.parent(p)+'/'+p.rsplit('/',1)[1]]=None; return True,None
        if k=='k':
            if q is None or s.files[q] is not None or any(x.startswith(q+'/') for x in s.files) or s.busy(p): return False,None
            del s.files[q]; return True,None
        if k=='.':
            if q is None or s.files[q] is not None: return False,None
            s.here=q; return True,None
def doings(r,files,many):
    """a list by chance, in which most things are possible.  Every file is closed at the end"""
    c=Card(files); L=[]; names=['a.txt','B.DAT','c','Some longer name.text','x'*60+'.y','name with = and +.pas','.start','d.pas','E','fff.fff.fff']
    def some(kind):
        q=[p for p,v in c.files.items() if p!='/doings' and not p.startswith('/bin') and (v is None)==(kind=='folder')]; p=r.choice(q) if q and r.random()<.9 else '/nothing'
        return p.swapcase() if r.random()<.15 else p
    def new():
        d=r.choice(['']+[p for p,v in c.files.items() if v is None and p!='/bin']) if r.random()<.95 else '/nowhere'; n=r.choice(names) if r.random()<.5 else f'{r.choice(names)[:20]}{r.randrange(60)}'
        return d+'/'+n if r.random()<.8 else n
    while len(L)<many:
        k=r.choices('oarwgcdnmk.',[14,8,6,40,10,12,7,8,7,4,1])[0]; n=r.randrange(4); open_=[i for i,f in c.open.items() if f]
        if k in 'oar':
            if c.open.get(n): L.append(f'c {n}'); c.do(L[-1])
            x=f'{k} {n} {new() if k=="o" else some("folder" if r.random()<.04 else "file")}'
        elif k in 'wg':
            o=[i for i in open_ if c.open[i][1]==('w' if k=='w' else 'r')]
            if not o: continue
            m=r.choice([0,1,2,100,511,512,513,1000,1024,r.randrange(3000),r.randrange(30000)]); x=f'{k} {r.choice(o)} {m}'+(f' {r.randrange(256)}' if k=='w' else '')
        elif k=='c':
            if not open_: continue
            x=f'c {r.choice(open_)}'
        elif k=='d': x='d '+some('file' if r.random()<.95 else 'folder')
        elif k=='n': x='n '+some('file' if r.random()<.75 else 'folder')+'|'+new()
        elif k=='m': x='m '+new()
        else: x=k+' '+some('folder' if r.random()<.95 else 'file')
        if len(x)>250 or any(len(c.whole(y))>118 for y in x.split(' ',2 if k in 'oar' else 1)[-1].split('|')): continue       # (the longest path has 124)
        L.append(x); c.do(x)
    return L+[f'c {i}' for i,f in c.open.items() if f]
def full(job):
    """a card with little room: what was written before it was full must be there, the rest must not do harm, and what is taken away makes room again"""
    k,pgz,me=job; r=random.Random(k); d=tempfile.mkdtemp(); bad=[]; room=r.randrange(0,400); cluster=[1,1,2,4][k%4]
    try:
        L=['m /f']
        for n in range(3):
            L+=[f'o {n} /f/F{n}']+[f'w {n} {r.choice([100,512,1000,3000,20000])} {r.randrange(256)}' for _ in range(r.randrange(3,20))]
            if r.random()<.5: L.append(f'c {n}')
        L+=['m /g','c 0','c 1','c 2','d /f/F0','d /f/F1','d /f/F2','o 3 /again']+[f'w 3 511 {r.randrange(256)}' for _ in range(4)]+['c 3']
        files={'/bin':None,'/bin/doings':me,'/doings':'\n'.join(L).encode()+b'\n'}; megabytes=[34,34,40,60][k%4]
        def without(big): test_files.image(d+'/card.img',{**files,'/big':b'B'*big},megabytes,cluster)
        without(1); subprocess.run(['dd','if='+d+'/card.img','of='+d+'/part','bs=1M','skip=1'],check=True,stderr=subprocess.DEVNULL)
        free=int(re.sub(r'\D','',re.search(r'([\d  ]+)bytes free',subprocess.run(['mdir','-i',d+'/part','::'],capture_output=True,text=True,env=dict(os.environ,MTOOLS_SKIP_CHECK='1')).stdout)[1]))//(512*cluster); big=max(1,(free+1-room)*512*cluster); without(big)
        said,core=run(d,pgz,k); c=Card({**files,'/big':None}); c.files['/big']=b'B'*big; c.files.update({f'/junk{i}':b'x'*3000 for i in range(1,24,2)}); short=set(); n28=0
        for x,l in zip(L,said):
            f=c.open.get(int(x[2])) if x[0]=='w' else None
            if l.endswith('no 28'): n28+=1
            if x[0]=='w' and f and f[0] in short: continue
            before=dict(c.files); well,_=c.do(x)
            if l==x[0]+' yes' and well: continue
            if well and l==x[0]+' no 28' or x[0]=='w' and not f:
                if f: short.add(f[0])
                else:
                    c.files=before
                    if x[0]=='o': c.open[int(x[2])]=None; c.maybe=x[4:]
                continue
            if not well and ' no ' in l: continue
            bad.append((x,l,well)); break
        if 'done' not in said: bad.append(('not done',len(L),said[-3:]))
        here,wrong=lies(d+'/out.img')
        if wrong: bad.append(wrong)
        w=[] if wrong else [p for p in sorted(set(here)|set(c.files)) if here.get(p,0)!=c.files.get(p,0) and not(p in short and p in here and c.files.get(p,b'').startswith(here[p]))]
        if w: bad.append(('not as it must be',w[:5]))
        return k,core,len(L),bad,['full']*n28
    finally: shutil.rmtree(d)
def run(d,pgz,k,frames=12000):
    core=['--core2x','--core1x'][(k+k//5)%2]
    o=subprocess.run([os.environ['K2EMU'],pgz,core,'--font',os.environ['K2FONT'],'--sd',d+'/card.img','--sd-out',d+'/out.img','--frames',str(frames),'--ram-frames',f'{56*8192}:{65536}',*(['--until','\ndone\n'] if UNTIL and frames==12000 else [])],capture_output=True).stdout
    said=o[-65536:].split(b'\0')[0].decode('latin1').split('\n'); i=next((i for i,l in enumerate(said) if l[:1] and l[0] in 'oarwgcdnmk.' and re.search(r' (yes|no \d+)$',l)),0); return said[i:],core
def cut(job):
    """the power goes off somewhere in the middle.  Files that had nothing to do with it must still be there, as they were, and no two files may share a piece"""
    k,pgz,me=job; r=random.Random(k); d=tempfile.mkdtemp(); bad=[]
    try:
        files={**{p:b for p,b in test_files.by_chance(k).items() if len(p)<60 and p.count('/')<2},**{f'/still{i}':r.randbytes(r.randrange(1,9000)) for i in range(5)}}; L=[x for x in doings(r,files,60) if 'still' not in x.lower()]
        base={**files,'/bin':None,'/bin/doings':me,'/doings':'\n'.join(L).encode()+b'\n'}; test_files.image(d+'/card.img',base,34,1); said,core=run(d,pgz,k,r.randrange(40,500)); part=d+'/part'
        with open(d+'/out.img','rb') as f: f.seek(2048*512); open(part,'wb').write(f.read())
        f=subprocess.run(['fsck.fat','-n',part],capture_output=True,text=True).stdout
        n=sum(1 for l in said if re.search(r' (yes|no \d+)$',l)); now=L[n] if n<len(L) else ''      # in the middle of a new name both are there, and mean the same file
        two=re.findall(r'^(/.*?)  and\n(/.*)\n  share',f,re.M); named={x.rsplit('/',1)[-1].upper() for x in now[2:].split('|')} if now[:1]=='n' else set()
        if f.count('share')!=len(two) or 'Bad' in f or any({x.rsplit('/',1)[1].upper() for x in t}!=named for t in two): bad.append(f)
        for p,b in base.items():
            if b is not None and ('still' in p or p in('/doings','/bin/doings')):
                with open(d+'/x','wb') as o: subprocess.run(['mcopy','-n','-o','-i',part,'::'+p,d+'/x'],capture_output=True,env=dict(os.environ,MTOOLS_SKIP_CHECK='1'),timeout=20)
                if open(d+'/x','rb').read()!=b: bad.append((p,'is not as it was'))
        return k,core,sum(1 for l in said if re.search(r' (yes|no \d+)$',l)),bad,['the power went']
    finally: shutil.rmtree(d)
def one(job):
    if job[0]%5==2: return full(job)
    if job[0]%5==1: return cut(job)
    k,pgz,me=job; r=random.Random(k); d=tempfile.mkdtemp(); bad=[]
    try:
        files={p:b for p,b in test_files.by_chance(k).items() if len(p)<60}; files={p:b for p,b in files.items() if p.rsplit('/',1)[0]=='' or p.rsplit('/',1)[0] in files}; files.update({f'/junk{i}':b'x'*3000 for i in range(1,24,2)})
        L=doings(r,files,r.choice([20,60,150])); base={**files,'/bin':None,'/bin/doings':me,'/doings':'\n'.join(L).encode()+b'\n'}
        test_files.image(d+'/card.img',{p:b for p,b in base.items() if not p.startswith('/junk')},34,[1,1,2][k%3]) if k%6 else test_files.image(d+'/card.img',{p:b for p,b in base.items() if not p.startswith('/junk')},[70,70][k//6%2],[8,16][k//6%2])
        said,core=run(d,pgz,k)
        c=Card(base); reasons=[]
        for x,l in zip(L,said):
            well,s=c.do(x); want=x[0]+(f' {s}' if s is not None and x[0]=='g' else '')+(' yes' if well else ' no')
            if x[0]=='g' and not well: l=l[:1]+l[l.index(' ',2):] if l.count(' ')>2 else l
            if l!=want and not(not well and l.startswith(want+' ')): bad.append((x,l,want)); break
            if not well: reasons.append(f'{x[0]} {l.split()[-1]}')
        if 'done' not in said: bad.append(('not done',len(L),said[-3:]))
        here,wrong=lies(d+'/out.img')
        if wrong: bad.append(wrong)
        w=[(p,'missing' if p not in here else 'too much' if p not in c.files else 'different') for p in sorted(set(here)|set(c.files)) if here.get(p,0)!=c.files.get(p,0)]
        if w and not bad or wrong: bad.append(w[:5])
        return k,core,len(L),bad,reasons
    finally: shutil.rmtree(d)
def main(n,first=0):
    if 'K2EMU' not in os.environ: print('No emulator (K2EMU): not tried.'); return 0
    if not all(map(shutil.which,('mkfs.fat','fsck.fat','mcopy'))): print('No mkfs.fat or mcopy (dosfstools, mtools): writing to a card not tried.'); return 0
    from make_program import program
    import collections,make_os; d=tempfile.mkdtemp(); f=R+'/pascalos/programs/doings.pas'; make_os.main(['-d','TOLD',d+'/w.pgz',f]); me=program(f); bad=all_=0; why=collections.Counter()
    try:
        with concurrent.futures.ProcessPoolExecutor(os.cpu_count() or 1) as pool:
            for k,core,m,b,reasons in pool.map(one,[(k,d+'/w.pgz',me) for k in range(first,first+n)]):
                all_+=m; why.update(reasons)
                if b:
                    bad+=1
                    if bad<9: print('---',k,core,*b,sep='\n    ')
    finally: shutil.rmtree(d)
    if '-v' in sys.argv: print(dict(why))
    print(f'PascalOS writes: {n} cards, {all_} doings, {sum(why.values())} of them rightly refused, {bad} cards wrong'); return bad>0
if __name__=='__main__': a=[int(x) for x in sys.argv[1:] if x[0]!='-']; sys.exit(main(*(a or [24])))
