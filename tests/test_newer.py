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
