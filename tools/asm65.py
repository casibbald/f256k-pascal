"""A small assembler for the 65C02, for the run-time:   python tools/asm65.py -o OUT.bin -H OUT.h FILES.s

One instruction a line; several with a backslash between.  "name:" is a label, "@name:" one that lasts until the next plain label.
"name = value" gives a value.  Directives: .org  .byte  .word  .res COUNT  .export NAMES.  A branch that does not reach becomes one around a jump.  Numbers: 12 $0c %1100 'c'.  "<" and ">" take the low
and the high byte.  What .export names goes into the header, as #define RT_NAME (without its own "rt_", if it has one)."""
import re,sys
MODES={'imp':1,'acc':1,'imm':2,'zp':2,'zpx':2,'zpy':2,'izx':2,'izy':2,'izp':2,'rel':2,'abs':3,'abx':3,'aby':3,'ind':3,'iax':3,'zpr':3}
def table():
    t={}
    def a(n,**m): t[n]={k.rstrip('_'):v for k,v in m.items()}
    for n,b in dict(ora=0x01,and_=0x21,eor=0x41,adc=0x61,sta=0x81,lda=0xA1,cmp=0xC1,sbc=0xE1).items():
        m=dict(izx=b,zp=b+4,imm=b+8,abs=b+12,izy=b+16,zpx=b+20,aby=b+24,abx=b+28,izp=b+17)
        if n=='sta': del m['imm']
        t[n.rstrip('_')]=m
    for n,b in dict(asl=0x02,rol=0x22,lsr=0x42,ror=0x62).items(): a(n,zp=b+4,acc=b+8,abs=b+12,zpx=b+20,abx=b+28)
    a('dec',zp=0xC6,abs=0xCE,zpx=0xD6,abx=0xDE,acc=0x3A); a('inc',zp=0xE6,abs=0xEE,zpx=0xF6,abx=0xFE,acc=0x1A)
    a('ldx',imm=0xA2,zp=0xA6,abs=0xAE,zpy=0xB6,aby=0xBE); a('ldy',imm=0xA0,zp=0xA4,abs=0xAC,zpx=0xB4,abx=0xBC)
    a('stx',zp=0x86,abs=0x8E,zpy=0x96); a('sty',zp=0x84,abs=0x8C,zpx=0x94); a('stz',zp=0x64,abs=0x9C,zpx=0x74,abx=0x9E)
    a('cpx',imm=0xE0,zp=0xE4,abs=0xEC); a('cpy',imm=0xC0,zp=0xC4,abs=0xCC)
    a('bit',zp=0x24,abs=0x2C,imm=0x89,zpx=0x34,abx=0x3C); a('trb',zp=0x14,abs=0x1C); a('tsb',zp=0x04,abs=0x0C)
    a('jmp',abs=0x4C,ind=0x6C,iax=0x7C); a('jsr',abs=0x20)
    for n,c in dict(bpl=0x10,bmi=0x30,bvc=0x50,bvs=0x70,bcc=0x90,bcs=0xB0,bne=0xD0,beq=0xF0,bra=0x80).items(): a(n,rel=c)
    for n,c in dict(brk=0,clc=0x18,cld=0xD8,cli=0x58,clv=0xB8,dex=0xCA,dey=0x88,inx=0xE8,iny=0xC8,nop=0xEA,pha=0x48,phx=0xDA,phy=0x5A,php=8,pla=0x68,plx=0xFA,ply=0x7A,plp=0x28,
        rti=0x40,rts=0x60,sec=0x38,sed=0xF8,sei=0x78,tax=0xAA,tay=0xA8,tsx=0xBA,txa=0x8A,txs=0x9A,tya=0x98).items(): a(n,imp=c)
    return t
OPS=table()
class Bad(Exception): pass
def pieces(s,c):                        # split at c, but not inside quotes or brackets
    out=['']; q=''; d=0
    for i,x in enumerate(s):
        if q: 
            if x==q and not(q=="'" and s[i-1]=="'" and s[i-2]!="'"): q=''
        elif x in'"\'': q=x
        elif x=='(': d+=1
        elif x==')': d-=1
        if x==c and not q and not d: out.append('')
        else: out[-1]+=x
    return out
class Asm:
    def __init__(s): s.sym={}; s.exports=[]; s.final=False; s.far=set()
    def ev(s,e):
        e=re.sub(r"'(\\?.)'",lambda m:str(ord(m[1])),e.strip()); hi=lo=False
        if e[:1]=='<': lo=True; e=e[1:]
        elif e[:1]=='>': hi=True; e=e[1:]
        e=re.sub(r'\$([0-9a-fA-F]+)',lambda m:str(int(m[1],16)),e); e=re.sub(r'(^|[^\w)])%([01]+)',lambda m:m[1]+str(int(m[2],2)),e); known=[True]
        def name(m):
            n=m[0]; n=s.last+n if n[0]=='@' else n
            if n=='*': return m[0]
            if n not in s.sym:
                if s.final: raise Bad('unknown name '+n)
                known[0]=False; return '4096'
            return str(s.sym[n])
        e=re.sub(r'@?[A-Za-z_]\w*',name,e); e=re.sub(r'(^|[-+(/ ])\*',lambda m:m[1]+str(s.pc),e)
        try: v=int(eval(e.replace('/','//'),{'__builtins__':{}}))
        except Exception: raise Bad('cannot work out '+e)
        return ((v&255) if lo else (v>>8&255) if hi else v),known[0]
    def ins(s,op,arg):
        t=OPS.get(op)
        if re.fullmatch(r'bb[rs][0-7]',op): 
            z,l=arg.split(','); z=s.ev(z)[0]; l=s.ev(l)[0]; s.emit([(0x0F if op[2]=='r' else 0x8F)+16*int(op[3]),z,s.rel(l-s.pc-3)]); return
        if re.fullmatch(r'[rs]mb[0-7]',op): s.emit([(7 if op[0]=='r' else 0x87)+16*int(op[3]),s.ev(arg)[0]]); return
        if not t: raise Bad('no such instruction: '+op)
        if not arg: return s.emit([t['imp'] if 'imp' in t else t['acc']])
        if arg.lower()=='a' and 'acc' in t: return s.emit([t['acc']])
        if arg[0]=='#':
            v=s.ev(arg[1:])[0]
            if s.final and not -128<=v<256: raise Bad('too large: '+arg)
            return s.emit([t['imm'],v&255])
        if 'rel' in t:
            v=s.ev(arg)[0]
            if s.here in s.far: return s.emit(([] if op=='bra' else [t['rel']^0x20,3])+[0x4C,v&255,v>>8&255])
            if s.settled and not -128<=v-s.pc-2<128: s.far.add(s.here); s.changed=True
            return s.emit([t['rel'],v-s.pc-2&255])
        a=arg.replace(' ',''); m=re.fullmatch(r'\((.*),x\)',a,re.I)
        if m: v,k=s.ev(m[1]); return s.emit([t['izx'],v&255]) if 'izx' in t else s.emit([t['iax'],v&255,v>>8&255])
        m=re.fullmatch(r'\((.*)\),y',a,re.I)
        if m: return s.emit([t['izy'],s.zp(m[1])])
        if a[0]=='(' and a[-1]==')' and pieces(a[1:-1],')')[0]==a[1:-1]:
            if 'izp' in t: return s.emit([t['izp'],s.zp(a[1:-1])])
            v=s.ev(a[1:-1])[0]; return s.emit([t['ind'],v&255,v>>8&255])
        x=''; p=pieces(a,',')
        if len(p)==2: a,x=p; x=x.lower()
        v,k=s.ev(a); z='zp'+x; b={'':'abs','x':'abx','y':'aby'}[x]
        if z in t and (k and v<256 or b not in t): return s.emit([t[z],v&255])
        if b not in t: raise Bad(op+' cannot do that')
        s.emit([t[b],v&255,v>>8&255])
    def zp(s,e):
        v=s.ev(e)[0]
        if s.final and v>255: raise Bad('not in the zero page: '+e)
        return v&255
    def rel(s,d):
        if s.final and not -128<=d<128: raise Bad('branch too far: %d'%d)
        return d&255
    def emit(s,b):
        if s.final: s.out+=bytes(b)
        s.pc+=len(b)
    def line(s,l):
        l=pieces(l,';')[0].strip()
        for l in pieces(l,'\\'):
            l=l.strip()
            m=re.match(r'(@?[A-Za-z_]\w*):',l)
            if m:
                n=m[1]
                if n[0]=='@': n=s.last+n
                else: s.last=n
                if s.sym.get(n)!=s.pc: s.changed=True
                if n in s.seen: raise Bad('twice: '+n)
                s.seen.add(n); s.sym[n]=s.pc; l=l[m.end():].strip()
            if not l: continue
            m=re.match(r'([A-Za-z_]\w*)\s*=\s*(.*)',l)
            if m:
                if m[1] in s.seen: raise Bad('twice: '+m[1])
                s.seen.add(m[1]); s.sym[m[1]]=s.ev(m[2])[0]; continue
            op,_,arg=l.partition(' '); op=op.lower(); arg=arg.strip()
            if op=='.org': s.pc=s.ev(arg)[0]; s.start=s.pc if s.start is None else s.start
            elif op=='.export': s.exports+=[x.strip() for x in arg.split(',') if x.strip() not in s.exports]
            elif op=='.res': s.emit([0]*s.ev(arg)[0])
            elif op=='.byte' or op=='.word':
                for x in pieces(arg,','):
                    x=x.strip()
                    if x[0]=='"': s.emit(x[1:-1].encode('latin1'))
                    else: v=s.ev(x)[0]; s.emit([v&255] if op=='.byte' else [v&255,v>>8&255])
            else: s.ins(op,arg)
    def run(s,files):
        text=[(f,i+1,l) for f in files for i,l in enumerate(open(f).read().split('\n'))]
        s.settled=False
        for n in range(60):
            s.changed=False; s.pass_(text)
            if not s.changed:
                if s.settled: break
                s.settled=True          # now the branches that do not reach are made long
            else: s.settled=False
        else: raise SystemExit('it does not settle')
        s.final=True; s.pass_(text); return s.out
    def pass_(s,text):
        s.pc=0; s.start=None; s.out=bytearray(); s.last=''; s.seen=set()
        for f,i,l in text:
            s.here=(f,i)
            try: s.line(l)
            except (Bad,KeyError) as e: raise SystemExit(f'{f}:{i}: {e}: {l.strip()}')
def main(a):
    out=a[a.index('-o')+1]; head=a[a.index('-H')+1]; files=[x for i,x in enumerate(a) if x[0]!='-' and (i==0 or a[i-1] not in('-o','-H'))]
    s=Asm(); b=s.run(files); open(out,'wb').write(b)
    with open(head,'w') as f:
        f.write('/* made by tools/asm65.py */\n'+''.join('#define RT_%s 0x%04x\n'%(re.sub('^rt_','',n).upper(),s.sym[n]) for n in s.exports)); f.write('#define RT_START 0x%04x\n#define RT_END 0x%04x\n'%(s.start,s.start+len(b)))
    print(out+':',len(b),'bytes, to $%04X'%(s.start+len(b)))
if __name__=='__main__': main(sys.argv[1:])
