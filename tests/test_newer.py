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
