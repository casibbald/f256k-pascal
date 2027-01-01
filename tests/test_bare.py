"""Programs without the run-time ({$BARE}), in a machine that has nothing else and whose memory is full of rubbish:   python tests/test_bare.py [HOW_MANY]

Programs made by chance are compiled twice, with the run-time and without it: both must write the same.  And by hand: mistakes, sets, texts, interrupts, places."""
import ctypes,re,sys
import pas,free_chance
L=pas.L; L.pascal_alone.argtypes=[ctypes.c_uint64,ctypes.c_char_p]; L.pascal_place.argtypes=[ctypes.c_char_p,ctypes.c_int]; M=ctypes.create_string_buffer(65536)
BARE='{$BARE} {$CODE $4000,$EFFF} {$DATA $0200,$0FFF} {$STACK $1000,$1FFF}\n'
ALONE='var n_: word absolute $2000; o_: array[0..8190] of char absolute $2002;\nprocedure put(c: char); begin o_[n_] := c; n_ := n_ + 1 end;\n'; BESIDE='procedure put(c: char); begin write(c) end;\n'
SAY='''procedure say(const s: string); var i: integer; begin for i := 1 to length(s) do put(s[i]) end;
procedure num(i: integer); var s: string[7]; begin s := ''; if i < 0 then put('-'); repeat s := chr(48 + abs(i mod 10)) + s; i := i div 10 until i = 0; say(s); put(' ') end;
procedure line; begin put(chr(13)); put(chr(10)) end;
'''
FAILED="procedure failed(number, place: integer); begin say('!'); num(number); num(place) end;\n"
def alone(s,cycles=400_000_000):
    """(error,line) or (what it wrote, how it ended, bytes)"""
    o,r=pas.run(s)
    if r.error: return r.error,r.mistake_line
    h=L.pascal_alone(cycles,M); m=M.raw; n=m[0x2000]|m[0x2001]<<8; return m[0x2002:0x2002+n].decode('latin1') if h==1 and n<8190 else '?',h,r.size
def both(head,rest,bare=BARE):
    """with the run-time, and without;  rest begins behind the program's name, and its own begin stands at the beginning of a line"""
    i=rest.rindex('\nbegin')+6; return 'program Both;\n'+BESIDE+SAY+rest,bare+'program Both;\n'+ALONE+SAY+FAILED+rest[:i]+' n_ := 0;'+rest[i:]
def whole(a,end):
    """a write of free_chance.py, a piece at a time"""
    o=[]
    for x in a:
        x=re.sub(r'(:\d+)+$','',x.strip()); o.append(f'say({x})' if x[:1]=="'" or x in('t','u','c') else f'num(integer({x}))')
    return 'begin '+'; '.join(o+['line']*end)+' end'
def parts(s):
    o=['']; d=q=0
    for c in s:
        if c=="'": q^=1
        elif not q: d+=(c in'([')-(c in')]')
        if c==',' and not d and not q: o.append('')
        else: o[-1]+=c
    return o
def by_chance(k):
    p=free_chance.Make(k).program().replace('{I}',''); p=p[p.index('\n')+1:]; o=''; i=0
    for a,b in((r'\breal\b','integer'),(r'x: integer = \d\.5','x: integer = 2'),(r'x \*= 0\.5','x -= 1'),(r'x := 1\.25','x := 1'),(r'x /= 2','x += 2'),(r'x := (word\([^\n;]*\))',r'x := integer(\1)'),(r'(x := [^\n;]*) / 4',r'\1 div 4'),(r'writeln\n','line\n')): p=re.sub(a,b,p)
    for m in re.finditer(r'\bwrite(ln)?\(',p):
        if m.start()<i: continue
        e=m.end(); d=1; q=0
        while d: c=p[e]; q^=c=="'"; d+=0 if q else (c=='(')-(c==')'); e+=1
        o+=p[i:m.start()]+whole(parts(p[m.end():e-1]),bool(m[1])); i=e
    return both('',o+p[i:])
HAND={
'sets':"""type day = (mo, tu, we, th, fr); days = set of day; letters = set of char;
var d: days; l: letters; i: day; c: char;
procedure show(const x: days); var k: day; begin for k := mo to fr do if k in x then put(chr(65 + ord(k))) else put('.'); line end;
begin
  d := [mo, we..fr]; show(d); show(d - [th]); show(d * [tu, we]); show(d + [tu]); if [we] <= d then say('in'); if d <> [] then say('some'); line;
  l := ['a'..'f', 'x']; for c := 'a' to 'z' do if c in l then put(c); line; if l >= ['b'] then say('has b'); exclude_one
end.""".replace('; exclude_one',''),
'texts':"""var s, t: string; u: string[5]; i: integer; a: array[1..4] of char;
function twice(const x: string): string; begin twice := x + x end;
begin
  s := 'one'; t := twice(s) + '-' + s; say(t); line; insert('XY', t, 3); say(t); delete(t, 1, 2); say(t); num(pos('on', t)); num(length(t)); u := t; say(u); line;
  if s < t then say('less') else say('more'); for i := 1 to length(t) do t[i] := upcase(t[i]); say(t); say(copy(t, 2, 3)); a := 'abcd'; s := a; say(s); if s = 'abcd' then say('=')
end.""",
'numbers':"""type pair = record a, b: integer; c: array[0..2] of byte end; p = ^pair;
var i: integer; w: word; r, q: pair; z: p; m: array[1..3, 0..4] of integer; f: function(n: integer): integer;
function fac(n: integer): integer; begin if n < 2 then fac := 1 else fac := n * fac(n - 1) end;
function deep(a: integer; const b: pair; var c: integer): pair; var x: array[0..299] of byte; procedure inner; begin c := c + a; x[299] := 7 end; begin inner; Result := b; Result.a := c + x[299] end;
begin
  for i := 1 to 7 do num(fac(i)); w := 60000; num(w div 7); num(w mod 7); num(-17 div 5); num(-17 mod 5); num(1 shl 5); num(-1 shr 12); line;
  r.a := 5; r.b := -6; r.c[1] := 200; i := 3; q := deep(4, r, i); num(q.a); num(q.b); num(q.c[1]); num(i); z := @r; z^.a := 77; num(r.a); f := @fac; num(f(5)); line;
  for i := 0 to 14 do m[1 + i mod 3, i mod 5] := i * i; for i := 0 to 14 do num(m[1 + i mod 3, i mod 5]); move(m[1, 0], m[2, 1], 6); fillchar(r, 4, 1); num(r.a); num(m[2, 2])
end."""}
FAIL={'an index':("var a: array[1..5] of integer; i: integer;\nbegin\n  i := 9;\n  a[i] := 1\nend.",144),'nothing divided':("var i: integer;\nbegin\n  i := 0;\n\n  i := 7 div i\nend.",2),
  'assert':("var i: integer;\nbegin\n  i := 2;\n  assert(i = 2);\n  assert(i = 3)\nend.",227),'for ever':("procedure p(i: integer); begin p(i + 1) end;\nbegin\n  p(1)\nend.",255),
  'a range':("{$R+}\nvar b: 1..9; i: integer;\nbegin\n  i := 10;\n  b := i\nend.",145),'a text':("var s: string;\nbegin\n  s := 'x';\n  repeat s := s + s until false\nend.",16)}
REFUSED=[("begin\n  writeln('x')\nend.",231),("var f: text;\nbegin\n  reset(f)\nend.",231),("var p: ^integer;\nbegin\n  new(p)\nend.",231),("var r: real;\nbegin\n  r := 1.5;\n  r := r * r\nend.",231),("begin\n  try halt except end\nend.",231),
  ("type c = class end;\nvar x: c;\nbegin\n  x := c.create\nend.",231),("var s: ansistring;\nbegin\n  s := 'x'\nend.",231),("{$CODE $1800,$4000}\nbegin\nend.",232),("var a: array[1..4000] of byte;\nbegin\nend.",98),("procedure i; interrupt $1234;\nbegin end;\nbegin\nend.",233)]
def main(n):
    bad=0; sizes=[]
    def told(what,*a): print('---',what,*[str(x)[:600] for x in a],sep='\n'); return 1
    for k in range(n):
        a,b=by_chance(k); w,r=pas.run(a); g=alone(b)
        if r.error or r.run_error: bad+=told(f'by chance {k}: with the run-time',r.error,r.mistake_line,r.run_error,a) if r.run_error!=-1 else 0
        elif g[0]!=w: bad+=told(f'by chance {k}',w[-300:],str(g[0])[-300:],g[1:])
        else: sizes.append(g[2])
    for k,s in HAND.items():
        a,b=both('',s); w,r=pas.run(a); g=alone(b)
        if r.error or r.run_error or g[0]!=w: bad+=told(k,r.error,r.mistake_line,r.run_error,w,g)
    for k,(s,number) in FAIL.items():             # the number, and the same line as with the run-time
        a,b=both('',s); _,r=pas.run(a); g=alone(b); t=re.fullmatch(r'!(-?\d+) (-?\d+) ',str(g[0])); line=lambda p,n: n-p.count('\n',0,p.rindex(s.split('\n')[0]))
        at=L.pascal_place(b.encode('latin1'),int(t[2])&65535) if t else 0
        if not t or int(t[1])!=number or r.run_error&255!=number or not at or r.run_line and line(b,at)!=line(a,r.run_line): bad+=told(k,g,at,r.run_error,r.run_line)
    for s,number in REFUSED:
        g=alone(BARE+s)
        if g[0]!=number: bad+=told('refused',s,g)
    g=alone('{$BARE}\nbegin end.'); bad+=g[1]!=1
    print(f'without the run-time: {n} programs by chance, {len(HAND)+len(FAIL)+len(REFUSED)} by hand, {bad} wrong; the smallest is {g[2]} bytes'); return bad>0
if __name__=='__main__': sys.exit(main(int(sys.argv[1]) if len(sys.argv)>1 else 150))
