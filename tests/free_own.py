"""Programs by chance with functions that give back records, arrays and sets, and with operators of one's own, beside Free Pascal.
python tests/free_own.py FROM TO     (needs fpc)"""
import os,random,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import free_methods
def program(seed):
    r=random.Random(seed); R=r.choice; many=r.randint(1,9); K=['vec','row','mix','cset']
    o=[f'type {{I}}vec = record x, y: integer end;\n  row = array[1..{many}] of integer;\n  mix = record n: integer; v: vec; s: string[{r.randint(3,12)}]; b: byte; r: row end;\n  cset = set of {R(["char","0..40","5..12"])};\n'.replace('set of char','set of 0..255'),
       'var i, j, n: integer; b: byte;\n'+''.join(f'  {k[0]}1, {k[0]}2: {k};\n' for k in K)+'  a: array[1..3] of vec; ms: array[0..2] of mix; p: ^mix;\n']
    lo=5 if 'set of 5' in o[0] else 0; hi=12 if lo else 40
    for k in K: o.append('procedure say_%s(const q: %s);\nvar i: integer;\nbegin\n%s;\n  write(\' / \')\nend;\n'%(k,k,{'vec':"  write(q.x, ' ', q.y)",'row':"  for i := 1 to %d do write(q[i], ' ')"%many,'mix':"  write(q.n, ' ', q.s, ' ', q.b); say_vec(q.v); say_row(q.r)",'cset':"  for i := %d to %d do if i in q then write(i, ' ')"%(lo,hi)}[k]))
    fs=[]; ops=[]
    def num(L,d=0):
        q=r.random(); V=[v for v,t in L if t=='vec']; W=[v for v,t in L if t=='row']; M=[v for v,t in L if t=='mix']; I=[v for v,t in L if t=='integer']
        if q<.3 or d>1: return str(r.randint(-9,99)) if q<.1 or not I else R(I)
        if q<.45 and V: return R(V)+R(['.x','.y'])
        if q<.55 and W: return f'{R(W)}[{r.randint(1,many)}]'
        if q<.65 and M: return R(M)+R(['.n','.v.x','.b',f'.r[{r.randint(1,many)}]'])
        if q<.75 and not d: return val('vec',L,1,2)+R(['.x','.y']) if fs or V else '7'
        if q<.8 and not d: return f'{val("row",L,1,2)}[{r.randint(1,many)}]'
        return f'({num(L,2)} {R("+-")} {num(L,2)})'
    def paren(s): return s if s.replace('_','').isalnum() or s[-1]==')' and s[0]!='(' and s.count('(')==1 else '('+s+')'
    def val(k,L,simple=0,d=0):
        q=r.random(); own=[v for v,t in L if t==k]; F=[f for f in fs if f[1]==k]; P=[x for x in ops if x[3]==k]
        if d>2: return R(own) if own else make(k)
        if own and (q<.35 or not F+P): return R(own)
        if F and (q<.7 or simple or not P): f=R(F); return f[0]+'('+', '.join(num(L,1) if t=='integer' else val(t,L,0,d+1) for t in f[2])+')'
        if P and not simple:
            x=R(P); side=lambda t: num(L,1) if t=='integer' else paren(val(t,L,0,d+1))
            return f'{x[0]}{paren(R([v for v,t in L if t=="vec"] or ["mk_vec(3, 9)"]))}' if x[2] is None else f'{side(x[1])} {x[0]} {side(x[2])}'
        return R(own) if own else make(k)
    def make(k): return {'vec':'mk_vec(1, 2)','row':'mk_row(3)','mix':'mk_mix(4)','cset':'mk_cset(6)'}[k]
    def st(L,T,d=0):                            # (within a function nothing is written: which of two calls comes first is not said)
        q=r.random(); v,k=R(T); quiet=any(v in('Result','w') for v,_ in L)
        if quiet and .7<=q<.75: q=0
        if q<.55: return f'{v} := {num(L) if k=="integer" else val(k,L)}'
        if q<.62 and d<2: return f'if {R(["i","n"])} < {num(L,1)} then begin {st(L,T,d+1)}; {st(L,T,d+1)} end else {st(L,T,d+1)}'
        if q<.7 and d<1: return f'for j := 1 to {r.randint(1,3)} do begin {st(L,T,2)}; {st(L,T,2)} end'
        if q<.75 and ('vec','vec') in same and k=='vec': return f"if {paren(val('vec',L,0,2))} {R(['=','<>'])} {paren(val('vec',L,0,2))} then write('=')"
        if q<.8 and any(x[0]=='+' and x[1:]==(k,k,k) for x in ops): return f'{v} += {val(k,L)}'
        if quiet: return f'{v} := {num(L) if k=="integer" else val(k,L)}'
        c=R(K); return f'say_{c}({val(c,L)})'
    same=set()
    o.append('function mk_vec(x, y: integer): vec;\nbegin Result.x := x; Result.y := y end;\n'); o.append('function mk_row(n: integer): row;\nvar i: integer;\nbegin for i := 1 to %d do Result[i] := n + i end;\n'%many)
    o.append("function mk_mix(n: integer): mix;\nbegin Result.n := n; Result.v := mk_vec(n, -n); Result.s := 'mix'; Result.b := byte(n and 15); Result.r := mk_row(n) end;\n"); o.append('function mk_cset(n: integer): cset;\nbegin Result := [%d..(n and 3) + %d] end;\n'%(lo,lo+2))
    fs+=[('mk_vec','vec',['integer','integer']),('mk_row','row',['integer']),('mk_mix','mix',['integer']),('mk_cset','cset',['integer'])]
    def body(k,ps):
        L=[(p,t) for p,t in ps]+[('n','integer'),('Result',k)]+[('l','integer'),('w','vec')]; T=[('Result',k)]*3+[('l','integer'),('w','vec')]+([('Result.x','integer')] if k=='vec' else [('Result.v','vec'),('Result.n','integer')] if k=='mix' else [('Result[1]','integer')] if k=='row' else [])
        return f'var l, i, j: integer; w: vec;\nbegin\n  l := 1; i := 2; w := mk_vec(3, 4); Result := {make(k)};\n'+''.join(f'  {st(L,T)};\n' for _ in range(r.randint(1,4)))+'end;\n'
    for q in range(r.randint(2,6)):
        k=R(K); ps=[(f'p{i}',R(K+['integer'])) for i in range(r.randint(0,3))]; h=f'function f{q}'+('('+'; '.join(f'{R(["","const "])}{p}: {t}' for p,t in ps)+')' if ps else '')+f': {k};\n'
        b=body(k,ps); o.append(h+b); 
        if ps: fs.append((f'f{q}',k,[t for _,t in ps]))
    for sign,a,b in r.sample([('+','vec','vec'),('-','vec','vec'),('*','vec','integer'),('*','integer','vec'),('+','row','row'),('+','mix','vec'),('*','mix','mix'),('-','vec',None),('+','vec','row')],r.randint(3,7)):
        k=a if a!='integer' else b; ps=[('p0',a)]+([('p1',b)] if b else []); o.append(f'operator {sign} ('+'; '.join(f'{p}: {t}' for p,t in ps)+f'): {k};\n'+body(k,ps)); ops.append((sign,a,b,k))
    o.append('operator = (p0, p1: vec): boolean;\nbegin Result := (p0.x = p1.x) and (p0.y = p1.y) end;\n'); same.add(('vec','vec'))
    L=[(f'{k[0]}{i}',k) for k in K for i in(1,2)]+[('i','integer'),('n','integer'),('b','integer'),('a[2]','vec'),('a[(i and 1) + 1]','vec'),('ms[1]','mix'),('ms[i and 1].v','vec'),('p^','mix'),('p^.v','vec'),('p^.r','row')]; T=[x for x in L if x[0] not in 'bi']
    m='  i := 1; n := 2; b := 3; p := @ms[2];\n'+''.join(f'  {v} := {make(k)};\n' for v,k in L if k!='integer')+''.join(f"  {st(L,T)}; writeln;\n" for _ in range(r.randint(6,16)))+''.join(f'  say_{k}({k[0]}1); say_{k}({k[0]}2);\n' for k in K)+"  say_mix(p^); writeln(n)\n"
    s=''.join(o)+'begin\n'+m+'end.\n'; s='\n'.join(x if len(x)<200 else x.replace('; ',';\n').replace(' then ',' then\n').replace(' else ',' else\n').replace(', ',',\n') for x in s.split('\n'))
    return s.replace('{I}',''),s.replace('{I}','integer = smallint; ')
if __name__=='__main__':
    free_methods.program=program; free_methods.MODE='objfpc'; a=[int(x) for x in sys.argv[1:3] if x.isdigit()] or [1,101]; sys.exit(free_methods.main(*a,'records, arrays and sets given back, operators'))
