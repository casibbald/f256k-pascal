"""Programs by chance with ansistrings, beside Free Pascal; and at the end the large heap must be as empty as at the beginning.  Odd numbers: on a K2 with 2 MB.
python tests/free_texts.py FROM TO     (needs fpc)"""
import os,random,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import free_methods,pas
def program(seed):
    r=random.Random(seed); R=r.choice; ri=r.randint; n=ri(2,4); most=R([40,300,700]); cls=r.random()<.5
    o=['type {I}ansi = ansistring;\n  rec = record n: integer; a: ansi; s: string[12]; t: array[1..%d] of ansi end;\n  row = array[0..%d] of ansi;\n  deep = array[1..2] of rec;\n  prec = ^rec;\n'%(n,n)]
    if cls: o.append('  thing = class name: ansi; r: rec; constructor create(const x: ansi); function more(x: ansi): ansi; virtual; destructor destroy; override; end;\n  other = class(thing) own: row; function more(x: ansi): ansi; override; end;\n')
    o.append('var a, b, c: ansi; s: string[12]; t: string[30]; ch: char; i, j, k: integer; q: rec; w: row; d: deep; p: prec;'+(' o1, o2: thing;' if cls else '')+'\1 free: longint;\2\3\n')
    o.append('procedure cut(var x: ansi);\nbegin if length(x) > %d then setlength(x, %d) end;\n'%(most,most//3)); o.append("function show(const x: ansi): ansi;\nbegin if length(x) < 30 then show := '[' + x + ']' else show := '[' + copy(x, 1, 9) + '..' + copy(x, length(x) - 9, 10) + ']' end;\n")
    G=['a','b','c','q.a','q.t[2]','w[1]','w[i]','d[1].a','d[j].t[1]','d[2].t[j]','p^.a','p^.t[i]']+(['o1.name','o2.name','o1.r.a','o1.r.t[j]'] if cls else []); fs=[]; ps=[]
    lit=lambda: "'"+''.join(R('abcXY -.') for _ in range(R([0,1,1,2,5,9,20])))+"'"
    def num(V): return R([str(ri(0,12)),'i','j','k','length(%s)'%R(V),'pos(%s, %s)'%(R([lit(),'ch','s',R(V)]),R(V)),'(k + %d)'%ri(1,5),'ord(ch) mod 9'])
    def short(V): return R(['s','t','ch',lit(),lit(),"s + '%s'"%R('xyz'),'copy(t, 1 + %s, 3)'%num(V)])
    def text(V,d=0):
        q=r.random()
        if q<.35 or d>2: return R(V)
        if q<.5: return short(V) if d or r.random()<.5 else R(V)+' + '+text(V,1)
        if q<.7: return text(V,d+1)+' + '+text(V,d+1)
        if q<.8: return f'copy({text(V,d+1)}, 1 + {num(V)}, {num(V)})'
        if q<.93 and fs: f,a=R(fs); return f'{f}({", ".join(arg(k,V,d+1) for k in a)})'
        if cls and G[0] in V: return f'{R(["o1","o2"])}.more({text(V,d+1)})'
        return 'show(%s)'%text(V,d+1)
    def arg(k,V,d=0): return {'ansi':lambda:text(V,d),'const ansi':lambda:text(V,d),'integer':lambda:num(V),'string':lambda:short(V),'rec':lambda:R(['q','d[1]','d[j]','p^']),'const row':lambda:'w'}[k]() 
    def cond(V):
        q=r.random()
        if q<.5: return f'{text(V,1)} {R(["=","<>","<",">","<=",">="])} {text(V,1)}'
        if q<.7: return f"({R(V)} {R(['=','<>'])} '') {R(['and','or'])} ({num(V)} < {num(V)})"
        return f'{num(V)} {R("<>")} {num(V)}'
    def st(V,d=0,main=0):
        q=r.random(); v=R(V); clear=f'; cut({v})'
        if q<.36: return f'{v} := {text(V)}{clear}'
        if q<.42: return f'{v} += {text(V)}{clear}'
        if q<.47: return f'delete({v}, {num(V)}, {num(V)})'
        if q<.52: return f'insert({R([text(V,1),short(V)])}, {v}, {num(V)}){clear}'
        if q<.57: return f"if length({v}) > {ri(0,6)} then {v}[{R(['1','length(%s)'%v])}] := {R(['ch',repr(R('xyz')),v+'[1]'])}"
        if q<.61: return f'if length({v}) > 2 then ch := {v}[{R("123")}]'
        if q<.64: return R([f's := {v}',f't := {v} + s',f'str({num(V)}, {v})',f'str({num(V)}: 5, {v})',f'setlength({v}, length({v}) div 2)'])
        if q<.7 and d<2: return f'if {cond(V)} then begin {st(V,d+1,main)}; {st(V,d+1,main)} end else {st(V,d+1,main)}'
        if q<.75 and d<1: return f'for k := 1 to {ri(1,4)} do begin {st(V,2,main)}; {st(V,2,main)} end'
        if q<.81 and ps: f,a=R(ps); return f'{f}({v}'+''.join(', '+arg(k,V,1) for k in a)+f'){clear}'
        if main:
            if q<.86: return R(['q := d[j]','d[j] := q','d[1] := d[2]','d[2] := p^','p^ := q','w[2] := w[1]','d[j] := d[j]','d := d','begin dispose(p); new(p) end','j := 3 - j','i := 1 + (i + 1) mod 2','ch := \'%s\''%R('abX,')])
            if q<.9 and cls: return R(['begin o1.free; o1 := %s.create(%s) end'%(R(['thing','other']),text(V,1)),'o2.r := q','o1.r := o2.r','p^ := o1.r','q := o2.r'])
            return R([f'writeln({text(V)}, length({v}))',f'write({cond(V)}, {num(V)}, {v}[1 + 0 * i]:0)' if 0 else f'writeln({num(V)}, {cond(V)})',f'writeln({R(V)}:{ri(1,40)}, \'|\')'])
        return f'{v} := {text(V,1)}{clear}'
    for m in range(ri(1,5)):
        fn=r.random()<.6; ks=[R(['ansi','ansi','const ansi','integer','string','rec','const row']) for _ in range(ri(0,3))]; N=[f'p{i}' for i in range(len(ks))]; V=['x1','x2']+[N[i] for i,k in enumerate(ks) if k=='ansi']+(['Result'] if fn else ['v'])+(['z.a','z.t[1]','y[2]'] if r.random()<.5 else []); V+=[N[i]+'.a' for i,k in enumerate(ks) if k=='rec']
        P=('; '.join(('const ' if k[:5]=='const' else '')+f'{N[i]}: {k.replace("const ","")}' for i,k in enumerate(ks))); f=f'f{m}'
        h=f'function {f}{"("+P+")" if P else ""}: ansi' if fn else f'procedure {f}(var v: ansi{"; "+P if P else ""})'
        E=[N[i] for i,k in enumerate(ks) if k=='const ansi']+[N[i]+'[1]' for i,k in enumerate(ks) if k=='const row']
        # what may only be read is given to one of its own first
        o.append(f'{h};\nvar x1, x2: ansi; z: rec; y: row; i, j, k: integer; s: string[12]; t: string[30]; ch: char;\nbegin\n  i := 1; j := 2; k := 3; s := \'sh\'; t := \'thirty\'; ch := \'c\'; '+''.join(f'x{1+i%2} := {e}; ' for i,e in enumerate(E))+('Result := x1; ' if fn else '')+'\n'+''.join(f'  {st(V)};\n' for _ in range(ri(1,5)))+(f'  if {cond(V)} then exit{"("+text(V,1)+")" if fn else ""};\n  {st(V)}\n' if r.random()<.4 else '')+'end;\n')
        if fn: fs.append((f,ks))
        else: ps.append((f,ks))
        if fn and not ks: fs[-1]=('('+f+')',[]); fs.pop()
    if cls: o.append("constructor thing.create(const x: ansi);\nbegin name := x + '!'; r.a := name; r.t[1] := x end;\nfunction thing.more(x: ansi): ansi;\nbegin more := name + x; cut(name) end;\ndestructor thing.destroy;\nbegin name := ''; inherited destroy end;\nfunction other.more(x: ansi): ansi;\nbegin own[1] := x; own[2] := copy(own[1], 2, 5); Result := own[2] + inherited more(x + '-') end;\n")
    m="\1  free := bigavail;\2\3\n  a := 'one'; b := a; c := b + '2'; s := 'short'; t := 'thirty letters'; ch := 'q'; i := 1; j := 1; k := 2; new(p);\n"+("  o1 := other.create(a); o2 := thing.create(c);\n" if cls else '')+''.join(f'  {st(G,0,1)};\n'+(f'  writeln(show({R(G)}), show({R(G)}), length({R(G)}), s, t, ch);\n' if r.random()<.6 else '') for _ in range(ri(8,30)))
    m+='  dispose(p);\n'+('  o1.free; o2.free;\n' if cls else '')+"\1  a := ''; b := a; c := a; var q0: rec; q := q0; for i := 0 to %d do w[i] := a; d[1] := q; d[2] := q; if bigavail <> free then writeln('lost ', free - bigavail);\2\3\n"%n
    s=''.join(o)+'begin\n'+m+'end.\n'; s='\n'.join(x if len(x)<200 else x.replace('; ',';\n').replace(' then ',' then\n').replace(' else ',' else\n').replace(', ',',\n').replace(' + ',' +\n') for x in s.split('\n'))
    import re; f=lambda k: re.sub('\1(.*?)\2(.*?)\3',r'\%d'%k,s,flags=re.S)
    return f(1).replace('{I}',''),f(2).replace('{I}','integer = smallint; ')
if __name__=='__main__':
    old=pas.run; n=[0]
    def run(s,*a): pas.L.pascal_large(len(s)&1); return old(s,*a)
    pas.run=run; free_methods.program=program if 'unicode' not in sys.argv else (lambda k: [__import__('re').sub(r":\d+(,\s*'\|')",r'\1',x.replace('ansi = ansistring','ansi = unicodestring')) for x in program(k)]); free_methods.MODE='objfpc'; a=[int(x) for x in sys.argv[1:3] if x.isdigit()] or [1,101]; sys.exit(free_methods.main(*a,'unicodestrings' if 'unicode' in sys.argv else 'ansistrings'))
