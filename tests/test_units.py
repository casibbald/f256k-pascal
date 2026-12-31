"""Units, and what can go wrong with them: here, and in the compiler as the K2 has it.   python tests/test_units.py"""
import os,sys,tempfile,shutil
import pas
B='unit %s; interface %s implementation %s end.'
SHAPES="""unit shapes; interface
type shape = class
  x, y: integer;
  constructor create(px, py: integer);
  destructor destroy; override;
  function area: integer; virtual; abstract;
  function sum: integer;
  procedure move(d: integer); virtual;
  property left: integer read x write x;
  property place: integer read sum;
end;
box = class(shape) w: integer; function area: integer; override; end;
error = class text: string[20]; end;
procedure fail(const s: string);
procedure show(s: shape);
implementation
constructor shape.create(px, py: integer); begin inherited create; x := px; y := py end;
destructor shape.destroy; begin write('~', x) end;
function shape.sum: integer; begin sum := x + y end;
procedure shape.move(d: integer); begin inc(x, d) end;
function box.area: integer; begin area := w * w end;
procedure fail(const s: string); var e: error; begin e := error.create; e.text := s; raise e end;
procedure show(s: shape); begin write('[', s.area, ' ', s.left, ' ', s.place, ']') end;
end."""
TEXTS="""unit book; interface
type entry = record name: ansistring; words: array[1..3] of ansistring end;
  note = class text: ansistring; constructor create(const s: ansistring); procedure more(const s: ansistring); virtual; end;
var all: ansistring = 'all';
procedure make(var e: entry; const s: ansistring; n: integer);
procedure say(e: entry);
procedure add(s: ansistring);
procedure clear;
procedure fail(n: integer; s: ansistring);
function long(n: integer): ansistring;
implementation
var kept: array[0..3] of ansistring; i: integer;
constructor note.create(const s: ansistring); begin text := s end;
procedure note.more(const s: ansistring); begin text := text + s end;
procedure make(var e: entry; const s: ansistring; n: integer); var k: integer; begin e.name := s; for k := 1 to 3 do e.words[k] := copy(s + '-word', k, n) end;
procedure say(e: entry); begin write(e.name, ':', e.words[1], ',', e.words[2], ',', e.words[3], ' '); e.name := '' end;
procedure add(s: ansistring); begin all := all + s; kept[length(all) and 3] := all end;
procedure clear; begin all := ''; for i := 0 to 3 do kept[i] := all end;
procedure fail(n: integer; s: ansistring); var t: entry; begin make(t, s + s, 5); if n = 0 then raise note.create(t.words[2]); fail(n - 1, t.name) end;
function long(n: integer): ansistring; begin if n = 0 then exit('.'); long := 'x' + long(n - 1) end;
end."""
TEXTS_USER="""program p; uses book;
var b, d: entry; c: array[1..2] of entry; n: note; i: integer; m: longint; t: ansistring;
begin
  m := bigavail; make(b, 'one', 3); c[2] := b; c[2].words[1] := c[2].words[1] + '+'; say(b); say(c[2]); add('x'); add('y'); write(all, ' ');
  n := note.create('hello'); n.more('!'); write(n.text, ' '); n.free;
  for i := 1 to 3 do try fail(i, b.name) except on e: note do t := t + e.text end;
  write(t, length(long(40)), ' '); b := d; c[2] := d; t := ''; clear; write(m - bigavail)
end."""
SHAPE_USER="""program p; uses shapes;
type my = class(shape) k: integer; function area: integer; override; procedure move(d: integer); override; end;
function my.area: integer; begin area := -k end;
procedure my.move(d: integer); begin inherited move(d * 2); k := k + d; if d = 0 then fail('nothing') end;
var a: array[1..2] of shape; i: integer; b: box;
begin
  b := box.create(3, 4); b.w := 5; a[1] := b; a[2] := my.create(1, 2);
  for i := 1 to 2 do begin a[i].move(10); show(a[i]) end;
  try a[2].move(0); write('no') except on e: error do write(e.text, a[2].left) end;
  try b.w := 1000; show(b); i := b.w div (b.w - 1000) except write(exitcode) end;
  a[2].left := 9; a[2].free; b.free;
  write(shapes.box.create(1, 1).x);
  fail('end')
end."""
GROW="unit g; interface type ints = array of integer; item = record k: ints; s: ansistring end; items = array of item;\nvar all: items; procedure add(n: integer; const s: ansistring); function last: ints; procedure clear; procedure up(var x: integer);\nimplementation var kept: ints;\nprocedure add(n: integer; const s: ansistring); var i: integer;\nbegin setlength(all, length(all) + 1); with all[high(all)] do begin setlength(k, n); for i := 0 to n - 1 do k[i] := i + n; s := g.all[0].s + '.' end; all[high(all)].s := s + all[high(all)].s; kept := all[high(all)].k end;\nfunction last: ints; begin last := kept end;\nprocedure clear; begin setlength(all, 0); setlength(kept, 0) end;\nprocedure up(var x: integer); begin x := x * 2 end;\nend."
GROW_USER="program p; uses g; var n: ints; i: integer; m: longint;\nbegin m := bigavail; add(3, 'a'); add(2, 'b'); up(all[0].k[1]); n := last; n[0] := 9; for i in all[0].k do write(i, ' '); write(all[1].k[0], all[1].s, length(last)); setlength(n, 0); clear; end."
CASES=[ ('arrays that can grow',GROW_USER,{'g':GROW},'3 8 5 9ba..2'),
 ('texts of any length',TEXTS_USER,{'book':TEXTS},'one:one,ne-,e-w one:one+,ne-,e-w allxy hello! neoneneoneneone41 -32'),
 # what it is, the program, its units, what we want: what it writes, or (the mistake, the line to look at in the program, the file, the line there)
 ('a private name','program p; uses a;\nbegin write(hid) end.',{'a':B%('A','','var hid: integer;')},(41,2,'',0)),
 ("a unit's unit is not seen",'program p; uses a;\nbegin write(x) end.',{'a':B%('A','uses b;',''),'b':B%('B','var x: integer;','')},(41,2,'',0)),
 ('they need each other','program p;\nuses a;\nbegin end.',{'a':B%('A','\nuses b;',''),'b':B%('B','\n\nuses a;','')},(208,2,'b.pas',3)),
 ('that is allowed, one in its implementation','program p; uses a;\nbegin write(fa, fb) end.',{'a':'unit A; interface function fa: integer; implementation uses b; function fa: integer; begin fa := fb + 1 end; end.','b':'unit b; interface function fb: integer; implementation uses a; function fb: integer; begin fb := 4 end; end.'},(41,2,'',0)),
 ('and used by the program too','program p; uses a, b;\nbegin write(fa, fb) end.',{'a':'unit A; interface function fa: integer; implementation uses b; function fa: integer; begin fa := fb + 1 end; end.','b':'unit b; interface function fb: integer; implementation uses a; function fb: integer; begin fb := 4 end; end.'},'54'),
 ('another name','program p;\n\nuses a;\nbegin end.',{'a':B%('B','','')},(209,3,'a.pas',1)),
 ('no unit at all','program p;\nuses a;\nbegin end.',{'a':'program a; begin end.'},(209,2,'a.pas',1)),
 ('it is not there','program p;\nuses a,\n  nothing;\nbegin end.',{'a':B%('A','','')},(210,3,'',0)),
 ('it is not there, for a unit','program p;\nuses a;\nbegin end.',{'a':B%('A','\nuses nothing;','')},(210,2,'a.pas',2)),
 ('another heading','program p;\nuses a;\nbegin end.',{'a':B%('A','procedure q(n: integer);','\nprocedure q(n: char); begin end;')},(207,2,'a.pas',2)),
 ('fewer parameters','program p;\nuses a;\nbegin end.',{'a':B%('A','procedure q(n, m: integer);','\nprocedure q(n: integer); begin end;')},(207,2,'a.pas',2)),
 ('another result','program p;\nuses a;\nbegin end.',{'a':B%('A','function q: integer;','\nfunction q: char; begin end;')},(207,2,'a.pas',2)),
 ('other names for the parameters','program p; uses a;\nbegin q(3, 4) end.',{'a':B%('A','procedure q(n, m: integer);','procedure q(x, y: integer); begin write(x - y) end;')},'-1'),
 ('no body','program p;\nuses a;\nbegin end.',{'a':B%('A','procedure q;','')},(73,2,'a.pas',1)),
 ('no interface','program p;\nuses a;\nbegin end.',{'a':'unit a; var x: integer; begin end.'},(211,2,'a.pas',1)),
 ('a mistake in it','program p;\nuses a;\nbegin end.',{'a':B%('A','','\n\nvar x: intger;')},(36,2,'a.pas',3)),
 ('a mistake two deep','program p;\n\n\nuses a;\nbegin end.',{'a':B%('A','','uses b;'),'b':B%('B','\n\nvar x: intger;','')},(36,4,'b.pas',3)),
 ('a mistake behind it','program p;\nuses a;\nvar x: intger;\nbegin end.',{'a':B%('A','\n\n\n\n','\n\n')},(36,3,'',0)),
 ('two on a line, and one more line','program p; uses a, b; var x: integer;\n begin x := va + vb;\n write(x) + end.',{'a':B%('A','var va: integer = 3;\n','\n\n'),'b':B%('B','var vb: integer = 4;\n','\n\n')},(1,3,'',0)),
 ('it fails while it runs','program p; uses a;\nbegin\n  q(0)\nend.',{'a':B%('A','procedure q(n: integer);','\nprocedure q;\nbegin\n  write(5 div n)\nend;')},'run 2 1 a.pas 4'),
 ('twice in a list','program p; uses a, a;\nbegin write(x) end.',{'a':B%('A','var x: integer = 8;','')},'8'),
 ('the newer of two names','program p; uses a, b;\nbegin write(x, a.x, b.x) end.',{'a':B%('A','var x: integer = 1;',''),'b':B%('B','var x: integer = 2;','')},'212'),
 ('our own name first, the unit by name','program p; uses a;\nvar x: char = \'c\';\nprocedure q; var x: integer; begin x := 7; write(x, a.x) end;\nbegin q; write(x, A . x) end.',{'a':B%('A','var x: integer = 1;','')},(41,4,'',0)),
 ('a built-in one again','program p; uses a;\nbegin write(sqr(3), odd(4)) end.',{'a':B%('A','function sqr(n: integer): integer;','function sqr(n: integer): integer; begin sqr := 100 + n end;')},'103FALSE'),
 ('a record named as a unit','program p; uses a;\nvar r: record a: record x: char end end;\nbegin r.a.x := \'k\'; write(r.a.x, a.x); with r do write(a.x) end.',{'a':B%('A','var x: integer = 1;','')},'k1k'),
 ('types that a unit made','program p; uses a;\nvar l: a.list; e: ent;\nbegin new(l); l^.next := nil; l^.v := two; e := one; write(ord(l^.v), ord(e), size(l)) end.',{'a':B%('A','type ent = (one, two); list = ^node; node = record v: ent; next: list end;\nfunction size(l: list): integer;','type mine = array [1..3] of ent; function size; begin if l = nil then size := 0 else size := 1 + size(l^.next) end;')},'101'),
 ('words of units as names','program p;\nvar unit_, unit, interface, uses: integer;\nbegin unit := 1; interface := 2; uses := 3; write(unit, interface, uses) end.',{},'123'),
 ('exit in the part that begins','program p; uses a;\nbegin write(x) end.',{'a':'unit a; interface var x: integer; implementation begin x := 1; if x = 1 then exit; x := 2 end.'},'1'),
 ('options stay its own','program p; uses a;\nvar b: array [1..2] of integer; i: integer;\nbegin i := 3; b[i] := 1 end.',{'a':'{$R-} '+B%('A','','')},'run 144 3 '),
 ('dots three deep','program p; uses x.y.z;\nbegin write(x.y.z.v, v) end.',{'x/y/z':B%('X.Y.Z','var v: integer = 6;','')},'66'),
 ('one name is the beginning of another','program p; uses x, x.y;\nbegin write(x.a, x.y.a) end.',{'x':B%('X','var a: integer = 1;',''),'x/y':B%('X.Y','var a: integer = 2;','')},'12'),
 ('a unit alone','unit a;\ninterface\nimplementation\nbegin write(5) end.',{},'5'),
 ('an included file in a unit','program p; uses a;\nbegin write(x) end.',{'a':'unit a; interface\n{$I more}\nimplementation end.','more':'var x: integer = 9;'},'9'),
 ('seven deep','program p; uses u1;\nbegin write(v) end.',{f'u{i}':B%(f'u{i}',f'var v: integer = {i};' if i==1 else '',f'uses u{i+1};' if i<7 else 'procedure q; begin '+'if true then begin '*3+'write(abs(abs((((1))))))'+' end'*3+' end;') for i in range(1,8)},'1'),
 ('eight deep','program p;\nuses u1;\nbegin write(v) end.',{f'u{i}':B%(f'u{i}','',f'uses u{i+1};' if i<8 else '') for i in range(1,9)},(99,2,'u7.pas',1)),
 ('constants of all kinds','program p; uses a;\nconst again = hello; more = 2.5;\nvar s: string = hello; t: a.pair = (x: 3; y: one);\nbegin s := s + hello + bang; write(s, again, half:0:2, more * half:0:3, w, ord(two), sq[2], long(2), \' \', t.x, t.y = one);\n with t do x := x + small; write(t.x, lim, ord(yes)) end.',
  {'a':"unit a; interface\nconst hello = 'Hello'; half = 0.5; bang = '!'; w = 40000; yes = true; small = -7; lim = maxint;\ntype count = (one, two); pair = record x: integer; y: count end;\nconst sq: array [1..3] of integer = (1, 4, 9);\nfunction long(n: integer): string;\nimplementation\nfunction long(n: integer): string; begin long := copy(hello, n, 9) end; end."},'HelloHello!Hello0.501.2504000014ello 3TRUE-432767'+'1'),
 ('large numbers','program p; uses a;\nvar x: longint = far_;\nbegin write(far_, deep, x + deep, most); write(half(3), q + 1) end.',{'a':'unit a; interface const far_ = 123456789; deep = -70000; most = 4000000000; q: Q8.8 = 1.25; function half(x: Q12.12): Q12.12; implementation function half; begin half := x / 2 end; end.'},'123456789-7000012338678940000000001.52.25'),
 ('calls in calls','program p; uses a, b;\nvar n: integer;\nbegin n := 5; put(add(add(1, 2), add(n, add(3, 4)))); swap_(n, m); put(add(n, m)); put(m) end.',
  {'a':'unit a; interface var m: integer = 9; function add(x, y: integer): integer; procedure swap_(var x, y: integer); implementation\nfunction add; begin add := x + y end; procedure swap_; var t: integer; begin t := x; x := y; y := t end; end.',
   'b':"unit b; interface procedure put(n: integer); implementation procedure put(n: integer); begin write(n, ' ') end; end."},'15 14 5 '),
 ('our name for one of theirs','program p; uses a;\nvar x, max, z: integer;\nfunction min(a, max: integer): integer; begin min := a - max end;\nbegin x := 1; max := 2; z := 3; write(x, max, z, min(9, 1), a.max(4)) end.',{'a':'unit a; interface function max(n: integer): integer; function min: integer; implementation function max; begin max := n * 2 end; function min; begin min := 0 end; end.'},'12388'),
 ('eight hundred names','program p; uses '+', '.join(f'u{i}' for i in range(8))+';\nbegin write(c0_0 + c3_50 + c7_89, f7_9(c1_1, 2)) end.',{f'u{i}':f'unit u{i}; interface\nconst\n'+'\n'.join(f'  c{i}_{k} = {i*100+k};' for k in range(90))+''.join(f'\nfunction f{i}_{k}(a, b: integer): integer;' for k in range(10))+'\nimplementation'+''.join(f'\nfunction f{i}_{k}; begin f{i}_{k} := a * b end;' for k in range(10))+'\nend.' for i in range(8)},'1139202'),
 ('many','program p; uses '+', '.join(f'u{i}' for i in range(20))+';\nbegin write(v0, v19) end.',{f'u{i}':B%(f'u{i}',f'var v{i}: integer = {i};','') for i in range(20)},'019'),
 ('methods of records in a unit','program p; uses a;\nvar v: vec; i: integer;\nbegin v.start(3, 4); v.add(v); v.show; with v do begin add(v); write(size) end; v.tell(\'x\') end.',
  {'a':"unit a; interface type vec = record x, y: integer; procedure start(a, b: integer); procedure add(const o: vec); procedure show; function size: longint; procedure tell(const s: string) end;\nimplementation\ntype own = record n: integer; procedure up; end;\nvar o: own;\nprocedure own.up; begin inc(n) end;\nprocedure vec.start; begin x := a; y := b end;\nprocedure vec.add(const o: vec); begin x += o.x; y += o.y end;\nprocedure vec.show; begin o.up; write('{x},{y},{o.n} ') end;\nfunction vec.size: longint; begin size := longint(x) * x * 100 + y end;\nprocedure vec.tell; begin show; write(s, size) end;\nend."},'6,8,1 1441612,16,2 x14416'),
 ('procedures of units as values','program p; uses a;\nfunction less(n: integer): integer; begin less := n - 1 end;\nvar f: change; t: array[1..3] of change = (twice, less, square);\nbegin f := twice; for var i := 1 to 3 do begin write(apply(t[i], 5), \' \'); f := t[i] end; write(f(3)); write(apply(chosen(1), 4), known = nil); known := less; ask end.',
  {'a':"unit a; interface type change = function(n: integer): integer; var known: change;\nfunction twice(n: integer): integer; function square(n: integer): integer; function apply(f: change; n: integer): integer; function chosen(n: integer): change; procedure ask;\nimplementation\nfunction hidden_(n: integer): integer; begin hidden_ := n + 100 end;\nfunction twice; begin twice := n * 2 end; function square; begin square := n * n end;\nfunction apply; begin apply := f(f(n)) end;\nfunction chosen; begin if n = 0 then chosen := twice else chosen := hidden_ end;\nprocedure ask; begin write('{known(10)}') end;\nend."},'20 3 625 9204TRUE9'),
 ('a method without a body in a unit','program p;\nuses a;\nbegin end.',{'a':B%('A','type t = record x: integer; procedure q end;','')},(73,2,'a.pas',1)),
 ('it calls nothing','program p; uses a;\nbegin\n  go\nend.',{'a':B%('A','procedure go;','\nprocedure go;\nvar p: procedure;\nbegin\n  p := nil;\n  p()\nend;')},'run 147 1 a.pas 6'),
 ('classes',SHAPE_USER.replace("fail('end')","i := 0"),{'shapes':SHAPES},'[25 13 17][-10 21 23]nothing21[16960 13 17]2~9~131'),
 ('private there',SHAPE_USER.replace("fail('end')","fail(3)"),{'shapes':SHAPES},(44,13,'',0)),
 ('operators in a unit','program p; uses a;\ntype t = record a, b: vec end; var v: vec; w: t;\noperator * (p, q: vec): integer; begin Result := p.x * q.x end;\nbegin v := made(3) + made(4); write(v.x, (v + -made(2)).x, made(5) * v); w.a := v; w.b := w.a + v; write(w.b.x, v = w.a, v = w.b) end.',{'a':'unit a; interface type vec = record x: integer end; operator + (a, b: vec): vec; operator - (a: vec): vec; operator = (a, b: vec): boolean; function made(n: integer): vec;\nimplementation\nfunction made(n: integer): vec; begin Result.x := n end;\noperator + (a, b: vec): vec; begin Result.x := a.x + b.x end; operator - (a: vec): vec; begin Result.x := -a.x end;\noperator = (a, b: vec): boolean; begin Result := a.x = b.x end; end.'},'753514TRUEFALSE'),
 ('two of one sign','program p; uses a;\nvar v: vec; r: row; begin v.x := 5; r[1] := v; r[2] := v + v; r := r + v; write(r[1].x, r[2].x) end.',{'a':'unit a; interface type vec = record x: integer end; row = array[1..2] of vec; operator + (a, b: vec): vec; operator + (a: row; b: vec): row;\nimplementation\noperator + (a, b: vec): vec; begin Result.x := a.x + b.x end;\noperator + (a: row; b: vec): row; begin Result[1] := a[1] + b; Result[2] := a[2] + b end; end.'},'1015'),
 ('two of one sign, the bodies the other way round','program p; uses a;\nbegin end.',{'a':'unit a; interface type vec = record x: integer end; row = array[1..2] of vec; operator + (a, b: vec): vec; operator + (a: row; b: vec): row;\nimplementation\noperator + (a: row; b: vec): row; begin end;\noperator + (a, b: vec): vec; begin end; end.'},(207,1,'a.pas',3)),
]
def main():
    old=pas.FILES; bad=0
    from test_k2 import K2
    k=K2(); low=255
    for what,src,units,want in CASES:
        d=tempfile.mkdtemp(); pas.L.pascal_files(d.encode())
        for n,t in units.items(): p=f'{d}/{n}'+('' if n=='more' else '.pas'); os.makedirs(os.path.dirname(p),exist_ok=True); open(p,'w').write(t)
        out,r=pas.run(src); name=lambda: pas.in_file() if r.mistake_in else ''
        got=(r.error,r.mistake_line,name(),r.mistake_in) if r.error else f'run {r.run_error} {r.run_line} {name()}'+(f' {r.mistake_in}' if r.mistake_in else '') if r.run_error>0 else out
        if got!=want: bad+=1; print(f'{what}: wanted {want!r}, got {got!r}')
        if k:
            k.folder=d; a=k.compile(src); low=min(low,k.m.low); err,line,col,found,main_,end,data,code,inside=a
            if (err,line,inside,k.name if err and inside else '')!=(r.error,r.mistake_line if r.error else line,r.mistake_in if r.error else inside,name() if r.error else '') or not err and code!=bytes(pas.memory(0x2000,r.size)): bad+=1; print(f'{what}: on the K2 {a[:7]} {inside} {k.name}')
        shutil.rmtree(d)
    pas.L.pascal_files(old.encode()); print(f'units: {len(CASES)} cases, {bad} wrong; on the K2 the stack came down to ${low:02X}'); return bad>0
if __name__=='__main__': sys.exit(main())
