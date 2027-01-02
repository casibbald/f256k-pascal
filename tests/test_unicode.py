"""unicodestring in the large heap (src/run/65c02/heap.s), against Python.   python tests/test_unicode.py [ROUNDS]"""
import os,random,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from rt import Run
VARS=0x3FF7; N=8
to_wide=lambda b: [c if c<192 else c-192+0x410 for c in b]
to_byte=lambda w: bytes(c if c<192 else c-0x410+192 if 0x410<=c<=0x44F else 63 for c in w)
def main(rounds,large):
    r=Run(); m=r.m; m.mem[0xD6A7]=0x91 if large else 0x11; rnd=random.Random(3+large); at=r.at; bad=0; most={}; r.put(VARS,bytes(4*N)); a=[b'']*N; u=[[]]*N
    def big(name,ax=0,**zp): m.y=at[name]; x=r.call('BIG',ax&65535,**{k:w&65535 for k,w in zp.items()}); most[name]=max(most.get(name,0),r.cycles); return x
    va=lambda i: VARS+2*i
    vu=lambda i: VARS+2*N+2*i
    h=lambda v: int.from_bytes(r.get(v,2),'little')
    flat=lambda a,n: bytes(m.far[a:a+n]); word=lambda b: int.from_bytes(b,'little')
    text=lambda p: flat(p*32+8,word(flat(p*32+4,2))) if p else b''
    wide=lambda p: [word(flat(p*32+16+2*i,2)) for i in range(word(flat(p*32+6,2)))] if p else []
    def check(what,got,want):
        nonlocal bad
        if got!=want: bad+=1; bad<9 and print(now,what,'got',str(got)[:150],'wanted',str(want)[:150])
    big('H_AVAIL'); free=word(bytes(m.mem[0x30:0x34]))
    for now in range(rounds):
        i,j=rnd.randrange(N),rnd.randrange(N); q=rnd.random(); f=rnd.randrange(4); g=lambda v,b: big('H_DUP',h(v)) if f&b else h(v); keeps=rnd.randrange(65536)
        if q<.2:
            s=bytes(rnd.choice(rnd.choice([b'ab',bytes(range(1,256))])) for _ in range(rnd.choice([0,1,5,16,31,32,33,64,90,255]))); r.put(0x7000,bytes([len(s)])+s); big('H_SET',big('H_STR',0x7000),R=va(i)); a[i]=s
            if rnd.random()<.1: p=big('H_CAT',big('H_DUP',h(va(i))),R=h(va(j)),L=1); big('H_SET',p,R=va(i)); a[i]=(a[i]+a[j]); 
            if len(a[i])>2000: big('H_SET',0,R=va(i)); a[i]=b''
        elif q<.4: p=big('H_A2U',g(va(i),1),L=f&1,R=keeps); check('R stays',r.zp('R') if hasattr(r,'zp') else word(bytes(m.mem[at['R']:at['R']+2])),keeps); big('H_SET',p,R=vu(j)); u[j]=to_wide(a[i])
        elif q<.55: p=big('H_U2A',g(vu(i),1),L=f&1,R=keeps); check('U2A',text(p),to_byte(u[i])); big('H_DROP',p)
        elif q<.6: c=rnd.choice([65,0x410,0x20AC,0xFF]); p=big('H_W2U',c,R=keeps,L=1); check('W2U',wide(p),[c]); big('H_SET',p,R=vu(i)); u[i]=[c]
        elif q<.75: x=big('H_UCMP',g(vu(i),1),R=g(vu(j),2),L=f); check('UCMP',x&255,0 if u[i]==u[j] else 255 if u[i]<u[j] else 1)
        elif q<.9:
            if rnd.random()<.6 and u[j]: k=rnd.randrange(len(u[j])); n=rnd.randrange(1,40); p=big('H_SLICE',n,R=big('H_DUP',h(vu(j))),L=k); big('H_SET',p,R=vu(i)); u[i]=u[j][k:k+n]
            if len(u[j])<600: s=lambda w:''.join(map(chr,w)); x=big('H_UPOS',g(vu(i),1),R=g(vu(j),2),L=f); check('UPOS',x,s(u[j]).find(s(u[i]))+1 if u[i] else 0)
        else:
            big('H_SET',big('H_DUP',h(vu(j))),R=vu(i)); u[i]=u[j]; big('H_OWN',0,R=vu(i)); check('H_OWN',h(vu(i))!=h(vu(j)) or i==j or not u[i],True)
            if u[i]: p=h(vu(i))*32+16; m.far[p]=7; u[i]=[u[i][0]&0xFF00|7]+u[i][1:]
        for x in(i,j): check('text',text(h(va(x))),a[x]); check('wide',wide(h(vu(x))),u[x])
        if now%200==199:
            for x in range(N): big('H_SET',0,R=va(x)); big('H_SET',0,R=vu(x)); a[x]=b''; u[x]=[]
            big('H_AVAIL'); check('all is free again',word(bytes(m.mem[0x30:0x34])),free)
    print(f'unicodestring, {"1.5 MB" if large else "64 KB"}: {rounds} rounds, {bad} wrong; at most cycles: '+', '.join(f'{k[2:]} {c}' for k,c in most.items())); return bad>0
D="""type texts = array of unicodestring; rec = record n: integer; u: unicodestring end;
var u, v: unicodestring; s: string; a: ansistring; w: widechar; c: char; i, k: integer; t: texts; r, q: rec; b: longint;
function twice(x: unicodestring): unicodestring; begin twice := x + x end;
function count(const x: unicodestring; y: widechar): integer; var z: widechar; begin count := 0; for z in x do if z = y then inc(Result) end;
procedure mark(var x: unicodestring); begin x[1] := '*'; x := x + '!' end;
procedure say(x: string); begin write('<', x, '>') end;
procedure say2(x: ansistring); begin write('{', x, '}') end;
begin b := bigavail;
"""
P=[("u := 'hello'; write(u, length(u), u[1], ord(u[2]));","hello5h101"),
("u := 'ab'; v := u; v[1] := 'x'; write(u, v); u := v; u[2] := 'y'; write(u, v);","abxbxyxb"),
("s := 'one'; a := 'two'; u := s; v := a; write(u, v, u + v, u + s, s + u, a + u, u + a, 'x' + u, u + 'x', 'yes' + u, u + 'yes');","onetwoonetwooneoneoneonetwooneonetwoxoneonexyesoneoneyes"),
("u := 'abc'; s := u; a := u; write(s, a, length(s), length(a)); c := 'q'; u := c; write(u); u := 'z'; write(u); u := ''; write(length(u), '.');","abcabc33qz0."),
("u := 'abc'; v := 'abd'; write(u < v, u = v, u = 'abc', 'abc' = u, u > 'ab', u <> v, 'b' > u, u >= a); s := 'abc'; write(s = u, u = s); a := s; write(a = u, u = a, u = 'a');","TRUEFALSETRUETRUETRUETRUETRUETRUETRUETRUETRUETRUEFALSE"),
("u := 'hello world'; write(copy(u, 1, 5), copy(u, 7, 99), copy(u, 0, 2), pos('wor', u), pos(u, u), pos('x', u), pos('o', u)); s := 'lo'; write(pos(s, u)); a := 'rld'; write(pos(a, u)); v := 'l'; write(pos(v, 'hall'), pos(v, a));","helloworldhe710549" "32"),
("u := 'hello'; delete(u, 2, 3); write(u); insert('ell', u, 2); write(u); insert('>', u, 1); insert('<', u, 99); write(u); s := '-'; insert(s, u, 2); a := '+'; insert(a, u, 2); v := '='; insert(v, u, 2); insert(widechar(65), u, 2); write(u);","hohello>hello<>A=+-hello<"),
("a := 'ab'; u := 'xy'; insert(u, a, 2); write(a); s := 'pq'; write(s + a + u);","axybpqaxybxy"),
("u := 'abc'; write(high(u), low(u)); setlength(u, 2); write(u, length(u)); setlength(u, 0); write(u, length(u));","31ab20"),
("u := 'banana'; write(count(u, 'a'), count(u, 'b')); mark(u); write(u); write(twice(u), twice('o'), twice(s + 'x')); for w in u do write(ord(w), ' ');","31*anana!*anana!*anana!oox" "x42 97 110 97 110 97 33 "),
("u := widechar($20AC); u := u + widechar($411); write(length(u), ord(u[1]), ' ', ord(u[2]), u); a := u; write(ord(a[1]), ord(a[2])); u := a; write(ord(u[2]));","28364 1041?\xc163193" "1041"),
("w := 'a'; u := 'abc'; if u[1] = w then write('same'); if u[2] = 'b' then write('b'); if u[3] <> 'b' then write('c'); u[1] := u[3]; u[2] := w; write(u); c := chr(ord(u[1])); write(c); c := 'k'; u[1] := c; write(u); w := c; write(w); w := widechar(ord(w) + 1); write(w);",'samebccacckackl'),
("u := 'text'; say(u); say2(u); say(u + 's'); write(char(u[1]) = 't');",'<text>{text}<texts>TRUE'),
("setlength(t, 3); t[0] := 'zero'; t[1] := t[0] + '1'; t[2] := 'x'; t[1][1] := 'Z'; write(t[0], t[1], t[2]); push(t, 'last'); insert('first', t, 0); for i := 0 to high(t) do write(t[i], ' '); delete(t[1], 1, 1); write(t[1]);","zeroZero1xfirst zero Zero1 x last ero"),
("r.u := 'in'; q := r; q.u[1] := 'o'; write(r.u, q.u); with r do u := u + u; write(r.u);","inoninin"),
("u := 'x'; for i := 1 to 9 do u := u + u; write(length(u)); u += 'end'; write(length(u), copy(u, 511, 9));","512515xxend"),
("u := 'abc'; write(u:6, '|'); s := 'num'; str(42, s); u := s; val(u, i, k); write(i, k); write(concat(u, 'a', u));","   abc|42042a42"),
("u := 'ab'; write(u[3]);",0x90),("u := 'ab'; write(u[0]);",0x90),("u := 5;",44),("i := u;",44),("t := u;",44),("u := t;",44),("w := 'ab';",44),
]
def programs():
    import pas; bad=0; k=None
    if os.path.exists(pas.R+'/build/compiler.pgz'): from test_k2 import K2; k=K2()
    for s,want in P:
        src=(D+s+" u := ''; v := ''; setlength(t, 0); a := ''; r.u := ''; q.u := '' end.").replace('; ',';\n')
        for large in(1,0):
            pas.L.pascal_large(large); x,r=pas.run(src,'',200_000_000); got=r.error or r.run_error or x
            if got!=want: bad+=1; print(s[:100],large,'got',repr(got),'wanted',repr(want))
        c=k and k.compile(src)
        if c and (c[0]!=r.error or not r.error and c[7]!=bytes(pas.memory(0x2000,r.size))): bad+=1; print('---',s,'\non the K2 not the same',c[:4])
    rnd=random.Random(4)
    for n in range(30):                         # the unit Utf8
        t=''.join(rnd.choice('abc Zя'+'éЖ€日😀\uFFFD~') for _ in range(rnd.randrange(0,14))); b=t.encode()+(bytes(rnd.randrange(128,256) for _ in range(2)) if n%3==0 else b'')
        src="uses Utf8;\nvar a: ansistring; u: unicodestring; i: integer;\nbegin a := '';\n"+''.join(f'a := a + chr({c});\n' for c in b)+"u := utf8decode(a);\nfor i := 1 to length(u) do write(ord(u[i]), ' ');\na := utf8encode(u);\nwrite('| ');\nfor i := 1 to length(a) do write(ord(a[i]), ' ') end."
        pas.L.pascal_large(n&1); o,r=pas.run(src,'',500_000_000); d=b.decode('utf-8','replace'); w=d.encode('utf-16-le'); w=[w[i]|w[i+1]<<8 for i in range(0,len(w),2)]
        want=''.join(f'{x} ' for x in w)+'| '+''.join(f'{x} ' for x in d.encode())
        if r.error or r.run_error or o!=want: bad+=1; print(b,r.error,r.run_error,o[:200],want[:200])
    print(f'unicodestring: {len(P)+30} programs, {bad} wrong'); return bad>0
if __name__=='__main__': n=int((sys.argv+['1500'])[1]); a=main(n,1); b=main(n,0); c=programs(); sys.exit(a or b or c)
