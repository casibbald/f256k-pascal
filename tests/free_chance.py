"""Programs made by chance with what Turbo Pascal 3 has not: Free Pascal says what is right.   python tests/free_chance.py [FIRST LAST]     (needs fpc)

+= and the like, inc, dec, break, continue, Result, exit(value), values from the beginning, const parameters, low, high, string without a length."""
import os,random,subprocess,sys,tempfile
from concurrent.futures import ThreadPoolExecutor
import pas
class Make:
    def __init__(s,seed): s.r=random.Random(seed); s.n=0; s.funcs=[]; s.loops=0; s.func=0; s.deep=0; s.whole=[]; s.fixed=set()
    def pick(s,*a): return s.r.choice(a)
    def num(s,d=2):                                          # each step cut to 16 bits, for Free Pascal works with 32
        c=s.r.randrange(9 if d else 4)
        if c<2: return str(s.r.choice([0,1,2,3,5,7,10,100,255,256,1000,32767]))
        if c<4: return s.pick(*s.whole)
        if c==4: return f'a[{s.index()}]'
        if c==5 and s.funcs: f,k=s.pick(*s.funcs); return f'{f}({s.num(d-1)}, {s.num(d-1)})'
        if c==6: return f'integer({s.num(d-1)} {s.pick("div","mod")} {s.r.randrange(1,20)})'
        if c==7: return s.pick('low(a)','high(a)','length(t)','ord(c)','integer(b)','high(small)','length(a)')
        return f'integer({s.num(d-1)} {s.pick("+","-","*")} {s.num(d-1)})'
    def word(s,d=2):                                         # 0 to 65535, and never beside a whole number with a sign: Free Pascal would work with 32 bits
        c=s.r.randrange(9 if d else 4)
        if c<2: return f'word({s.r.choice([0,1,9,255,256,4097,32767,32768,40000,65535])})'
        if c<4: return s.pick('w1','w2',f'w[{s.index()}]')
        if c==4: return f'word({s.num(d-1)})'
        if c==5: return f'word({s.word(d-1)} {s.pick("div","mod")} {s.r.choice([1,3,7,10,256,30000,50000])})'
        if c==6: return s.pick('pw^',f'pw[{s.r.randrange(4)}]',f'(pw + {s.r.randrange(4)})^','word(pw - pword(@w[1]))')
        if c==7: return f'word({s.word(d-1)} shr {s.r.randrange(16)})'
        return f'word({s.word(d-1)} {s.pick("+","-","*","and","or","xor")} {s.word(d-1)})'
    def word_stmt(s,i):
        c=s.r.randrange(10); g=s.pick('w1','w2',f'w[{s.index()}]','pw^',f'pw[{s.r.randrange(4)}]')
        if c<3: return f'{g} {s.pick(":=","+=","-=","*=")} {s.word()}'
        if c==3: return s.pick(f'inc({g})',f'dec({g})',f'inc({g}, {s.r.randrange(300)})')
        if c==4: return s.pick('pw := @w[1]','pw := @w[3]','if pw < pword(@w[5]) then inc(pw)','if pw > pword(@w[1]) then dec(pw)','if pw - pword(@w[1]) < 3 then inc(pw, 2)','pw := @w[2]; dec(pw)')
        if c==5: return f"writeln({s.word()}, ' ', {s.word(1)}:7)" if not s.func else f'x := {s.word(1)}'
        if c==6: return f'if {s.word(1)} {s.pick("<",">","=","<>","<=",">=")} {s.word(1)} then {s.goal()} += 1 else {g} := {s.word(1)}'
        if c==7: return f'case {s.word(1)} of 0..99: {s.goal()} := 5; 100..33000, 65000..65535: {g} := 7 else dec({g}) end'
        if c==8: return s.pick(f'for w3 := {s.r.randrange(32760,32769)} to {s.r.randrange(32760,32775)} do {s.goal()} += integer(w3)',f'for w3 := {s.r.randrange(9)} downto {s.r.randrange(9)} do {g} += w3',f'for w3 in w do {g} := word({g} * 3 + w3)',f'for c in t do {s.goal()} += ord(c)',f'for z in a do {s.goal()} += z')
        return f'x := {s.word(1)} / 4' if not s.func else f'x := {s.word(1)}'
    def index(s): return s.pick(str(s.r.randrange(1,9)),f'1 + abs(integer({s.num(0)} mod 8))')
    def cond(s): return s.pick(f'{s.num(1)} {s.pick("<",">","=","<>","<=",">=")} {s.num(1)}',f'odd({s.num(1)})',f"c {s.pick('<','>','=')} '{s.pick(*'aczX')}'",f"t {s.pick('<','>','=')} {s.text()}",f'({s.num(1)} > {s.num(1)}) {s.pick("and","or")} (length(t) < {s.r.randrange(30)})')
    def text(s): return s.pick("'x'","'abc'","''","t","'c' + t","copy(t, 2, 3)","u")
    def goal(s): return s.pick(*[v for v in s.whole if v not in s.fixed] or ['a[1]'])
    def body(s,ind,n=None): return ''.join(s.stmt(ind) for _ in range(n or s.r.randrange(1,5)))
    def block(s,ind): return 'begin\n'+s.body(ind+'  ')+ind+'end'
    def stmt(s,i):
        if s.r.random()<.25: return f'{i}{s.word_stmt(i)};\n'
        s.deep+=1; c=s.r.randrange(20 if s.deep<5-2*s.func else 11); g=s.goal(); o=''
        if c==0: o=f'{g} := {s.num()}'
        elif c==1: o=f'{g} {s.pick("+=","-=","*=")} {s.num()}'
        elif c==2: o=f'a[{s.index()}] {s.pick("+=","-=","*=",":=")} {s.num()}'
        elif c==3: o=s.pick(f'inc({g})',f'dec({g})',f'inc({g}, {s.num()})',f'dec(a[{s.index()}])',f'inc(a[{s.index()}], {s.num(1)})',f'inc(r.fx, {s.num(1)})',f'r.a[{s.index()}] += {s.num(1)}')
        elif c==4: o=s.pick(f'if length(t) < 120 then t += {s.text()}',f't := {s.text()}',f'if length(u) < 9 then u += {s.pick("c",chr(39)+"q"+chr(39))}')
        elif c==5: o=s.pick("if c < 'y' then inc(c)","c := 'a'",'inc(b)','dec(b)',f'inc(b, {s.r.randrange(9)})','inc(c, 1)')
        elif c==6: o=s.pick(f'x += {s.r.randrange(9)}',f'x *= 0.5',f'x -= {s.pick(*s.whole)}','x := 1.25','x /= 2') if not s.func else f'{g} += 1'
        elif c==7 and not s.func: o=f'writeln({s.num()}, \' \', t, c, b, \' \', x:0:3)' if s.r.random()<.5 else f'writeln({s.num(1)}:7, r.fx)'
        elif c==8 and s.loops: o=f'if {s.cond()} then {s.pick("break","continue")}'
        elif c==9 and s.func: o=s.pick(f'if {s.cond()} then exit({s.num()})',f'Result += {s.num(1)}',f'if {s.cond()} then exit',f'Result := {s.num()}')
        elif c<11: o=f'{g} -= 1'
        elif c<13: o=f'if {s.cond()} then {s.block(i)}'+(f' else {s.block(i)}' if s.r.random()<.5 else '')
        elif c==13: o=f'case {s.num(1)} of 0..5: {s.goal()} += 1; 7, 9: {s.block(i)}; else {s.goal()} := 3 end'
        elif c==14: o=f'with r do {s.block(i)}'
        else:
            s.n+=1; v=f'k{s.n}'; s.loops+=1; s.counters.append(v); lim=s.r.randrange(1,7)
            if c<17: s.whole.append(v); s.fixed.add(v); o=f'for {v} := {s.pick("1","low(a)")} to {lim} do {s.block(i)}' if c==15 else f'for {v} := {lim} downto 1 do {s.block(i)}'; s.whole.remove(v)
            elif c==17: o=f'{v} := 0;\n{i}while {v} < {lim} do begin\n{i}  inc({v});\n{s.body(i+"  ")}{i}end'
            else: o=f'{v} := 0;\n{i}repeat\n{i}  {v} += 1;\n{s.body(i+"  ")}{i}until ({v} >= {lim}) or {s.pick("false","("+s.cond()+")")}'
            s.loops-=1
        s.deep-=1; return f'{i}{o};\n'
    def program(s):
        g=['g','h']; init={v:s.r.randrange(-99,999) for v in g}; s.whole=g[:]
        fs=''
        for n in range(s.r.randrange(3)):
            s.func=1; s.counters=[]; s.whole=['p','q','l']; const=s.pick('','const '); s.fixed={'q'} if const else set(); body=s.body('  ')      # only its own names, or it would matter what is looked at first
            own="  t: string = 'local';\n  u: string[12] = 'v';\n  c: char = 'm';\n  b: byte = 7;\n  x: real = 0.5;\n  a: row = (8, 7, 6, 5, 4, 3, 2, 1);\n  r: rec;\n  w: words = (1, 65535, 3, 40000, 5, 6, 7, 8);\n  w1: word = 50000;\n  w2, w3: word;\n  pw: pword;\n  z: integer;\n"
            fs+=f'function f{n}({const}p0, q: integer): integer;\nvar p: integer = 1;\n  l: integer = {s.r.randrange(-50,50)};\n{own}'+(f'  {", ".join(s.counters)}: integer;\n' if s.counters else '')+f'begin\n  Result := q; p := p0;\n  w2 := 9; pw := @w; r.fx := q; for z := 1 to 8 do r.a[z] := q;\n  \n{body}  Result += l\nend;\n\n'; s.funcs.append((f'f{n}',2))
        s.func=0; s.counters=[]; s.whole=g+['g2']; s.fixed=set(); body=s.body('  ',7)
        end=''.join(f"writeln({v});\n  " for v in ('g','h','g2','t','u','ord(c)','b','x:0:3','r.fx'))
        return f"""program P{s.n};
type {{I}}small = 1..77; words = array [1..8] of word; pword = ^word; row = array [1..8] of integer; rec = record fx: integer; a: row end;
var g: integer = {init['g']};
  h: integer = {init['h']};
  calls: integer = 0;
  t: string = 'start';     // as long as one can be
  u: string[12] = 'uu';
  c: char = 'k';
  b: byte = 250;
  x: real = 2.5;
  a: row = (1, 2, 3, 4, 5, 6, 7, 8);
  w: words = (1, 2, 65535, 4, 30000, 40000, 7, 8);
  w1: word = 60000;
  w2, w3: word; pw: pword;
  g2, z: integer; r: rec;
{fs}var {', '.join(s.counters+['zz'])}: integer;
begin
  g2 := 0; w2 := 3; pw := @w[1]; r.fx := 0; for z := 1 to 8 do r.a[z] := z;
{body}  {end}for z := low(a) to high(a) do write(a[z], ' ', r.a[z], ' ', w[z], ' ');
  writeln(w1, ' ', w2, ' ', pw - pword(@w[1]));
  writeln
end.
"""
def alike(a,b):                                              # (10.8125 to three places: Free Pascal goes up, Turbo Pascal's way down)
    def same(x,y):
        try: return x==y or '.' in x and abs(float(x)-float(y))<.0011
        except ValueError: return False
    return len(a)==len(b) and all(map(same,a,b))
def one(seed):
    src=Make(seed).program(); d=tempfile.mkdtemp(); p=f'{d}/a.pas'
    open(p,'w').write('{$pointermath on}{$T-}{$H-}{$R-}{$Q-}{$B'+'+-'[seed&1]+'}\n'+src.replace('{I}','integer = smallint; '))
    r=subprocess.run(['fpc','-Mdelphi','-Sc','-v0e',f'-o{d}/a',p],capture_output=True,text=True)
    if r.returncode: return seed,src,'FPC: '+r.stdout[-400:],''
    try: want=subprocess.run([f'{d}/a'],capture_output=True,timeout=5).stdout.decode('latin1')
    except subprocess.TimeoutExpired: want='(never ends)'
    subprocess.run(['rm','-rf',d]); return seed,src,want,None
def main(a,b):
    bad=skip=0
    with ThreadPoolExecutor(8) as ex: got=list(ex.map(one,range(a,b)))
    for seed,src,want,_ in got:
        if want.startswith(('FPC','(never')): skip+=1; (want[0]=='F' and skip<3) and print(seed,want); continue
        have=pas.ask('{$B-}'*(seed&1)+src.replace('{I}',''),'',True,400_000_000)
        if 'Run-time error 10' in have: skip+=1; continue       # a string over 255 letters: Turbo Pascal stops, Free Pascal cuts
        have,want=(''.join(c for c in x if c>=' ' or c=='\n') for x in (have,want))
        if not alike(have.split(),want.split()):
            bad+=1; h=have.split(); w=want.split(); n=next((i for i,(x,y) in enumerate(zip(h,w)) if x!=y),min(len(h),len(w)))
            have=' '.join(h[max(0,n-5):n+8]); want=' '.join(w[max(0,n-5):n+8])
            if bad<4: open(f'/tmp/bad{bad}.pas','w').write(src.replace('{I}','')); print(f'--- {seed}\n   Free Pascal: {want[:300]!r}\n   ours:        {have[:300]!r}')
    print(b-a,'programs beside Free Pascal:',bad,'different,',skip,'left out'); return bad>0 or skip>(b-a)//4
if __name__=='__main__': sys.exit(main(*(int(x) for x in sys.argv[1:3])) if len(sys.argv)>2 else main(0,300))
