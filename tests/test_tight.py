"""Programs compiled tight (several times, each knowing more: src/compiler/gen.c) beside the same as they come at once: do they do the same, stop at the same line, and how much
smaller are they?   python tests/test_tight.py [COUNT]"""
import ctypes,glob,os,sys
import pas
from test_far import as_units,big
import free_chance,free_pointers,free_long,free_classes,free_texts,free_arrays,free_own,free_methods,shutil,tempfile
L=pas.L; tight=ctypes.c_uint8.in_dll(L,'tight_wanted')
def both(s,i=''):
    o=[]
    for w in(0,1):
        tight.value=w
        try: t,r=pas.run(s,i)
        finally: tight.value=0
        o.append(((t,r.error,r.mistake_line,r.run_error,r.run_line),r.size+sum(len(pas.far(b).rstrip(b'\0')) for b in range(16,38)),r.cycles))
    return o
def main(n=40):
    bad=done=0; A=B=C=D=0; old=pas.FILES
    def one(what,s,i=''):
        nonlocal bad,done,A,B,C,D
        a,b=both(s,i); done+=1
        if a[0]!=b[0]: bad+=1; print('---',what,str(a[0])[-200:],'\n   tight',str(b[0])[-200:])
        elif not a[0][1]: A+=a[1]; B+=b[1]; C+=a[2]; D+=b[2]
    for p in sorted(glob.glob(pas.R+'/programs/*.pas')): one(os.path.basename(p),open(p,encoding='latin1').read(),open(p[:-4]+'.in').read() if os.path.exists(p[:-4]+'.in') else '')
    for m in(free_pointers,free_long,free_classes,free_texts,free_arrays,free_own,free_methods):
        for k in range(n): p=m.program(k); one(f'{m.__name__} {k}',p[0] if isinstance(p,tuple) else p)
    for k in range(n): one(f'free_chance {k}',free_chance.Make(k).program().replace('{I}',''))
    U=[(f'units {k}',*as_units(k)) for k in range(n)]+[(f'large {a}',*big(*a)[:2]) for a in((5,14,4),(7,12,6),(3,40,2))]
    for what,s,u in U:
        d=tempfile.mkdtemp(); L.pascal_files(d.encode())
        for name,t in u.items(): open(f'{d}/{name}.pas','w').write(t)
        try: one(what,s)
        finally: shutil.rmtree(d); L.pascal_files(old.encode() if isinstance(old,str) else old)
    print(f'tight: {done} programs, {bad} wrong; {100-B/A*100:.1f} % smaller, {100-D/C*100:.1f} % quicker'); return bad>0
if __name__=='__main__': sys.exit(main(*map(int,sys.argv[1:])))
