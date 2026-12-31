"""Programs by chance with classes, properties and exceptions, beside Free Pascal.   python tests/free_classes.py FROM TO     (needs fpc)"""
import os,random,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import free_methods
def program(seed):
    r=random.Random(seed); R=r.choice; N=r.randint(2,5); V=r.randint(1,3); P=r.randint(2,4)
    up=[None]+[r.randrange(c) for c in range(1,N)]; line=lambda c: [c]+(line(up[c]) if up[c] is not None else [])
    own=[[v for v in range(V) if c==0 or r.random()<.5] for c in range(N)]; made=[c==0 or r.random()<.4 for c in range(N)]; gone=[r.random()<.5 for c in range(N)]
    prop=[R(['field','method','virtual','setter']) for c in range(N)]
    o=['type {I}e0 = class n: integer; end; e1 = class(e0) m: integer; end; e2 = class(e0) end;\n']
    for c in range(N):
        o.append(f'c{c} = class'+(f'(c{up[c]})' if c else '')+f'\n  f{c}: integer; s{c}: string[9];\n'+(f'  constructor create(a: integer);\n' if made[c] else '')+('  destructor destroy; override;\n' if gone[c] else '')
            +''.join(f'  function v{v}(a: integer): integer; {"override" if c else "virtual"};\n' for v in own[c])+f'  procedure p{c}(a: integer);\n  function g{c}: integer;{" virtual;" if prop[c]=="virtual" else ""}\n  procedure t{c}(a: integer);\n'
            +f'  property q{c}: integer read {"g%d"%c if prop[c]!="field" and prop[c]!="setter" else "f%d"%c} write {"t%d"%c if prop[c]=="setter" else "f%d"%c};\nend;\n')
    o.append('var x, y, z: integer; o: array[1..3] of c0;\n'+''.join(f'  w{c}: c{c};\n' for c in range(N))+"procedure hurt(a: integer);\nvar p: e0; q: e1;\nbegin\n  case a mod 7 of\n    1: begin p := e0.create; p.n := a; raise p end;\n    2: begin q := e1.create; q.n := a; q.m := 5; raise q end;\n    3: raise e2.create;\n    4: x := 5 div (a - a);\n  end;\n  write('.')\nend;\nfunction calm(a: integer): integer; begin calm := (a and 15) - 3 end;\n")
    def num(L): return R(L+['x','y','z','a',str(r.randint(-9,60))])
    def ex(L,calls):                            # one call at most, and nothing beside it: in which order is not said
        if calls and r.random()<.5: return R(calls)
        return f'{num(L)} {R("+-")} {num(L)}' if r.random()<.6 else num(L)
    def st(d,L,goals,calls,procs,loop=0,intry=0,fin=0): # loop: within a for;  fin: where one must not leave a try .. finally
        k=lambda n=1: ''.join(f'{st(d+1,L,goals,calls,procs,loop,intry,fin)}; ' for _ in range(r.randint(n,3)))
        q=r.random()
        if d>3 or q<.22: return f'{R(goals)} := {ex(L,calls)}'
        if q<.32: return f"write({num(L)}, ' ')"
        if q<.45 and procs: return R(procs)
        if q<.52: return f'if {num(L)} < {num(L)} then begin {k()}end'+(f' else begin {k()}end' if r.random()<.4 else '')
        if q<.58 and not loop: return f'for i := 1 to {r.randint(1,4)} do begin {st(d+1,L+["i"],goals,calls,procs,1,0,fin)}; {st(d+1,L+["i"],goals,calls,procs,1,0,fin)} end'
        if q<.62 and loop and not fin: return f'if {num(L)} > {num(L)} then {R(["break","continue"])}'
        if q<.65 and not fin: return f'if {num(L)} > {num(L)} then exit'
        if q<.75: return f'hurt(calm({num(L)}))'
        on=lambda: ''.join(f"on {n}: {t} do begin write('{t}', {n}.n{', ' + n + '.m' if t=='e1' else ''}); {R(['','','raise; ','raise e2.create; ' ])}end; " for n,t in r.sample([('u','e0'),('v','e1'),('w','e2')],r.randint(1,3)))
        if q<.85: return f"try {k()}except {on()}{R(['','else begin write(%s); %send'%(repr('?'),k()),'else raise'])} end"
        if q<.92: return f"try {k()}except write('!'); {k(0)}{R(['','','raise'])} end"
        return f"try {''.join(st(d+1,L,goals,calls,procs,loop,1,1)+'; ' for _ in range(r.randint(1,3)))}finally write('f'); {''.join(st(d+1,L,goals,calls,procs,loop,1,1)+'; ' for _ in range(r.randint(1,2)))}end"
    def body(L,goals,calls,procs,more='',before=''): return 'begin\n'+before+''.join(f'  {st(0,L,goals,calls,procs)};\n' for _ in range(r.randint(1,3)))+more+'end;\n'
    for c in range(N):
        A=line(c); F=[f'{R(["","self."])}f{k}' for k in A]+[f'q{k}' for k in A if prop[k] in('field','setter')]; G=[f'f{k}' for k in A]+[f'q{k}' for k in A if prop[k]!='setter']
        if made[c]: o.append(f"constructor c{c}.create(a: integer);\nbegin\n  inherited create{'(a + 1)' if c else ''};\n  f{c} := a; s{c} := 'n{c}'\nend;\n")
        if gone[c]: o.append(f"destructor c{c}.destroy;\nbegin\n  write('~{c}:', f{c}, s{c});\n  inherited destroy\nend;\n")
        for v in own[c]:
            low=[f'v{k}(a)' for k in range(v)]+([f'inherited v{v}(a - 1)'] if c else [])
            o.append(f'function c{c}.v{v}(a: integer): integer;\nvar i: integer;\n'+body(F,G+['Result'],low,[],f'  Result := {ex(F,low)}\n',"  Result := 0;\n"))
        o.append(f'procedure c{c}.p{c}(a: integer);\nvar i: integer;\n'+body(F,G,[f'v{k}(a)' for k in range(V)],[f'p{k}(a)' for k in A if k<c]))
        o.append(f'function c{c}.g{c}: integer;\nbegin g{c} := f{c} * 2 end;\nprocedure c{c}.t{c}(a: integer);\nbegin f{c} := a + 1 end;\n')
    for k in range(P):
        c=r.randrange(N); A=line(c); L=[f'b.f{j}' for j in A]+[f'b.q{j}' for j in A]
        calls=[f'b.v{v}(a)' for v in range(V)]+[f'(b as c{j}).v{r.randrange(V)}(a)' for j in A+[j for j in range(N) if c in line(j)]]+['ord(b is c%d)'%R(A+[j for j in range(N) if c in line(j)])]+[f'h{j}(b, a - 1)' for j in range(k) if hs[j] in A]
        hs=(hs if k else [])+[c]
        o.append(f'function h{k}(b: c{c}; a: integer): integer;\nvar i: integer;\n'+body(L,L+['x','y','Result'],calls,[f'b.p{j}(a)' for j in A],before="  Result := 1;\n"))
    m=''
    for k in range(1,4): c=r.randrange(N); m+=f'  o[{k}] := c{c}.create({r.randint(1,40)});\n'
    for c in range(N): m+=f'  w{c} := c{R([j for j in range(N) if c in line(j)])}.create({r.randint(1,40)});\n'
    for _ in range(r.randint(4,12)):
        k=r.randrange(P); w=f'h{k}({R(["w%d"%j for j in range(N) if hs[k] in line(j)]+(["o[%d]"%r.randint(1,3)] if hs[k]==0 else []))}, {r.randint(-5,50)})'
        m+=f"  try z := {w} except on e: e0 do writeln('E', e.n) else writeln('?') end;\n  writeln(' ', x, ' ', y, ' ', z, ' ', "+", ' ', ".join(f'w{j}.f{R(line(j))}' for j in range(N))+');\n'
    m+=''.join(f'  w{c}.free;\n' for c in range(N))+'  o[1].free; o[2].destroy;\n  writeln\n'
    s=''.join(o)+'begin\n  x := 1; y := 2; z := 3;\n'+m+'end.\n'
    s='\n'.join(x if len(x)<200 else x.replace('; ',';\n') for x in s.split('\n'))
    return s.replace('{I}',''),'uses sysutils;\n'+s.replace('{I}','integer = smallint; ')
if __name__=='__main__':
    free_methods.program=program; a=[int(x) for x in sys.argv[1:3] if x.isdigit()] or [1,101]; sys.exit(free_methods.main(*a,'classes, properties, exceptions'))
