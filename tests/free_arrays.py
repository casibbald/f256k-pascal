"""Programs by chance with arrays that can grow, beside Free Pascal; and at the end the large heap must be as empty as at the beginning.  Odd numbers: on a K2 with
2 MB.   python tests/free_arrays.py FROM TO     (needs fpc)"""
import os,random,re,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import free_methods,pas
def program(seed):
    r=random.Random(seed); R=r.choice; ri=r.randint
    o=['{$B-}\n\1\2{$modeswitch arrayoperators}\n\3type {I}ansi = ansistring;\n  ints = array of integer;\n  texts = array of ansi;\n  rec = record n: integer; b: byte; s: string[%d]; %sv: ints; t: array[0..2] of integer; l: longint end;\n  recs = array of rec;\n  grid = array of ints;\n  short = string[6];\n  words = array of short;\n  pair = array[1..2] of ints;\n'%(ri(3,9),R(['a: ansi; ','',"w: texts; a: ansi; "]))]
    has_a='a: ansi' in o[0]; has_w='w: texts' in o[0]
    o.append('var free: longint;\n' if 0 else '')
    V='  a, b: ints; q, u: recs; g, h: grid; t, x: texts; m, k: words; z: pair; e, f: rec; i, j, n, lap: integer; s: ansi; y: short;\n'
    def ix(a): return f'({R(["i","j","n","i + j",str(ri(0,9))])}) mod length({a})'
    # (guard, place) of an integer, an ansi, ...
    def arr(k,d=0):
        P={'ints':['a','b','e.v','f.v','z[1]','z[2]'],'recs':['q','u'],'grid':['g','h'],'texts':['t','x']+(['e.w'] if has_w else []),'words':['m','k']}[k]
        if d<2 and r.random()<.35:
            if k=='ints': c,p=thing(R(['recs','grid']),d+1); return (c,p+'.v') if p[0] in'qu' and '].' not in p else (c,p) if p[0] in'gh' else ([],'a')
            if k=='texts' and has_w: c,p=thing('recs',d+1); return c,p+'.w'
        return [],R(P)
    def thing(k,d=0): c,p=arr(k,d); return c+[f'(length({p}) > 0)'],f'{p}[{ix(p)}]'
    def intp():
        q=r.random()
        if q<.5: return thing('ints')
        c,p=([],R('ef')) if q<.65 else thing('recs')
        w=R(['.n','.b','.t[%d]'%ri(0,2),'.t[i mod 3]']); return c,p+w
    def ansip():
        if r.random()<.6 or not has_a: return thing('texts')
        c,p=([],R('ef')) if r.random()<.3 else thing('recs'); return c,p+'.a'
    def shortp(): return thing('words') if r.random()<.6 else (lambda c:(c[0],c[1]+'.s'))(thing('recs'))
    def num(cs):
        q=r.random()
        if q<.3: return R(['i','j','n',str(ri(-9,99))])
        if q<.7: c,p=intp(); cs+=c; return p
        if q<.8: c,p=arr(R(['ints','recs','grid','texts'])); cs+=c; return R(['length','high'])+f'({p})'
        if q<.88: k=R(['sum','some','some']); return f"{k}({whole('ints',cs)})"
        return f'({num(cs)} {R("+-")} {num(cs)})'
    def text(cs):
        q=r.random()
        if q<.4: c,p=ansip(); cs+=c; return p
        if q<.6: return R(["'x'","'abc'",'s','y',"''"])
        if q<.75: c,p=shortp(); cs+=c; return p
        return f'{text(cs)} + {text(cs)}' if q<.9 else f'copy({R(["s","t[0] + s" if 0 else "s"])}, {ri(1,3)}, {ri(0,5)})'
    def guard(cs,s): cs=list(dict.fromkeys(cs)); return ('if '+' and '.join(cs)+' then ' if cs else '')+s
    def whole(k,cs,deep=1):
        q=r.random(); c,p=arr(k); cs+=c
        if q<.5: return p
        if q<.65 and deep: a=whole(k,cs,0); return f'{p} + {a}' if r.random()<.6 else f'concat({p}, {a}, {p})'
        if q<.8: return f'copy({p}, {ri(0,3)}, {ri(0,5)})'
        return {'ints':f'make({ri(0,7)})','texts':f'names({ri(0,4)})'}.get(k,p)
    def value(k,cs): return f'{num(cs)} + 0' if k=='ints' else f"{text(cs)} + ''" if k=='texts' else R(['y',"'new'"]) if k=='words' else R(['e','f']) if k=='recs' else R(['a','b','z[1]','make(2)'])
    def grow():
        cs=[]; k=R(['ints','ints','recs','grid','texts','words']); c,p=arr(k); cs+=c; q=r.random()
        if q<.35: v=value(k,cs); return guard(cs,f'\1push({p}, {v})\2insert({v}, {p}, length({p}))\3')
        if q<.55: v=value(k,cs); w=R(['0','1',f'length({p}) div 2',str(ri(-2,12))]); return guard(cs,f'insert({v}, {p}, {w})')
        if q<.65: v=whole(k,cs); return guard(cs,f'insert({v}, {p}, {ri(0,4)})')
        if q<.85: w=ix(p); cs.append(f'(length({p}) > 0)'); return guard(cs,f'delete({p}, {w}, 1)' if r.random()<.5 else f'delete({p}, {w}, length({p}) - ({w}))')
        w={'ints':R(['n','j']),'recs':R(['e','f']),'grid':R(['a','z[2]']),'texts':'s','words':'y'}[k]; cs.append(f'(length({p}) > 0)'); return guard(cs,f'\1{w} := pop({p})\2begin {w} := {p}[high({p})]; setlength({p}, high({p})) end\3')
    def st(d=0):
        q=r.random(); cs=[]
        if q<.18: return grow()
        if q<.2: c,p=arr('ints'); return guard(c,f'twice({p})')
        q=(q-.2)/.8
        if q<.2: c,p=intp(); cs+=c; b=p.endswith('.b'); v=num(cs); return guard(cs,f'{p} := '+(f'byte({v})' if b else v))
        if q<.27: c,p=intp(); cs+=c; b=p.endswith('.b'); return guard(cs,R([f'{p} := {p} and 127',f'{p} := 3'] if b else [f'inc({p})',f'dec({p}, 3)',f'{p} += {num(cs)}',f'change({p}, {num(cs)})',f'swap2({p}, i)']))
        if q<.37: c,p=ansip(); cs+=c; return guard(cs,R([f'{p} := {text(cs)}',f'{p} := {text(cs)}',f'{p} := copy({p} + {text(cs)}, 1, 20)',f'more({p})',f"insert('.', {p}, 2)",f'delete({p}, 1, 2)',f'setlength({p}, length({p}) div 2)',f'str({ri(1,999)}, {p})']))
        if q<.44: c,p=shortp(); cs+=c; return guard(cs,R([f"{p} := '{R(['pq','longer text',''])}'",f"{p} := {p} + 'z'",f'y := {p}',f"insert('-', {p}, 1)",f"str({ri(1,99)}, {p})"]))
        if q<.6: k=R(['ints','ints','recs','grid','texts','words']); c,p=arr(k); return guard(c,f'setlength({p}, {R([str(ri(0,8)),f"length({p}) + 1",str(ri(0,3)),str(ri(1,25))])})')
        if q<.72: k=R(['ints','ints','recs','grid','texts','words']); c,p=arr(k); cs+=c; v=whole(k,cs); return guard(cs,f'{p} := {v}')
        if q<.78:
            cs=[]; c,p=thing('recs'); cs+=c; w=R(['e','f']); v=R([p,w]); 
            if r.random()<.4: c,p2=thing('recs'); cs+=c; return guard(cs,f'{p} := {p2}')
            return guard(cs,R([f'{p} := {w}',f'{w} := {p}',f'alter({p})',f'look({p})']))
        if q<.83: c,p=thing('recs'); a=num(cs); return guard(c+cs,f'with {p} do begin n := n + {ri(1,9)}; t[{ri(0,2)}] := n; setlength(v, {ri(0,4)}); if length(v) > 1 then v[1] := t[1]; s := \'w\' end')
        if q<.88: return R(['i := (i + 1) mod 7','j := (j + 3) mod 5','n := i + j',"s := s + 'c'","s := 'fresh'",'z[1] := z[2]','e := f'])
        if q<.94 and d<2: a=num(cs); return guard(cs,f'if {a} {R(["<",">","=","<>"])} {R(["0","i","5"])} then begin {st(d+1)}; {st(d+1)} end')
        if d<1: return f'for lap := 0 to {ri(1,3)} do begin {st(2)}; {st(2)} end'
        return 'i := j'
    o.append("function some(const q: array of integer): integer;\nvar i: integer;\nbegin some := 0; for i := 0 to high(q) do Result := (Result + q[i]) mod 9999 end;\nprocedure twice(var q: array of integer);\nvar i: integer;\nbegin for i := 0 to high(q) do q[i] := (q[i] mod 999) * 2 + i end;\n")
    o.append("function sum(q: ints): integer;\nvar i: integer;\nbegin sum := 0; for i := 0 to high(q) do Result := (Result + q[i]) mod 9999 end;\nfunction make(n: integer): ints;\nvar i: integer;\nbegin setlength(Result, 0); setlength(Result, n); for i := 0 to n - 1 do Result[i] := i * 3 end;\nfunction names(n: integer): texts;\nbegin setlength(Result, 0); setlength(Result, n); if n > 1 then begin Result[1] := 'name'; Result[0] := Result[1] + '0' end end;\n")
    o.append("procedure change(var x: integer; n: integer);\nbegin x := (x mod 99) * 2 + n mod 99 end;\nprocedure swap2(var x, y: integer);\nvar t: integer;\nbegin t := x; x := y; y := abs(t mod 50) end;\nprocedure more(var x: ansi);\nbegin x := copy('<' + x, 1, 15) + '>' end;\nprocedure alter(var x: rec);\nbegin x.n := x.n + 1; x.s := 'alt'; setlength(x.v, 2); x.v[1] := x.n end;\nprocedure look(x: rec);\nbegin x.s := x.s + '!'; if length(x.v) > 0 then x.n := x.v[0]; writeln(x.n, x.s) end;\n")
    say="  write(length(a), ' ', sum(a), ' ', sum(b), ' ', sum(z[1]), ' ', length(q), ' ', length(u), ' ', length(g), ' ', s, ' ', y, ' ', i, ' ', j);\n  for n := 0 to high(q) do write(' (', q[n].n, ',', q[n].b, ',', q[n].s, ',', sum(q[n].v), ',', q[n].t[0], q[n].t[2]%s, ')');\n  for n := 0 to high(g) do write(' ', sum(g[n]));\n  for n := 0 to high(t) do write(' ', t[n]);\n  for n := 0 to high(m) do write(' ', m[n]);\n  writeln(' ', e.n, e.s, sum(e.v), f.n%s)"%((", ',', q[n].a" if has_a else ''),(', e.a' if has_a else ''))
    begin="  i := 1; j := 2; n := 0; s := 'start'; y := 'sh'; e.n := 1; e.b := 2; e.s := 'e'; e.l := 0; e.t[0] := 0; e.t[1] := 0; e.t[2] := 0; f := e;\n"
    for p in range(ri(0,2)): o.append(f'procedure p{p};\nvar\n{V}begin\n{begin}'+''.join(f'  {st()};\n' for _ in range(ri(4,12)))+f'{say}\nend;\n')
    np=sum('procedure p' in x for x in o)
    o.append('procedure main;\nvar\n'+V+'begin\n'+begin+''.join(f'  {st()};\n'+(say+';\n' if r.random()<.3 else '') for _ in range(ri(6,16)))+(''.join(f'  p{p}; p{p};\n' for p in range(np)))+say+'\nend;\n')
    o.append("\1var free: longint;\2\3\nbegin\n  \1free := bigavail;\2\3\n  main;\n  \1if bigavail <> free then writeln('lost ', free - bigavail);\2\3\n  writeln('end')\nend.\n")
    s=''.join(o); s='\n'.join(x if len(x)<200 else x.replace('; ',';\n').replace(' then ',' then\n').replace(", '",",\n'").replace(' and ',' and\n') for x in s.split('\n'))
    f=lambda k: re.sub('\1(.*?)\2(.*?)\3',r'\%d'%k,s,flags=re.S); return f(1).replace('{I}',''),f(2).replace('{I}','integer = smallint; ')
if __name__=='__main__':
    old=pas.run
    def run(s,*a): pas.L.pascal_large(len(s)&1); return old(s,*a)
    pas.run=run; free_methods.program=program; free_methods.MODE='objfpc'; a=[int(x) for x in sys.argv[1:3] if x.isdigit()] or [1,101]; sys.exit(free_methods.main(*a,'arrays that can grow'))
