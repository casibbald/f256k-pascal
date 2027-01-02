"""The compiler in its own language (self/, made by tools/c2pas.py from src/compiler/) beside the one in C: the same bytes, the same mistakes; and then it compiles itself.
python tests/test_self.py [PROGRAMS]          without names: all of programs/, some by chance, and itself (about two minutes)"""
import ctypes,glob,os,re,shutil,subprocess,sys,tempfile,atexit
import pas
R=pas.R; W=tempfile.mkdtemp(); atexit.register(shutil.rmtree,W,True); L=pas.L; more=ctypes.c_uint8.in_dll(L,'far_more'); tight=ctypes.c_uint8.in_dll(L,'tight_wanted')
def prepare():
    """the units freshly made, beside them what the programs include;  and whether self/ still has the same"""
    old=0; subprocess.run([sys.executable,R+'/tools/c2pas.py',W],check=True)
    for f in glob.glob(W+'/*.pas'):
        o=R+'/self/'+os.path.basename(f)
        if not os.path.exists(o) or open(o).read()!=open(f).read(): old+=1; print(o,'is not what tools/c2pas.py makes now:  make self')
    for f in [f for d in reversed(pas.machine.UNITS) for f in glob.glob(d+'/*.pas')]+glob.glob(R+'/programs/*.inc')+[R+'/programs/'+n+'.pas' for n in('scanner','log','counter')]+[R+'/self/outside.pas',R+'/self/compare.pas']: shutil.copy(f,W)
    shutil.copy(R+'/build/tables.bin',W+'/words.bin')
    for d in(R+'/units/math',R+'/programs/shapes'): shutil.copytree(d,W+'/'+os.path.basename(d),dirs_exist_ok=True)
    L.pascal_files(W.encode()); return old
word=lambda b,i: b[i]|b[i+1]<<8
def by_c(src,large=0,small=0):
    more.value=39*large; tight.value=small; t,r=pas.run(src,'',1); more.value=tight.value=0; w=(r.error,r.line,r.mistake_line,r.mistake_col,r.mistake_in)
    return w if r.error else w+(r.main,pas.memory(0x2000,r.size),r.far_low,r.far_pic,{b:x for b in range(16,64) if b not in(51,54,55,58) for x in[pas.far(b).rstrip(b'\0')] if x} if r.far_pic or r.far_low<38 else {})
def by_itself(src,small=0):
    for f in glob.glob(W+'/out.bin')+glob.glob(W+'/far*.bin'): os.remove(f)
    open(W+'/in.pas','w',newline='',encoding='latin1').write(src); more.value=39; tight.value=1; t,q=pas.run(open(W+'/compare.pas').read(),'tight\n' if small else '\n',200_000_000_000); more.value=tight.value=0
    if q.error or q.run_error: return('the compiler itself',q.error,q.run_error,pas.in_file(),q.mistake_in or q.run_line),q.cycles
    o=open(W+'/out.bin','rb').read(); w=(o[0],word(o,1),word(o,3),o[5],word(o,6))
    if o[0]: return w,q.cycles
    return w+(word(o,8),o[17:17+word(o,10)-0x2000],o[15],o[16],{int(re.search(r'far(\d+)',f)[1]):open(f,'rb').read().rstrip(b'\0') for f in glob.glob(W+'/far*.bin')}),q.cycles
def same(what,src,large=0,small=0):
    a=by_c(src,large,small); b,c=by_itself(src,small)
    if small and len(a)>9 and len(b)>9: b=b[:9]+({k:x for k,x in b[9].items() if k in a[9]},)        # (the first time it needed more blocks)
    if a==b: return c
    print('---',what,'\n   by C     ',str(a[:6])[:200],'\n   by itself',str(b[:6])[:200])
    if len(a)>6 and len(b)>6: i=next((i for i in range(min(len(a[6]),len(b[6]))) if a[6][i]!=b[6][i]),-1); print('   sizes',len(a[6]),len(b[6]),'the first difference at',hex(0x2000+i),a[6][i:i+8].hex(' '),'|',b[6][i:i+8].hex(' '),'| blocks',sorted(a[9]),sorted(b[9]))
    return 0
def main(names):
    bad=prepare(); some=[(os.path.basename(f),open(f,encoding='latin1').read()) for f in(names or sorted(glob.glob(R+'/programs/*.pas')))]
    if not names:
        import free_pointers,free_classes,free_texts,free_arrays,free_long
        for m in(free_pointers,free_classes,free_texts,free_arrays,free_long):
            for k in range(6): p=m.program(k); some.append((f'{m.__name__} {k}',p[0] if isinstance(p,tuple) else p))
        import test_bare as b; some+=[('without the run-time, '+k,b.both('',x)[1]) for k,x in b.HAND.items()]+[('without the run-time, a mistake',b.BARE+x) for x,_ in b.REFUSED]+[(f'without the run-time {k}',b.by_chance(k)[1]) for k in range(6)]
        from test_newer import CASES
        some+=[(s[:60],s if 'end.' in s else 'begin\n'+s+'\nend.') for s,_ in CASES]
    for n,s in some:
        bad+=not same(n,s)
        if names or n.endswith('.pas'): bad+=not same(n+', tight',s,0,2)
    print(f'the compiler in its own language: {len(some)} programs, {bad} not the same')
    if not names:
        c=same('itself',open(W+'/compare.pas').read(),1,2); bad+=not c; print(f'and it compiles itself: {"the same, byte for byte" if c else "NOT the same"}; {c/1e9:.1f} thousand million cycles')
    return bad>0
if __name__=='__main__': sys.exit(main(sys.argv[1:]))
