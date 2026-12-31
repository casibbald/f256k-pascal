"""Code of units in blocks of its own: do programs do the same there as in one piece, and does what is too large for one piece run?   python tests/test_far.py [PROGRAMS]"""
import os,re,sys,tempfile,shutil
import pas,free_chance
from test_units import CASES
def layout(n): pas.L.pascal_layout(n)
def as_units(seed):
    """a program by chance, its functions and variables in units"""
    s=free_chance.Make(seed).program().replace('{I}',''); h,rest=s.split('var g:',1); i=rest.index('begin\n  g2 := 0;'); body=rest[i:]; decl='var g:'+rest[:i]
    k=decl.index('\nfunction ') if '\nfunction ' in decl else decl.rindex('\nvar '); j=decl.rindex('\nvar '); types=h[h.index('type'):]
    F=re.findall(r'\nfunction .*?;(?=\n)',decl[k:j]); return f'program p; uses a, b;\n{decl[j:]}\n{body}',{'a':f'unit a; interface\n{types}{decl[:k]}\nimplementation end.','b':'unit b; interface uses a;'+''.join(F)+'\nimplementation\n'+decl[k:j]+'\nend.'}
def big(units,procs,lines,extra=''):
    """much code, and a sum that says whether each piece of it ran"""
    U={}
    for u in range(units):
        t=f'unit u{u};\ninterface\n'+(f'uses u{u-1};\n' if u else '')+'type name = string[9];\n'+''.join(f'function f{u}_{p}(n: integer; const s: name): integer;\n' for p in range(procs))+'implementation\nvar calls: integer;\n'
        for p in range(procs):
            t+=f"function f{u}_{p}(n: integer; const s: name): integer;\nconst here: string[9] = 'u{u}p{p}';\nvar i, t: integer;\nbegin\n  inc(calls); t := {p};\n"+''.join(f'  for i := 1 to 3 do t := (t * 3 + n + i * {k+1}) mod 9973;\n' for k in range(lines))
            t+=(f'  t := (t + f{u}_{p-1}(n, here)) mod 9973;\n' if p else f'  t := (t + f{u-1}_{procs-1}(n, here + s)) mod 9973;\n' if u else '')+f"  if copy(here, 1, 2) <> 'u{u}' then t := -1;\n  Result := (t + length(s)) mod 9973\nend;\n"
        U[f'u{u}']=t+'end.\n'
    want=0
    for u in range(units):
        for p in range(procs):
            t=p
            for k in range(lines):
                for i in(1,2,3): t=(t*3+5+i*(k+1))%9973
            sl=len(f'u{u}p{p+1}') if p<procs-1 else len(f'u{u+1}p0')+len(f'u{u+1}p1') if u<units-1 and procs>1 else 1
            t=(t+want)%9973 if (u or p) else t; want=(t+min(9,sl))%9973
    return f"program p; uses {', '.join(f'u{u}' for u in range(units))};\n{extra}begin\n  write(f{units-1}_{procs-1}(5, 'x'))\nend.\n",U,str(want)
def main(n=150):
    from test_k2 import K2
    old=pas.FILES; bad=done=0; k=K2()
    def put(U):
        d=tempfile.mkdtemp(); pas.L.pascal_files(d.encode())
        for name,t in U.items(): p=f'{d}/{name}'+('' if name=='more' else '.pas'); os.makedirs(os.path.dirname(p),exist_ok=True); open(p,'w').write(t)
        return d
    def on_k2(src,d,r):
        k.folder=d; err,line,col,found,main_,end,data,code,inside=k.compile(src)
        if r.error: return err==r.error and line==r.mistake_line and inside==r.mistake_in
        return not err and code==bytes(pas.memory(0x2000,r.size)) and (k.par(25,1),k.par(26,1))==(r.far_low,r.far_pic) and all(bytes(k.m.far[b*8192:b*8192+len(x)])==x for b in [*range(r.far_low,38),*range(16,16+r.far_pic)] for x in[pas.far(b).rstrip(b'\0')])       # (behind that lies what an attempt before has left)
    for what,src,units,want in CASES:                       # all that test_units.py asks for, in blocks
        d=put(units)
        for m in(17,20,25): layout(m); out,r=pas.run(src); got=(r.error,r.mistake_line,pas.in_file() if r.mistake_in else '',r.mistake_in) if r.error else f'run {r.run_error} {r.run_line} {pas.in_file() if r.mistake_in else ""}'+(f' {r.mistake_in}' if r.mistake_in else '') if r.run_error>0 else out; done+=1; got!=want and (print(f'{what}, layout {m}: wanted {want!r}, got {got!r}'),bad:=bad+1)
        shutil.rmtree(d)
    for i in range(n):
        src,U=as_units(i); d=put(U); layout(255); a=pas.ask(src,'',True); 
        for m in(17,28): layout(m); b=pas.ask(src,'',True); done+=1; a!=b and (print(f'by chance {i}, layout {m}:\n   {a[:200]!r}\n   {b[:200]!r}'),bad:=bad+1)
        if 'Error' in a: bad+=1; print(i,a[:100])
        shutil.rmtree(d)
    layout(255); most=0
    for a in((3,12,5),(5,14,4),(6,3,20),(7,12,6),(3,4,34),(5,8,5,'procedure q; begin plot(1, 1, 1) end;\n')):
        src,U,want=big(*a); d=put(U); out,r=pas.run(src); done+=1; code=0 if r.error else r.size+sum(8192 for b in [*range(r.far_low,38),*range(16,16+r.far_pic)]); most=max(most,code)
        if r.error or out!=want or not r.far_pic and r.far_low==38 and r.size>40000: bad+=1; print('large',a,': wanted',want,'got',out[:50],r.error,r.mistake_line,r.mistake_in,r.run_error,r.size,r.far_low,r.far_pic)
        if not on_k2(src,d,r): bad+=1; print('large',a,': another on the K2',k.par(10,1),k.par(18),[k.par(x,1) for x in(24,25,26)],(r.error,r.size,r.far_low,r.far_pic))
        shutil.rmtree(d)
    pas.L.pascal_files(old.encode()); print(f'code in blocks: {done} programs, {bad} wrong; the largest {most//1024} KB'); return bad>0
if __name__=='__main__': sys.exit(main(*map(int,sys.argv[1:])))
