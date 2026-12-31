"""What Turbo Pascal 3 does not know, in small pieces, right and wrong ones: what do they write, or which mistake is found in which line?  And does the compiler as the K2 has it
make the same of them?   python tests/test_newer.py"""
import os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import pas
P='procedure p(const s: string; const r: rec; const n: integer; a: array of integer; var v: array of integer);\nbegin\n%s\nend;\n'
def body(s,main='',vars_=''): return 'type rec = record x: integer; q: ^rec end;\nvar g: string[20]; w: rec; k: integer; b: array[1..3] of integer; %s\n'%vars_+P%s+'begin '+main+' end.'
CASES=[
 # {$IFDEF}
 ('{$IFDEF F256}write(1);{$ELSE}write(2);{$ENDIF}write(3)','13'),('{$ifndef f256}write(1);{$else}write(2);{$endif}','2'),
 ('{$DEFINE a_1}{$IFDEF A_1}write(1);{$IFDEF b}write(2){$ELSE}{$IFDEF a_}x{$ENDIF}write(4){$ENDIF}{$ELSE}write(5);{$IFDEF F256}write(6){$ELSE}write(7){$ENDIF}{$ENDIF}','14'),
 ('{$DEFINE a}{$UNDEF A}{$IFDEF a}rubbish \' { }{$IFNDEF q}\n more {$ELSE} \n{$ENDIF}\n(*$ELSE*)write(8);(*$ENDIF*) {$DEFINE a}{$ifdef a}write(9){$endif}','89'),
 ('write(1);{$IFDEF x}\nwrite(2);\n{$ENDIF}\nwrite(3)','13'),
 ('begin write(1);\n{$IFDEF x}\nwrite(2)',(91,None)),('write(1);\n{$ENDIF}',(212,2)),('write(1);\n{$ELSE}',(212,2)),
 ('{$MODE DELPHI}{$H+}{$APPTYPE CONSOLE}write(1)','1'),('{$R-,I-}write(2)','2'),
 ('type rec = record x: integer; q: ^rec end; var w: rec; begin new(w.q); w.q^.x := 9; new(w.q^.q); w.q^.q^.x := 4; write(w.q^.x, w.q^.q^.x) end.','94'),
 # const parameters
 (body("s := 'a'"),(213,5)),(body("s[1] := 'a'"),(213,5)),(body('r.x := 1'),(213,5)),(body('n := 1'),(213,5)),(body('inc(n)'),(213,5)),(body('a[0] := 1'),(213,5)),(body('read(n)'),(213,5)),
 (body('with r do x := 1'),(213,5)),(body('delete(s, 1, 1)'),(213,5)),(body('for n := 1 to 2 do'),(213,5)),(body('p(s, r, n, a, a)'),(213,5)),(body('v := v'),(62,5)),(body('a[1] += 2'),(213,5)),
 (body('p(s, r, n, a, k)'),(44,5)),(body("v[0] := r.x; v[1] := n + length(s); r.q^.x := 9; with r.q^ do x := x + 1","new(w.q); w.x := 5; p('abc', w, 7, b, b); write(b[1], b[2], w.q^.x)"),'51010'),
 (body("write(s, r.x, n, high(a), high(v), low(a), length(v), '/')","g := 'hi'; w.x := 3; p(g, w, 4, b, b); p(g + '!', w, k + 1, b, b); p('c', w, 1, b, b); p(b2, w, 2, b2n, b)","b2: char; b2n: array[5..9] of integer;"),'hi342203/hi!312203/c312203/\0' + '324203/'),
 ('type s8 = string[8]; var a: s8;\nfunction f(const x: string; const y: s8): integer; begin f := length(x) * 10 + length(y) end;\nbegin a := \'four\'; write(f(a, a), f(\'\', a), f(a + a, \'1\' + a), f(copy(a, 1, 1), \'x\')) end.','444 850 11'.replace(' ','').replace('444850','44485')),
 # open arrays
 ('var b: array[1..3] of integer;\nprocedure p(a: array of integer; i: integer); begin write(a[i]) end;\nbegin b[3] := 6; p(b, 2); p(b, 3) end.',('stops',0x90)),
 ('var b: array[1..3] of integer;\nprocedure p(a: array of integer; i: integer); begin write(a[i]) end;\nbegin p(b, -1) end.',('stops',0x90)),
 ('var a: array of integer; begin end.',(8,None)),('procedure p(a: array of integer); begin write(sizeof(a)) end; begin end.',(62,1)),
 ('var c: array[1..4] of char;\nprocedure p(var a: array of char); begin for var i := 0 to high(a) do a[i] := chr(65 + i) end;\nbegin p(c); write(c) end.','ABCD'),
 ("var d: array[1..3] of string[5];\ntype s5 = string[5];\nbegin end.",''),
 ('procedure q(var a: array of integer); forward;\nprocedure p(var a: array of integer; n: integer); begin a[n] := n; if n < high(a) then p(a, n + 1) else q(a) end;\nprocedure q(var a: array of integer); begin write(a[0], a[high(a)]) end;\nvar b: array[0..9] of integer; begin p(b, 0) end.','09'),
 ('type m = array[1..2, 1..3] of integer; r3 = array[1..3] of integer; var x: m; i: integer;\nprocedure p(const a: array of integer); begin write(length(a), a[2]) end;\nbegin for i := 1 to 2 do x[i, 3] := i * 7; p(x[1]); p(x[2]) end.','37314'),
 # whole numbers of four bytes
 ('var a: longint; begin a := 70000; a := a * 3 - 1; write(a, a:8, -a, a div 1000, a mod 1000, a / 2:0:1, a > 65535, a = 209999) end.','209999  209999-209999209999104999.5TRUETRUE'),
 ('var i: integer; begin\ni := 70000 end.',(56,2)),('var i: integer; begin\ni := -32769 end.',(56,2)),('var c: cardinal; begin\nc := -1 end.',(56,2)),('const a = 4294967296;\nbegin end.',(56,1)),('var a: longint; begin\na := 1.5 end.',(44,2)),('var a: longint; begin\nif a in [1] then end.',(31,2)),
 ('var c: cardinal; begin c := 4294967295; write(c, c div 2, c > 1, high(cardinal), low(longint), high(longint)) end.','42949672952147483647TRUE4294967295-21474836482147483647'),
 ('var a: longint; i: integer; begin for a := 99999 to 100001 do write(a); for a := 1 downto -1 do write(a); for a := 1 to 0 do write(9); for a := 1 to 9 do begin if a = 3 then continue; if a = 5 then break; write(a) end end.','9999910000010000110-1124'),
 ('function f(n: longint): longint; begin if n < 2 then f := 1 else f := n * f(n - 1) end; begin write(f(12)) end.','479001600'),
 ('type r = record a: byte; l: longint end; var x: array[1..3] of r; p: ^r; i: integer; begin for i := 1 to 3 do x[i].l := longint(i) * 100000; p := @x[2]; inc(p^.l); with x[3] do l += 5; write(x[1].l, p^.l, x[3].l, sizeof(r)) end.','1000002000013000055'),
 ('var a: longint; r: real; begin r := 123456.5; a := trunc(r); write(a); a := round(r); write(a); write(trunc(1.9), round(-2.5)); r := a; write(r:0:1) end.','12345612345712-3123457.0'.replace('712-3','71-3')),
 ('var r: real; begin r := 70000.0; write(trunc(r)) end.',('stops',0x92)),('var a: longint; begin write(5 div a) end.',('stops',2)),
 ('var a: longint; s: string; i: integer; begin val(\'100001\', a, i); write(a, i); val(\'1x\', a, i); write(i); str(a + 7:4, s); write(s, length(s)) end.','100001010000842'[:7]+'2100008'+'6'),
 ('begin write(%101, $FFFF, $10000, 65536, -65536) end.','5-16553665536-65536'),('begin write(longint($FFFF), cardinal(-1), integer(65537), byte(5)) end.','-1429496729515'),
 ('type big = 1..1000000; var a: big; begin a := 999999; write(a) end.','999999'),
 # one byte with a sign
 ('var s: shortint; a: array[1..2] of shortint; i: integer; begin s := -5; a[2] := s; a[1] := 127; i := a[2]; write(s, a[1], a[2] + a[1], i, s < 0, abs(s), s * s); inc(a[1]); write(a[1]);\ncase s of -9..-5: write(1); 0: write(2) end; for s := -2 to 1 do write(s) end.','-5127122-5TRUE525-1281-2-101'),
 # fixed point
 ('var x, y: Q8.8; begin x := 10.5; y := 2; write(x + y, \' \', x * y, \' \', x / y, \' \', -x, \' \', round(x), trunc(-x), \' \', x:8, x:0:2, x:0:0) end.','12.5 21.0 5.25 -10.5 11-10     10.510.5011'),
 ('var x: Q8.8; i: integer; begin i := 100; x := 1.5; write(round(i * x), i * x, x * 3, x > 1, x = 1.5) end.','150150.04.5TRUETRUE'),
 ('var x: Q12.12; begin x := 2047.25; x := x * 100; write(x); x := 1; x := x / 3; write(x); x := sqrt(2); write(x) end.','204725.00.33331.4143'),
 ('var x: Q8.8; begin\nx := 128 end.',(56,2)),('var x: Q8.8; begin\nx := x div 2 end.',(47,2)),('var x: Q8.8; i: integer; begin\ni := x end.',(44,2)),('var x: Q8.8; begin\ninc(x) end.',(30,2)),
 ('const g: Q8.8 = -9.75; h: Q12.12 = 1000; function half(x: Q8.8): Q8.8; begin half := x * 0.5 end; var z: Q8.8 = 3; begin write(half(g), h, half(5), z); inc(z, 0.25); z *= 2.0; write(z, integer(z), Q8.8(7)) end.','-4.8751000.02.53.06.567.0'),
 # texts with values in them, procedures as values, methods in records
 ("var n: string;\ns: integer;\nbegin n := 'Ann';\ns := 1000;\nn := 'Player: {n}, Score: {s}';\nwriteln(n);\nwriteln('{n}!', length('a{s}b'));\nwriteln('[{s}]':10, '<{n}>') end.", 'Player: Ann, Score: 1000\r\nPlayer: Ann, Score: 1000!6\r\n    [1000]<Player: Ann, Score: 1000>\r\n'),
 ("begin writeln('Set: {{1, 2, 3}}', '{', '}', '{}', 'a}}b', '{ x') end.", 'Set: {1, 2, 3}{}{}a}}b{ x\r\n'),
 ("var a: real;\nq: Q8.8;\nl: longint;\nb: boolean;\nc: char;\nw: word;\nfunction s(i: integer): integer;\nbegin s := i * i end;\nbegin a := 2.5;\nq := 1.25;\nl := 1234567;\nb := true;\nc := 'x';\nw := 60000;\nwriteln('{a:0:2} {q} {l} {b} {c} {w} {s(3) + 1:5} {a > 2}') end.", '2.50 1.25 1234567 TRUE x 60000    10 TRUE\r\n'),
 ("var s: string[5];\nbegin s := 'q';\nif 'a{s}' = 'aq' then write('ok{s:4}' + '{s}{s}') end.", 'ok   qqq'),
 ("const c = 'a{b}';\nbegin end.", (214, 1)),
 ("begin write('{zz}') end.", (41, 1)),
 ("begin write('{1 2}') end.", (214, 1)),
 ("var i: integer;\nbegin case i of '{i}': end end.", (46, 2)),
 ("procedure p(const s: string;\nt: string);\nbegin write(s, t) end;\nvar i: integer;\nbegin i := 7;\np('i={i}', '<{i:3}>');\np('{i}' + '{i}', '') end.", 'i=7<  7>77'),
 ("var f: text;\ni: integer;\ns: string;\nbegin i := 5;\nassign(f, 'x');\nrewrite(f);\nwriteln(f, 'n{i}m{i * 2}');\nwriteln(f, 'n{i}' + 'z');\nclose(f);\nreset(f);\nwhile not eof(f) do begin readln(f, s);\nwriteln('[{s}]') end end.", '[n5m10]\r\n[n5z]\r\n'),
 ("type t = record x, y: integer end;\nvar p: t;\na: array[1..3] of integer;\ne: (r, g);\nbegin p.x := 4;\na[2] := 8;\nwriteln('{p.x},{a[2]},{ord(g)} it''s {p.y}'#33'{a[2]}');\nstr(3, 'x') end.", (41, 8)),
 ("function f(i: integer): string;\nbegin f := '<{i}>' end;\nbegin writeln('{f(1)}{f(2) + f(3)}', 'x{f(4)}y') end.", '<1><2><3>x<4>y\r\n'),
 ("type p = procedure(x: integer);\nvar a, b: p;\nt: array[1..3] of p;\nprocedure q(x: integer);\nbegin write('q', x) end;\nprocedure r(y: integer);\nbegin write('r', y) end;\nbegin a := q;\nb := @r;\na(1);\nb(2);\nb := a;\nb(3);\nt[2] := r;\nt[2](4);\nif a = b then write('=') ;\nif t[1] = nil then write('nil') end.", 'q1r2q3r4=nil'),
 ("type f = function(a, b: integer): integer;\nfunction add(x, y: integer): integer;\nbegin add := x + y end;\nfunction mul(x, y: integer): integer;\nbegin mul := x * y end;\nfunction fold(g: f;\nn: integer): integer;\nvar s: integer;\nbegin s := 1;\nfor var i := 1 to n do s := g(s, i);\nfold := s end;\nbegin write(fold(add, 5), ' ', fold(@mul, 5)) end.", '16 120'),
 ('var p: procedure;\nbegin\np end.', ('stops', 147)),
 ('var p: procedure;\nbegin\np() end.', ('stops', 147)),
 ("type f = function: string;\nr = record x: integer;\ng: f;\nd: function(const s: string;\nvar n: integer;\na: array of integer): real end;\nvar v: r;\nz: array[1..2] of integer;\nfunction h: string;\nbegin h := 'hey' end;\nfunction e(const s: string;\nvar n: integer;\na: array of integer): real;\nbegin n := n + 1;\nwrite(s, a[1]);\ne := n / 2 end;\nbegin v.d := e;\nv.g := h;\nz[2] := 9;\nv.x := 4;\nwrite(v.g, v.g(), v.g + '!');\nwrite(v.d('a' + 'b', v.x, z):0:2) end.", 'heyheyhey!ab92.50'),
 ('type p = procedure(x: integer);\nprocedure a(y: byte);\nbegin end;\nvar v: p;\nbegin\nv := a end.', (216, 6)),
 ('type p = procedure;\nvar v: p;\nprocedure o;\nprocedure i;\nbegin end;\nbegin\nv := i end;\nbegin end.', (215, 7)),
 ("type act = procedure;\nprocedure a;\nbegin write('a') end;\nprocedure b;\nbegin write('b') end;\nconst menu: array[1..2] of act = (a, b);\nvar i: integer;\nk: act = b;\nbegin for i := 1 to 2 do menu[i];\nk;\nk := nil;\nk end.", ('stops', 147)),
 ('type n = ^node;\nact = procedure(x: n);\nnode = record v: integer;\nf: act;\nnext: n end;\nprocedure show(x: n);\nbegin write(x^.v) end;\nvar q: n;\nbegin new(q);\nq^.v := 7;\nq^.f := show;\nq^.f(q);\nwith q^ do f(q) end.', '77'),
 ('type p = procedure(var x: integer);\nprocedure inc2(var x: integer);\nbegin x += 2 end;\nprocedure run(q: p);\nvar n: integer;\nbegin n := 1;\nq(n);\nq(n);\nwrite(n) end;\nvar i: integer;\nbegin run(inc2);\nrun(nil) end.', ('stops', 147)),
 ('procedure p(x: integer);\nbegin end;\nvar a: integer;\nbegin\na := p end.', (41, 5)),
 ('type f = function(x: real): real;\nfunction s(x: real): real;\nbegin s := x * x end;\nfunction area(g: f;\na, b: real): real;\nvar t: real;\ni: integer;\nbegin t := 0;\nfor i := 0 to 99 do t := t + g(a + (b - a) * (i + 0.5) / 100) * (b - a) / 100;\narea := t end;\nbegin write(area(s, 0, 3):0:3) end.', '9.000'),
 ("type p = procedure(a, b, c: integer;\nvar d: integer;\nconst e: string;\nx: real);\nprocedure q(a, b, c: integer;\nvar d: integer;\nconst e: string;\nx: real);\nbegin write(a, b, c, d, e, x:0:1);\nd := 5 end;\nvar v: array[1..4] of ^p;\nk: integer;\ni: integer;\nbegin i := 2;\nnew(v[2]);\nv[i]^ := q;\nk := 4;\nv[i]^(1, 2, 3, k, 'x' + 'y', 6);\nwrite(k) end.", '1234xy6.05'),
 ('type f = function(n: integer): integer;\ng = function(n: integer): f;\nfunction a(n: integer): integer;\nbegin a := n + 1 end;\nfunction b(n: integer): integer;\nbegin b := n * 2 end;\nfunction c(n: integer): f;\nbegin if n = 0 then c := a else c := b end;\nvar h: f;\nm: g;\nbegin h := c(0);\nwrite(h(5));\nh := c(1);\nwrite(h(5));\nm := c;\nh := m(0);\nwrite(h(h(1))) end.', '6103'),
 ("procedure run;\ntype w = procedure(x: integer);\nvar p, q: w;\nbegin p := nil;\nif p <> nil then write('x');\nq := p;\nif q = p then write('same') end;\nbegin run end.", 'same'),
 ('type p = procedure(x: integer);\nr = ^p;\nvar a: p;\nb: pointer;\nc: ^integer;\nbegin b := a;\na := c end.', (44, 7)),
 ('type p = procedure;\nvar a: p;\nbegin write(a) end.', (66, 3)),
 ('type f = function(x: integer): array;\nbegin end.', (36, 1)),
 ('type f = function: boolean;\nfunction y: boolean;\nbegin y := true end;\nvar a: f;\nbegin a := y;\nif a then write(1);\nif a and not a() then write(2);\nwhile a do begin write(3);\nbreak end;\ncase a of true: write(4) end end.', '134'),
 ("type cmp = function(const a, b: string): boolean;\nfunction less(const a, b: string): boolean;\nbegin less := a < b end;\nfunction more(const a, b: string): boolean;\nbegin more := a > b end;\ntype names = array[1..4] of string[8];\nvar n: names = ('pear', 'fig', 'kiwi', 'apple');\nprocedure sort(before: cmp);\nbegin for var i := 1 to 3 do for var j := i + 1 to 4 do if before(n[j], n[i]) then begin var t := n[i];\nn[i] := n[j];\nn[j] := t end;\nfor var s in n do write(s, ' ') end;\nbegin sort(less);\nsort(@more) end.", 'apple fig kiwi pear pear kiwi fig apple '),
 ("type vec = record x, y: integer;\nprocedure add(const b: vec);\nfunction len2: integer;\nprocedure show;\nend;\nprocedure vec.add(const b: vec);\nbegin x := x + b.x;\nself.y += b.y end;\nfunction vec.len2: integer;\nbegin len2 := x * x + y * y end;\nprocedure vec.show;\nbegin write('(', x, ',', y, ')') end;\nvar a, b: vec;\nbegin a.x := 1;\na.y := 2;\nb.x := 2;\nb.y := 2;\na.add(b);\na.show;\nwrite(a.len2);\nwith b do begin add(a);\nshow;\nwrite(len2 + 1) end end.", '(3,4)25(5,6)62'),
 ('type p = ^node;\nnode = record v: integer;\nnext: p;\nfunction sum: integer;\nprocedure push(n: integer) ;\nend;\nfunction node.sum: integer;\nbegin if next = nil then sum := v else sum := v + next^.sum end;\nprocedure node.push;\nvar q: p;\nbegin new(q);\nq^.v := n;\nq^.next := next;\nnext := q end;\nvar h: node;\nbegin h.v := 1;\nh.push(2);\nh.push(3);\nwrite(h.sum, h.next^.sum, h.next^.v) end.', '653'),
 ("type t = record name: string[10];\nhp: integer;\nfunction alive: boolean;\nprocedure hit(hp: integer);\nfunction title(const s: string): string;\nend;\nvar a: array[1..3] of t;\ni: integer;\nfunction t.alive: boolean;\nbegin Result := hp > 0 end;\nprocedure t.hit;\nprocedure inner;\nbegin self.hp := self.hp - hp;\nwrite(name) end;\nbegin inner end;\nfunction t.title(const s: string): string;\nbegin title := s + ' ' + name end;\nbegin for i := 1 to 3 do with a[i] do begin name := chr(64 + i);\nhp := i * 10 end;\na[2].hit(25);\nfor i := 1 to 3 do write(a[i].alive, a[i].title('Sir'), length(a[i].title('x')):3);\nwrite('{a[3].title(a[1].name)}!');\na[3].hit(a[3].hp);\nif not a[3].alive and a[1].alive then write('ok') end.", 'BTRUESir A  3FALSESir B  3TRUESir C  3A C!Cok'),
 ('type t = record x: integer;\nprocedure a;\nend;\nbegin end.', (73, 4)),
 ('type t = record x: integer;\nprocedure a;\nend;\nprocedure t.b;\nbegin end;\nbegin end.', (217, 4)),
 ('type t = record x: integer;\nprocedure a;\nend;\nprocedure t.a;\nbegin end;\nvar x: integer;\nv: t;\nbegin\nx := v.a end.', (41, 9)),
 ('type t = record x: integer;\nfunction a: integer;\nend;\nfunction t.a: integer;\nbegin a := x end;\nvar v: t;\nbegin\nv.a := 3 end.', (7, 8)),
 ('type t = record x: integer;\nfunction a: integer;\nend;\nfunction t.a: integer;\nbegin a := x end;\nvar v: t;\nbegin\nread(v.a) end.', (213, 8)),
 ('type t = record x: integer;\nfunction a: integer;\nend;\nfunction t.a: integer;\nbegin a := x end;\nvar v: t;\nbegin\nv.a end.', (7, 8)),
 ('type t = record x: t end;\nbegin end.', (36, 1)),
 ('type s = record r: real;\nq: longint;\nfunction half: real;\nfunction big: longint;\nend;\nfunction s.half: real;\nbegin half := r / 2 end;\nfunction s.big: longint;\nbegin big := q * 2 end;\nvar v: s;\np: ^s;\nbegin v.r := 5;\nv.q := 100000;\np := @v;\nwrite(v.half:0:2, p^.big, v.big + v.big);\np^.q := p^.big;\nwrite(p^.q) end.', '2.50200000400000200000'),
 ("type t = record x: integer;\nf: procedure(n: integer);\nprocedure go;\nend;\nprocedure pr(n: integer);\nbegin write('n', n) end;\nprocedure t.go;\nbegin f(x);\nself.f(x + 1) end;\nvar v: t;\nbegin v.x := 3;\nv.f := pr;\nv.go;\nv.f(9) end.", 'n3n4n9'),
 ("type t = record x, y: integer;\nprocedure a(p, q: integer;\nconst s: string);\nprocedure b;\nfunction c: char;\nend;\nu = record v: t;\nw: array[1..2] of t;\nn: ^t end;\nvar r: u;\ni: integer;\nprocedure t.a(p, q: integer;\nconst s: string);\nvar x: integer;\nbegin x := p * q;\nself.x := x;\ny := length(s) end;\nprocedure t.b;\nbegin a(x, y, 'four');\nwith self do begin x += 1;\nself.y += 1 end;\nwrite(x, ' ', y, c) end;\nfunction t.c: char;\nbegin c := chr(64 + y) end;\nbegin r.v.a(2, 3, 'ab');\nr.v.b;\nfor i := 1 to 2 do r.w[i].a(i, i, 'x');\nr.w[2].b;\nr.n := @r.w[1];\nr.n^.b;\nwith r, w[2] do begin b;\nwrite(c) end end.", '13 5E5 5E2 5E26 5EE'),
 ('procedure outer;\ntype t = record x: integer;\nprocedure go;\nend;\nprocedure t.go;\nbegin x := 5 end;\nvar v: t;\nbegin v.go;\nwrite(v.x) end;\nbegin outer end.', '5'),
 ("type t = record x: integer;\nprocedure go(n: integer);\nend;\nprocedure go(n: integer);\nbegin write('g', n) end;\nprocedure t.go(n: integer);\nbegin x := n;\nif n > 0 then self.go(n - 1);\nif n > 1 then go(n - 2);\nwrite(x) end;\nvar v: t;\nbegin v.go(2);\ngo(1) end.", '0000g1'),
 ('type t = record x: integer;\nprocedure go;\nend;\nprocedure t.go;\nbegin end;\nprocedure t.go;\nbegin end;\nbegin end.', (217, 6)),
 ('type t = record x: integer;\nprocedure go;\ny: integer end;\nbegin end.', (14, 2)),
 ('type t = record x: integer;\nprocedure x;\nend;\nbegin end.', (43, 2)),
 ('type p = procedure;\nt = record x: integer;\nprocedure go;\nend;\nvar a: p;\nv: t;\nprocedure t.go;\nbegin a := go end;\nbegin a := v.go end.', (215, 8)),
 ("type t = record x: integer;\nfunction s: string;\nend;\nfunction t.s: string;\nbegin s := 'x{x}' end;\nprocedure p(const v: t);\nbegin write(v.s, '[{v.s}]') end;\nvar v: t;\nbegin v.x := 4;\np(v);\nif v.s = 'x4' then write(v.s + v.s, length(v.s)) end.", 'x4[x4]x4x42'),
 ('var r: record x: integer;\nprocedure go;\nend;\nbegin end.', (73, 4)),
 ('type t = record x: byte;\nprocedure go;\nend;\nprocedure t.go;\nbegin for x := 1 to 3 do write(x);\nread(x) end;\nvar v: t;\nbegin v.go end.', (30, 5)),
]
def main():
    bad=0; k=None
    if os.path.exists(pas.R+'/build/compiler.pgz'): from test_k2 import K2; k=K2()
    for s,want in CASES:
        if 'end.' not in s and want!=(91,None): s='begin\n'+s+'\nend.'
        out,r=pas.run(s,'',2_000_000); got=(r.error,r.mistake_line) if r.error else ('stops',r.run_error) if r.run_error else out
        if got!=want and not(isinstance(want,tuple) and want[1] is None and want[0]==got[0]): bad+=1; print('---',s,'\n   wanted',want,'got',got)
        if k:
            a=k.compile(s)
            if a[0]!=r.error or not r.error and a[7]!=bytes(pas.memory(0x2000,r.size)): bad+=1; print('--- on the K2 not the same:',s,a[:7])
    print('newer things:',len(CASES),'pieces,',bad,'wrong'); return bad>0
if __name__=='__main__': sys.exit(main())
