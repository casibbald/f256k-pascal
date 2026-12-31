"""Programs by chance with procedures as values, methods in records and values in texts, beside Free Pascal.   python tests/free_methods.py FROM TO     (needs fpc)

Free Pascal has no values in texts, so there the same thing is written as pieces."""
import os,random,re,subprocess,sys,tempfile
from concurrent.futures import ThreadPoolExecutor
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import pas
KINDS=['integer','byte','char','string','boolean','longint','word']
def program(seed):
    """ours and Free Pascal's"""
    r=random.Random(seed); R=r.choice
    sigs=[]
    for n in range(r.randint(2,4)): sigs.append((R([None,'integer','integer','string','longint','char','boolean']),[(R(['','','const ','var ']),R(KINDS)) for _ in range(r.choice([0,0,1,2,3,5]))]))
    def head(s,name,names=True): return name+('('+'; '.join(f'{m}p{i}: {k}' for i,(m,k) in enumerate(s[1]))+')' if s[1] else '')+(': '+s[0] if s[0] else '')
    word=lambda s: 'function' if s[0] else 'procedure'
    G={'integer':['i','j'],'byte':['b'],'char':['c'],'string':['s','u'],'boolean':['f'],'longint':['l'],'word':['w']}
    def lit(k): return {'integer':str(r.randint(-300,3000)),'byte':str(r.randint(0,255)),'char':"'%s'"%R('abcxyz'),'string':"'%s'"%R(['','q','hello','Ann']),'boolean':R(['true','false']),'longint':str(r.randint(-99999,99999)),'word':'word(%d)'%r.randint(0,65535)}[k]
    funcs=[]                                    # name, signature: at the level of the program
    def value(k,local,d=0):
        x=r.random(); own=[v for v,t in local if t==k]
        if x<.35 or d>1: return R(own+G[k]) if r.random()<.8 or not own else R(own)
        if x<.5: return lit(k)
        if x<.8 and not d:                      # (one call at most, and nothing beside it: in which order is not said)
            t=[c for c in calls(k,local,d) ]
            if t: return R(t)()
        if k=='integer': return '%s(%s %s %s)'%('integer',value(k,local,d+1),R('+-*'),value(k,local,d+1))
        if k=='string': return "copy(%s + %s, 1, 20)"%(value(k,local,d+1),value(R(['string','char']),local,d+1))
        if k=='boolean': return R(['(%s < %s)'%(value('integer',local,d+1),value('integer',local,d+1)),'(%s = %s)'%(value('string',local,d+1),value('string',local,d+1)),'not '+value('boolean',local,2)])
        return R(own+G[k])
    def args(s,local,d): 
        o=[]
        for m,k in s[1]:
            v=[v for v,t in local if t==k]+G[k]
            o.append(R(v) if m=='var ' else value(k,local,1))
        return '('+', '.join(o)+')' if o else ''
    inside=[None]
    def calls(k,local,d):
        o=[]
        for n,s in funcs:
            if s[0]==k: o.append(lambda n=n,s=s: n+args(s,local,d))
        for t,s in enumerate(sigs):
            if s[0]==k and not inside[0]: o.append(lambda t=t,s=s: R([f'v{t}',f'x{t}[{r.randint(1,2)}]',f'm.f{t}'])+(args(s,local,d) or '()'))
        for n,s in methods:
            if s[0]==k and not inside[0]: o.append(lambda n=n,s=s: R(['m','n','a[1]','a[1 + (i and 1)]','p^'])+'.'+n+args(s,local,d))
        return o
    methods=[]
    def show(local):                            # {..} ours, pieces theirs
        ks=[R(['integer','string','char','boolean','longint','byte']) for _ in range(r.randint(1,3))]; o=[]; f=[]
        for k in ks:
            n=R([v for v,t in local if t==k]+G[k]); w=R(['','',':%d'%r.randint(1,9)]); t=R(['',' ','x=',', ','it''s '.replace("'","")]); o.append(t+'{'+n+w+'}'); f.append(f"'{t}', {n}{w}")
        return "\1writeln('%s.')\2writeln(%s, '.')\3"%(''.join(o),', '.join(f)) if r.random()<.6 else "\1write('%s' + '!')\2write(%s, '!')\3"%(''.join(o),', '.join(f))
    def st(local,d=0):
        x=r.random()
        if x<.3: k=R(KINDS); return f'{R([v for v,t in local if t==k and v[0]!="z"]+G[k])} := {value(k,local)}'
        if x<.45: return show(local)
        if x<.6 and not inside[0]:
            t=r.randrange(len(sigs)); return f'{R([f"v{t}",f"x{t}[{r.randint(1,2)}]",f"m.f{t}"])} := {R(["","@"])}{R(given[t])}' if r.random()<.6 else f'v{t} := {R([f"x{t}[{r.randint(1,2)}]",f"m.f{t}"])}'
        if x<.85:
            t=calls(None,local,0)
            if t: return R(t)()
        if d<2 and x<.95: return f'if {value("boolean",local)} then begin {st(local,d+1)}; {st(local,d+1)} end'
        if d<2 and not inside[0]: return f'with {R(["m","n","a[2]"])} do begin {st(local+[("i1","integer"),("s1","zstr")],d+1)}; i1 := i1 + 1 end'
        return 'i := i + 1'
    out=[]
    out.append('type {I}str = string[20];\n'+''.join(f'  t{t} = {head(s,word(s))};\n' for t,s in enumerate(sigs)))
    msigs=[(R([None,'integer','string','longint','char']),[(R(['','const ','var ']),R(KINDS)) for _ in range(r.choice([0,1,2,3]))]) for _ in range(r.randint(1,4))]
    out.append('  prec = ^rec;\n  rec = record i1: integer; s1: string[30];'+''.join(f' f{t}: t{t};' for t in range(len(sigs)))+'\n'+''.join(f'    {word(s)} {head(s,f"m{k}")};\n' for k,s in enumerate(msigs))+'  end;\n')
    out.append('var i, j: integer; b: byte; c: char; s, u: string; f: boolean; l: longint; w: word; m, n: rec; a: array[1..2] of rec; p: prec;\n'+''.join(f'  v{t}: t{t}; x{t}: array[1..2] of t{t};\n' for t in range(len(sigs))))
    out.append("procedure state; begin writeln(i, ' ', j, ' ', b, ' ', c, ' ', s, ' ', u, ' ', f, ' ', l, ' ', w, ' ', m.i1, m.s1, n.i1, n.s1, a[1].i1, a[1].s1, a[2].i1, a[2].s1) end;\n")
    given=[]; k=0
    def body(s,name,extra):
        local=[(f'p{i}' if m!='const ' else f'p{i}',t) for i,(m,t) in enumerate(s[1])]; goals=[(v,t) for (v,t),(m,_) in zip(local,s[1]) if m!='const ']
        inside[0]=1; lines=[st([x for x in goals]+extra) for _ in range(r.randint(1,3))]; res=f'  Result := {value(s[0],local+extra)};\n' if s[0] else ''; inside[0]=None
        return 'begin\n'+res+''.join(f'  {x};\n' for x in lines)+'end;\n'
    pending=[]
    for t,s in enumerate(sigs):
        names=[]
        for _ in range(r.randint(1,3)):
            n=f'q{k}'; k+=1; out.append(f'{word(s)} {head(s,n)};\n'+body(s,n,[])); names.append(n); pending.append((n,s))
            funcs.append((n,s))
        given.append(names)
    for q,s in enumerate(msigs):
        out.append(f'{word(s)} rec.{head(s,f"m{q}")};\n'+body(s,'',[(R(['i1','self.i1']),'integer'),(R(['s1','self.s1']),'zstr')])); methods.append((f'm{q}',s))
    main="  i := 1; j := 20; b := 3; c := 'k'; s := 'six'; u := 'you'; l := 70000; w := 50000; f := true; p := @n;\n  m.i1 := 5; m.s1 := 'M'; n.i1 := 6; n.s1 := 'N'; a[1].i1 := 7; a[2].i1 := 8; a[1].s1 := 'A'; a[2].s1 := 'B';\n"
    for t in range(len(sigs)): main+=f'  v{t} := {R(given[t])}; x{t}[1] := {R(given[t])}; x{t}[2] := {R(given[t])}; m.f{t} := {R(given[t])}; n.f{t} := m.f{t};\n'
    for _ in range(r.randint(6,20)): main+=f'  {st([])};\n  state;\n'
    s=''.join(out)+'begin\n'+main+'end.\n'
    s='\n'.join(x if len(x)<230 else re.sub(r'(; |then |do | and )',r'\1\n',x) for x in s.split('\n'))
    return re.sub('\1(.*?)\2(.*?)\3',r'\1',s,flags=re.S).replace('{I}',''),re.sub('\1(.*?)\2(.*?)\3',r'\2',s,flags=re.S).replace('{I}','integer = smallint; ')
MODE='delphi'
def one(seed):
    ours,s=program(seed); d=tempfile.mkdtemp(); p=d+'/a.pas'
    open(p,'w').write('{$modeswitch advancedrecords}{$modeswitch result}{$R-}{$Q-}{$H-}{$B-}{$V-}\n'+s)
    r=subprocess.run(['fpc','-M'+MODE,'-Sc','-v0e','-o'+d+'/a',p],capture_output=True,text=True)
    if r.returncode: return seed,ours,'FPC: '+r.stdout[-400:]
    try: x=subprocess.run([d+'/a'],capture_output=True,timeout=5)
    except subprocess.TimeoutExpired: return seed,ours,'never'
    return seed,ours,x.stdout.decode('latin1') if not x.returncode else 'stopped'
def main(a,b,what='procedures as values, methods, values in texts'):
    bad=skip=0; k=None
    if os.path.exists(pas.R+'/build/compiler.pgz'): from test_k2 import K2; k=K2()
    with ThreadPoolExecutor(8) as ex: got=list(ex.map(one,range(a,b)))
    for seed,s,want in got:
        if want in('never','stopped') or want.startswith('FPC'):
            skip+=1
            if want.startswith('FPC') and '-v' in sys.argv: print(seed,want)
            continue
        out,r=pas.run(s,'',300_000_000)
        if k and seed<a+60:
            c=k.compile(s)
            if c[0]!=r.error or not r.error and c[7]!=bytes(pas.memory(0x2000,r.size)): bad+=1; print('---',seed,'on the K2 not the same')
        have=f'error {r.error} line {r.mistake_line}' if r.error else f'stops {r.run_error:x} line {r.run_line}' if r.run_error else out.replace('\r\n','\n')
        if have!=want:
            bad+=1
            if bad<4: open(f'/tmp/methods{seed}.pas','w').write(s); print('---',seed,'see /tmp/methods%d.pas'%seed); h,w=have.split('\n'),want.split('\n'); i=next((i for i in range(min(len(h),len(w))) if h[i]!=w[i]),0); print('have',h[i][:200]); print('want',w[i][:200])
    print(f'{what}: {b-a} programs, {bad} different, {skip} left out'); return bad>0
if __name__=='__main__': a=[int(x) for x in sys.argv[1:3] if x.isdigit()] or [1,101]; sys.exit(main(*a))
