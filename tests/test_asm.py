"""asm ... end beside the assembler of the run-time (tools/asm65.py): every instruction in every way, here and as the K2 has it.   python tests/test_asm.py"""
import os,sys,tempfile
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','tools')); sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import asm65,pas
FORM=dict(imp='',acc='a',imm='#$5a',zp='$42',abs='$1234',zpx='$42,x',zpy='$42,y',abx='$1234,x',aby='$1234,y',izx='($42,x)',izy='($42),y',izp='($42)',ind='($1234)',iax='($1234,x)')
def main():
    lines=[f'{n} {FORM[m]}' if m!='rel' else f'{n} @l{i%5}' for i,(n,t) in enumerate(sorted(asm65.OPS.items())) for m in t if n!='brk']; out=[]
    for i,l in enumerate(lines): out+=[f'@l{i//40}:'] if i%40==0 and i//40<5 else []; out.append(l)
    body=[l for l in out if '@l' not in l or l.endswith(':')]; branches=[n for n,t in sorted(asm65.OPS.items()) if 'rel' in t]
    body+=['@back:']+[f'{b} @back' for b in branches]+[f'{b} @on' for b in branches]+['@on:','lda #<@back','ldx #>@on','jmp @on','db 1, <$1234, >@back','dw @back, $fedc']
    theirs='        .org $2000\nmain:\n'+'\n'.join(l if l.endswith(':') else '        '+l.replace('db ','.byte ').replace('dw ','.word ') for l in body)+'\n'
    d=tempfile.mkdtemp(); open(d+'/a.s','w').write(theirs); want=bytes(asm65.Asm().run([d+'/a.s'])); s='begin\nasm\n'+'\n'.join('  '+l for l in body)+'\nend\nend.\n'
    out,r=pas.run(s,'',1000); got=bytes(pas.memory(0x2000,len(want))); bad=r.error or got!=want
    if bad: i=next((i for i in range(len(want)) if got[i:i+1]!=want[i:i+1]),0); print('error',r.error,'line',r.mistake_line,s.split('\n')[r.mistake_line-1],'at',i,want[i-4:i+6].hex(),got[i-4:i+6].hex())
    if os.path.exists(pas.R+'/build/compiler.pgz'):
        from test_k2 import K2
        a=K2().compile(s)
        if a[0] or a[7][:len(want)]!=want: bad=1; print('on the K2 not the same',a[:7])
    print('assembly:',len(body),'lines,',len(want),'bytes,','wrong' if bad else 'right'); return bool(bad)
if __name__=='__main__': sys.exit(main())
