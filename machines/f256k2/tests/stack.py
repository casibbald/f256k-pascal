"""How deep does the K2's own compiler get on the 65C02's stack, just before it says that things stand in one another too deeply?   python machines/f256k2/tests/stack.py"""
from test_k2 import K2,R
import re
def main():
    k=K2(); worst=256; most=0; m=open(R+'/build/compiler.map').read(); stack=[int(x,16) for x in re.search(r'(\w+) - (\w+) : STACK',m).groups()]; bss=int(re.search(r'- (\w+) : BSS',m)[1],16)
    def deep(name,make):
        nonlocal worst,most
        last=None
        for n in range(1,60):
            r=k.compile(make(n)); low=k.m.low; a=40*8192-0x2000; b=bytes(k.m.far[a+bss:a+stack[1]]).replace(b'\xEE',b'\0').lstrip(b'\0'); most=max(most,len(b))
            if low<worst: worst=low
            if r[0]: break
            last=(n,low)
        print(f'{name}: {last[0]} deep, the stack down to ${last[1]:02X}; then mistake {r[0]}')
    b='program x; var i: integer; a: array [0..200] of integer; begin '
    deep('brackets',lambda n:b+'i := '+'('*n+'i'+')'*n+' end.')
    deep('abs',lambda n:b+'i := '+'abs('*n+'i'+')'*n+' end.')
    deep('1 + abs',lambda n:b+'i := '+'1 + abs('*n+'i'+')'*n+' end.')
    deep('indexes',lambda n:b+'i := '+'a['*n+'i'+']'*n+' end.')
    deep('if begin',lambda n:b+'if i = 1 then begin\n'*n+'end\n'*n+' end.')
    deep('begin and abs',lambda n:b+'begin\n'*n+'i := '+'abs('*n+'i'+')'*n+'\nend'*n+' end.')
    deep('while and write',lambda n:b+'while i = 1 do begin\n'*n+'writeln('+'abs('*n+'i'+')'*n+')'+'\nend'*n+' end.')
    deep('procedures',lambda n:'program x;\n'+''.join(f'procedure p{i};\nvar i: integer;\n' for i in range(n))+'begin i := abs(abs(abs(1))) end;\n'+'begin end;\n'*(n-1)+'begin end.')
    d='program x;\ntype f = function(const s: string; n: integer): integer; r = record g: f; function m(const s: string; n: integer): integer; end;\nfunction h(const s: string; n: integer): integer; begin h := n end;\nfunction r.m(const s: string; n: integer): integer; begin m := n end;\nvar i: integer; v: r; begin '
    deep('through a variable',lambda n:d+'i := '+"v.g('a',\n"*n+'i'+')'*n+' end.')
    deep('methods',lambda n:d+'i := '+"v.m('a',\n"*n+'i'+')'*n+' end.')
    deep('values in a text',lambda n:d+'begin\n'*n+"i := v.m('{abs(abs(i)):4}{abs(abs(abs(i)))}', 1)"+'\nend'*n+' end.')
    e='var a, b: ansistring; i: integer; c: char; function f(x: ansistring; y: char): ansistring; begin f := x end; begin\n'
    deep('copies',lambda n:e+'a := '+'copy(b + '*n+'a'+', 1, 2)'*n+' end.')
    deep('functions of texts',lambda n:e+'a := '+'b + f(\'x\' + '*n+'a'+',\nc)'*n+' end.')
    deep('letters of texts',lambda n:e+'i := '+'ord(a['*n+'i'+'])\n'*n+' end.')
    deep('places in texts',lambda n:e+'begin\n'*n+'i := '+'pos(a, copy(a, '*n+'i'+', 2))\n'*n+' end'*n+' end.')
    print('its other stack: at most',most,'of',stack[1]-stack[0],'bytes')
    assert worst>=0x10 and most<stack[1]-stack[0]-200,'too deep'
if __name__=='__main__': main()
