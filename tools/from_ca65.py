"""The FAT32 library of Frank van den Hoef and Michael Steil, from the language of ca65 into that of our assembler:   python tools/from_ca65.py OUT.s [CA65_FOLDER]

pascalos/third_party/fat32/ has it unchanged.  CHANGES says what is different for the K2, and why.  Then macros, structures and conditions are written out, for our
assembler knows none.  With CA65_FOLDER (where ca65 and ld65 are) the same source is assembled by ca65 too, and both must be the same, byte for byte."""
import os,re,subprocess,sys,tempfile
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); SRC=R+'/pascalos/third_party/fat32/'; sys.path.insert(0,R+'/tools')
FILES=['fat32_ours.s','fat32.s','match.s','sdcard.s','text_input.s']; AT=0x8000; ZP=dict(fat32_ptr=0x88,fat32_ptr2=0x8A,fat32_bufptr=0x8C,fat32_lfn_bufptr=0x8E,krn_ptr1=0x90)
def between(s,a,b):
    i=s.index(a); return s[i:s.index(b,i)]
def CHANGES(f,s):
    def out(a,b,new=''):
        nonlocal s
        x=between(s,a,b); assert s.count(x)==1,(f,a); s=s.replace(x,new)
    def put(a,b):
        nonlocal s
        assert s.count(a)==1,(f,a,s.count(a)); s=s.replace(a,b)
    if f=='regs.inc':
        put('.include "io.inc"\n','')                                                   # the Commander X16's registers
        put('= VERA_SPI_CTRL','= $DD00'); put('= VERA_SPI_DATA','= $DD01')              # the K2's: the bits are the same
        put('FAT32_CONTEXTS = 4','FAT32_CONTEXTS = 8')                                  # so many files open at a time as fit into what the library has room for
    if f=='fat32.s':
        # Reading and writing with the 65816's block moves: they want its own mode, and the kernel stays in that of the 65C02
        out('.pushcpu','.popcpu'); put('.popcpu\n',''); out('\t; populate MVN trampoline','\tsec\n\trts\n'); out('; self mod trampoline','_fat32_bss_end:')
        for n in('fat32_read_long','fat32_write_long'): put(f'.export {n}\n','')
        # Reading into, and writing from, the banks of memory that an X16 has at $A000: the K2 has none
        out('\t; If destination may fall into banked RAM area,','@5b:\n'); put('@5b:\n',''); out('\tlda fat32_ptr + 1\n\tcmp #$9f            ; $9Fxx can overflow into $Axxx\n\tbcc @3a','@3a:\n')
        out('; restores ram_bank prior to each write','x16_stream_copy:'); out('@banked_save:',';-----------------------------------------------------------------------------\n; fat32_get_free_space')
        put('.import fat32_size\n','.import fat32_size\n.importzp krn_ptr1\n')            # named before it is used first, or ca65 takes it for a long address
        put('.export sync_sector_buffer\n','.export sync_sector_buffer, load_sector_buffer, cur_context, contexts, context_idx\n')     # for `take` in fat32_ours.s
    if f=='match.s': out('\t; characters that are allowed in VFAT filenames','\t; codes where ISO-8859-1 ==')         # a comma in a name is all right here
    return s
class Translate:
    def __init__(s): s.macros={}; s.const={}; s.size={}; s.seg='CODE'; s.out={'API':[],'CODE':[],'BSS':[]}; s.anon=0; s.local=0; s.names=[]
    def value(s,e):
        """a number, or None when it is not known now: a place"""
        e=e.strip()
        while e[:1]=='(' and e[-1:]==')':                                                # (x): but not (a)+(b)
            d=0
            for i,c in enumerate(e):
                d+=(c=='(')-(c==')')
                if not d: break
            if i!=len(e)-1: break
            e=e[1:-1].strip()
        e=re.sub(r"'(.)'",lambda m:str(ord(m[1])),e)
        for a,b in((r'\.hibyte\(\.hiword\((.*)\)\)',lambda v:v>>24&255),(r'\.sizeof\((\w+)\)',None)):
            m=re.fullmatch(a,e)
            if m: 
                if b is None: return s.size[m[1]]
                v=s.value(m[1]); return None if v is None else b(v)
        if e[:1] in'<>^' and len(e)>1: v=s.value(e[1:]); return None if v is None else v>>{'<':0,'>':8,'^':16}[e[0]]&255
        e=re.sub(r'\.sizeof\((\w+)\)',lambda m:str(s.size[m[1]]),e); e=re.sub(r'\$([0-9A-Fa-f]+)',lambda m:str(int(m[1],16)),e); e=re.sub(r'(?<!\w)%([01]+)',lambda m:str(int(m[1],2)),e); ok=[1]
        def n(m):
            k=m[0].replace('::','_')
            if k in s.const: return str(s.const[k])
            ok[0]=0; return '0'
        e=re.sub(r'[A-Za-z_@][\w@]*(::\w+)?',n,e)
        if not ok[0] or not e.strip(): return None
        try: return int(eval(e.replace('/','//'),{'__builtins__':{}}))
        except Exception: return None
    def true(s,c):
        c=c.strip()
        if '&&' in c and not c.startswith('!('): return all(s.true(x) for x in c.split('&&'))
        if c.startswith('!(') and c[-1]==')': return not s.true(c[2:-1])
        m=re.fullmatch(r'\.const\((.*)\)',c)
        if m: return s.value(m[1]) is not None
        m=re.fullmatch(r'(.+?)\s*(=|>|<|<>)\s*(\w+)',c)
        if c.startswith('.ASIZE'): return c.split('=')[1].strip()=='8'
        if not m: raise SystemExit('condition? '+c)
        v=s.value(m[1]); k=s.value(m[3]); assert v is not None,c
        return {'=':v==k,'>':v>k,'<':v<k,'<>':v!=k}[m[2]]
    def file(s,text): s.lines(text.split('\n'))
    def lines(s,L):
        i=0; skip=[]                                                                    # of each .if: is it read?
        while i<len(L):
            raw=L[i]; i+=1; l=re.sub(r'(?<!\w)::(?=[A-Za-z])','',re.sub(r"('.')|;.*",lambda m:m[1] or '',raw)).strip()
            if not l:
                if raw.strip().startswith(';') and s.seg!='MACRO' and all(skip): s.emit(raw.strip())
                continue
            m=re.match(r'\.macro\s+(\w+)\s*(.*)',l)
            if m:
                j=i
                while L[j].strip()!='.endmacro': j+=1
                s.macros[m[1]]=([x.strip() for x in m[2].split(',') if x.strip()],L[i:j]); i=j+1; continue
            if l.startswith('.if '): skip.append(all(skip) and s.true(l[4:])); continue
            if l=='.else': skip[-1]=all(skip[:-1]) and not skip[-1]; continue
            if l=='.endif': skip.pop(); continue
            if not all(skip): continue
            m=re.match(r'\.struct\s+(\w+)',l)
            if m:
                at=0
                while True:
                    k=re.sub(r';.*','',L[i]).split(); i+=1
                    if not k: continue
                    if k[0]=='.endstruct': break
                    s.const[f'{m[1]}_{k[0]}']=at; s.emit_const(f'{m[1]}_{k[0]}',at); at+={'.byte':1,'.word':2,'.dword':4,'.res':int(k[2]) if len(k)>2 else 0}[k[1]]
                s.size[m[1]]=at; continue
            s.one(l)
    def emit(s,l):
        l=l if l[:1]==';' else re.sub(r'@(?=\d)','@l',l)                                  # our assembler wants a letter there
        s.out[s.seg if s.seg in s.out else 'CODE'].append(l)
    def emit_const(s,n,v): s.names.append(f'{n} = {v}')
    def one(s,l):
        m=re.match(r'(@?\w*):(?!:)\s*(.*)',l)
        if m and not l.startswith('.'):
            if m[1]: s.emit(m[1]+':')
            else: s.anon+=1; s.emit(f'@anon{s.anon}:')
            l=m[2]
            if not l: return
        op,_,arg=l.partition(' ') if not '\t' in l.split(' ')[0] else l.partition('\t'); op=op.strip(); arg=arg.strip()
        m=re.match(r'(\w+)\s*=\s*(.+)',l)
        if m:
            v=s.value(m[2])
            if v is None: s.emit(f'{m[1]} = {m[2]}')
            else: s.const[m[1]]=v; s.emit_const(m[1],v)
            return
        o=op.lower()
        if o in('.include',): s.include(arg.strip('"')); return
        if o in('.import','.export','.global','.importzp','.macpack','.assert','.error','.local'): return
        if o=='.code': s.seg='CODE'; return
        if o=='.bss': s.seg='BSS'; return
        if o=='.segment': s.seg=arg.strip('"'); return
        if o=='.tag': s.emit(f'        .res {s.size[arg]}'); return
        if o=='.res': s.emit(f'        .res {s.value(arg)}'); return
        if o=='.dword': s.emit('        .byte 0,0,0,0'); assert s.value(arg)==0; return
        if o in('.byte','.word'): s.emit(f'        {o} {s.fix(arg)}'); return
        if op in s.macros:
            names,body=s.macros[op]; d=0; a=['']
            for c in arg:
                d+=(c=='(')-(c==')')
                if c==',' and not d: a.append('')
                else: a[-1]+=c
            a=[x.strip() for x in a]; b='\n'.join(body); s.local+=1
            for x in re.findall(r'\.local\s+(.*)',b):
                for y in x.split(','): y=y.strip(); b=re.sub(re.escape(y)+r'(?!\w)',f'@in{s.local}_{y.strip("@")}',b)
            for n,x in zip(names,a): b=re.sub(r'(?<![\w@.])'+n+r'(?!\w)',lambda m:x,b)
            s.lines(b.split('\n')); return
        if re.fullmatch('j(eq|ne|mi|pl|cs|cc|vs|vc)',o):                                # ca65's long branches: round a jump
            s.local+=1; o2={'eq':'ne','ne':'eq','mi':'pl','pl':'mi','cs':'cc','cc':'cs','vs':'vc','vc':'vs'}[o[1:]]; s.emit(f'        b{o2} @in{s.local}'); s.emit(f'        jmp {s.fix(arg)}'); s.emit(f'@in{s.local}:'); return
        s.emit(f'        {o} {s.fix(arg)}'.rstrip())
    def fix(s,a):
        a=re.sub(r'(?<![\w)]):(\++|-+)$',lambda m:f'@anon{s.anon+len(m[1])}' if m[1][0]=='+' else f'@anon{s.anon+1-len(m[1])}',a)
        if a[:1]=='#':
            v=s.value(a[1:])
            if v is not None: return a if re.fullmatch(r"#(\$\w+|\d+|'.'|\w+)",a) else f'#{v}'
            return re.sub(r'#([<>])\((.*)\)$',r'#\1\2',a)
        return re.sub(r'(\w)::(\w)',r'\1_\2',a)
def source(f):
    p=R+'/pascalos/devices/'+f if 'ours' in f else SRC+f; return CHANGES(f,open(p,encoding='utf8').read())
def translated():
    t=Translate(); seen=set()
    def include(n):
        if n not in seen: seen.add(n); k=t.seg; t.file(source(n)); t.seg=k
    t.include=include
    for f in FILES: t.seg='CODE'; t.emit(f';;;; {f}'); t.file(source(f))
    return t
def main(out,ca65=None):
    t=translated(); head='''; fat32.s: made by tools/from_ca65.py out of pascalos/third_party/fat32/, which is
;
'''+''.join('; '+l+'\n' if l else ';\n' for l in re.sub(r'\*\*|__','',between(open(SRC+'README.md').read()+'\x00','## License','\x00')).split('\n')[2:] if l is not None).rstrip('; \n')+'''
;
; Changed for the K2: see CHANGES in the tool.
'''
    body=head+f'\n        .org ${AT:04X}\n'+''.join(f'{n} = {v}\n' for n,v in ZP.items())+'\n'.join(t.names+t.out['API']+t.out['CODE']+t.out['BSS'])+'\n'
    open(out,'w',encoding='utf8').write(body)
    from asm65 import Asm
    a=Asm(); ours=bytes(a.run([out])); print(f'{out}: {len(ours)} bytes, of them variables {a.pc-a.sym["fat32_size"] if "fat32_size" in a.sym else 0}')
    if ca65:
        d=tempfile.mkdtemp()
        for f in FILES+['lib.inc','regs.inc','sdcard.inc','text_input.inc']: open(d+'/'+f,'w',encoding='utf8').write(source(f))
        open(d+'/c.cfg','w').write('MEMORY { ZP: start=0, size=$100; M: start=$%X, size=$4000, file=%%O, fill=yes, fillval=0; }\nSEGMENTS { API: load=M, type=ro; CODE: load=M, type=ro; BSS: load=M, type=rw, define=yes; }\nSYMBOLS { %s }\n'%(AT,' '.join(f'{n}: type=export, value=${v:X}, addrsize=zeropage;' for n,v in ZP.items())))
        for f in FILES: subprocess.run([ca65+'/ca65','--cpu','65C02','-o',f'{d}/{f}.o',f'{d}/{f}'],check=True,cwd=d)
        r=subprocess.run([ca65+'/ld65','-C',d+'/c.cfg','-o',d+'/x.bin']+[f'{d}/{f}.o' for f in FILES],capture_output=True,text=True); 
        if r.returncode: sys.exit(r.stderr)
        want=open(d+'/x.bin','rb').read()[:len(ours)]; same=want==ours; print('ca65 makes',('the same, byte for byte' if same else 'something else, from %04X on'%(AT+next(i for i in range(len(ours)) if want[i:i+1]!=ours[i:i+1]))))
        return not same
if __name__=='__main__': sys.exit(main(*sys.argv[1:]))
